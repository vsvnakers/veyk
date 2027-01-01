"""Exercise the prefix proof, growth gates and both PGO strategies."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

driver, plugin, tools = map(Path, sys.argv[1:4])


def run(*args, ok=True, **kwargs):
    p = subprocess.run(args, cwd=work, capture_output=True, text=True, timeout=60, **kwargs)
    assert (p.returncode == 0) == ok, (args, p.stderr)
    return p


def prefix():
    source = (Path(__file__).resolve().parents[2] / "examples/formal/window.ll").read_text()

    def transform(ir, accept, policy=""):
        p = run(tools / "opt", "-load-pass-plugin", plugin, "-verify-each", "-passes=veyk-prefix",
                "-S", "-o", "-", input=ir, env={**os.environ, "VEYK_PIPELINE": policy})
        assert ("veyk.prefix" in p.stdout) == accept, p.stdout
        assert ("call i32 @fold" in p.stdout) != accept
        return p.stdout

    for old, new in [("513", "2"), ("i32 %state, 63", "i32 %state, 127"),
                     ("i32 %r, 31", "i32 %r, 63"), ("load i32", "load volatile i32"),
                     ("add i32 %s,", "add nsw i32 %s,"), ("icmp ne i64", "icmp eq i64"),
                     ("  %next =", "  store i32 %state, ptr %ptr\n  %next ="),
                     ("@data = internal", "@data ="), ("aarch64-unknown-linux-gnu", "riscv64-unknown-elf"),
                     ("i32 @query(i32 %seed) {", "i32 @query(i32 %seed) optsize {")]:
        assert old in source
        transform(source.replace(old, new), False)
    transform(source, False, "cost-size")
    transform(source.replace("513", "20"), False)
    transform(source.replace("513", "20"), True, "cost-speed")
    (work / "test.c").write_text("""
void set(unsigned long, unsigned);
unsigned query(unsigned);
int main(void) {
  unsigned a[128], t[32], s=19;
  for (unsigned k=0;k<128;++k) {
    for(unsigned i=0;i<128;++i) {
      a[i]=t[i&31]=s=s*1664525u+1013904223u;
      set(i,s);
    }
    unsigned r=s;
    for(unsigned i=0;i<513;++i) {
      unsigned start=r&63;
      for(unsigned j=0;j<64;++j) r+=t[a[start+j]&31];
    }
    if(query(s)!=r) return 1;
  }
}
""")
    (work / "out.ll").write_text(transform(source, True))
    for opt in ["-O0", "-O2"]:
        run(tools / "clang", opt, "test.c", "out.ll", "-o", "app")
        run("./app")
    for arg in ["--cost=wrong", "--cost="]:
        run(driver, "-O2", arg, "-c", "test.c", ok=False)


def hot():
    (work / "hot.c").write_text("""
#include <stdio.h>
unsigned mix(unsigned x) {return (x*33u)^(x>>7);}
__attribute__((noinline)) unsigned keep(unsigned x) {return x+5;}
int main(int argc, char **argv) {
  unsigned r=argc;
  for(unsigned i=0;i<30000;++i) r=keep(mix(r));
  printf("%u",r);
}
""")
    def build(passes, changes, *flags):
        p = run(driver, "-O2", "--opt-report", "--passes=" + passes, *flags, "hot.c", "-o", "app")
        records = [json.loads(s[9:]) for s in p.stderr.splitlines() if s.startswith("veyk-opt ")]
        assert {r["pass"] for r in records if r["changed"] and r["pass"] in both} == set(changes), records
        assert run("./app", "test").stdout == expected
        return records

    run(driver, "-O2", "hot.c", "-o", "ref")
    expected = run("./ref", "test").stdout
    both = ["hotinline", "hotlayout"]
    build(",".join(both), [])
    profile = "-fprofile-instr-use=use.profdata"
    for mode in ["-fprofile-instr-generate", "-fprofile-generate"]:
        run(driver, "-O2", mode, "hot.c", "-o", "train")
        run("./train", env={**os.environ, "LLVM_PROFILE_FILE": "train.raw"})
        run(tools / "llvm-profdata", "merge", "train.raw", "-o", "use.profdata")
        build("hotlayout", ["hotlayout"], profile)
        if mode == "-fprofile-instr-generate":
            records = build("hotinline", ["hotinline"], profile)
            assert sum(r["changed"] for r in records) == 1
            other = build("hotinline", ["hotinline"], profile, "--inline-affinity=on")
            assert sum(r["preferred"] for r in other) == 1
            assert not any(r["preferred"] for r in records)
            build(",".join(both), both, profile, "--cost=balanced")
            build(",".join(both), [], profile, "--cost=size")
            result = build("v4.1", ["hotlayout"], profile, "--enable=hotlayout,hotinline", "--disable=hotinline")
            assert len({r["pass"] for r in result}) == 22
            runtime = Path(__file__).resolve().parents[2] / "benchmarks/v49/edges.c"
            run(tools / "clang", "-c", runtime, "-o", "runtime.o")
            opts = [driver, "-O2", profile, "--passes=hotinline,hotlayout", "--inline-revisit=on",
                    "-c", "hot.c", "-o", "edges.o"]
            run(*opts, "--edge-record=on")
            run(tools / "clang", "edges.o", "runtime.o", "-o", "count")
            path = work / "calls.tsv"
            assert run("./count", "test", env={**os.environ, "VEYK_EDGE_OUT": str(path)}).stdout == expected
            data = path.read_text()
            assert sum(int(l.split("\t")[-1]) for l in data.splitlines()
                       if l.startswith("main\tkeep\t")) == 30000, data
            consume = ["--edge-layout=on", "--edge-profile=calls.tsv"]
            run(*opts, *consume)
            run(*opts, *consume, "--edge-record=on", ok=False)
            run(*opts, "--edge-inline=on", ok=False)
            for bad in (data[1:], data + "extra\n", data.splitlines()[0] + "\n"):
                path.write_text(bad)
                run(*opts, *consume, ok=False)
    run(driver, "-O2", "-fprofile-generate", profile, "hot.c", ok=False)
    for option in ("--pressure", "--hot-path", "--inline-affinity", "--call-chain",
                   "--inline-revisit", "--switch-peel", "--loop-dispatch", "--case-chain",
                   "--dispatch-inline", "--scratch-inline"):
        run(driver, "-O2", option + "=on", "hot.c", ok=False)
        run(driver, "-O2", "--passes=hotinline", option + "=bad", "hot.c", ok=False)

    # One infrequent branch and one site with many live call operands.
    args = ", ".join(f"unsigned a{i}" for i in range(24))
    values = ", ".join(f"x+{i}" for i in range(24))
    (work / "hot.c").write_text(f"""
#include <stdio.h>
unsigned mix(unsigned x) {{ return (x*33u)^(x>>7); }}
__attribute__((noinline)) unsigned sink({args}, unsigned y) {{return a1+y;}}
__attribute__((noinline)) unsigned work(unsigned x, unsigned i) {{
  if ((i&15)==0) return mix(x);
  return sink({values}, mix(x));
}}
int main(int argc, char **argv) {{
  unsigned r=argc;
  for(unsigned i=0;i<32000;++i) r=work(r,i);
  printf("%u",r);
}}
""")
    run(driver, "-O2", "-fprofile-instr-generate", "hot.c", "-o", "train")
    run("./train", env={**os.environ, "LLVM_PROFILE_FILE": "sites.raw"})
    run(tools / "llvm-profdata", "merge", "sites.raw", "-o", "use.profdata")
    run(driver, "-O2", "hot.c", "-o", "ref")
    expected = run("./ref", "test").stdout
    for chain in ("off", "on"):
        records = build("hotlayout", ["hotlayout"], profile, "--call-chain=" + chain)
        linked = {r["function"] for r in records if r["preferred"]}
        assert ("sink" in linked) == (chain == "on"), records
    for cold, pressure in [(0, 0), (1, 0), (0, 1), (1, 1)]:
        opts = ["off", "on"]
        records = build("hotinline", ["hotinline"] if cold+pressure < 2 else [], profile,
                        "--hot-path=" + opts[cold], "--pressure=" + opts[pressure])
        site = next(r for r in records if r["function"] == "work")
        assert (site["cold_sites"], site["pressure_sites"], site["changed"]) == (
            cold, pressure, 2 - cold - pressure), site

    # Two case labels share a successor. Verify every arm, including the
    # default, after training the common case with a deliberately skewed mix.
    (work / "hot.c").write_text("""
#include <stdio.h>
__attribute__((noinline)) unsigned dispatch(unsigned x, unsigned r) {
  switch (x) {
    case 0: case 6: return r*7 + 41;
    case 1: return r ^ (r >> 5);
    case 2: return r - 2;
    case 3: return r / 9;
    case 4: return r | 5;
    default: return r + 1;
  }
}
int main(int argc, char **argv) {
  unsigned r = 1;
  for (unsigned i=0;i<64000;++i)
    r=dispatch(argc == 1 && (i & 63) ? 0 : (i >> 6) % 8,r);
  printf("%u",r);
}
""")
    run(driver, "-O2", "-fprofile-instr-generate", "hot.c", "-o", "train")
    run("./train", env={**os.environ, "LLVM_PROFILE_FILE": "switch.raw"})
    run(tools / "llvm-profdata", "merge", "switch.raw", "-o", "use.profdata")
    run(driver, "-O2", "hot.c", "-o", "ref")
    expected = run("./ref", "test").stdout
    for enabled in ("off", "on"):
        rows = build("hotlayout", ["hotlayout"], profile, "--switch-peel=" + enabled)
        assert sum(r["changed"] for r in rows if r["pass"] == "switch-peel") == int(enabled == "on")
        rows = build("hotinline", [], profile, "--inline-revisit=" + enabled)
        follow = [r for r in rows if r["pass"] == "inline-revisit"]
        assert bool(follow) == (enabled == "on") and not any(r["changed"] for r in follow)

    # Each function is entered once but dispatches many times. Exercise
    # the cold tail and shared destinations during evaluation.
    template = (work / "hot.c").read_text()
    body = template[template.index("  switch"):template.index("\n}\nint main")].replace(
        "return ", "r = ").replace(";", "; break;")
    for policy, biased, edges in [("loop-dispatch", "0", 1), ("case-chain", "(i & 1)", 2)]:
        code = """
#include <stdio.h>
int main(int argc, char **argv) {
  unsigned r = 1;
  for (unsigned i = 0; i < 64000; ++i) {
    volatile unsigned control = argc == 1 && (i & 63) ? BIAS : (i >> 6) % 8;
    unsigned x = control;
    BODY
  }
  printf("%u", r);
}
""".replace("BIAS", biased).replace("BODY", body)
        (work / "hot.c").write_text(code)
        run(driver, "-O2", "-fprofile-instr-generate", "hot.c", "-o", "train")
        run("./train", env={**os.environ, "LLVM_PROFILE_FILE": "dispatch.raw"})
        run(tools / "llvm-profdata", "merge", "dispatch.raw", "-o", "use.profdata")
        run(driver, "-O2", "hot.c", "-o", "ref")
        expected = run("./ref", "test").stdout
        for enabled in ("off", "on"):
            rows = build("hotlayout", [], profile, "--" + policy + "=" + enabled)
            assert sum(r["changed"] for r in rows if r["pass"] == policy) == (
                edges if enabled == "on" else 0), rows

    # Keep calls until opt receives the trained IR. Test the isolated
    # policies with and without the noinline constraint.
    (work / "helpers.c").write_text("""
#include <stdio.h>
__attribute__((noinline)) unsigned local(unsigned *p) { return *p * 17u; }
__attribute__((noinline)) unsigned arm(unsigned x) { return x ^ (x >> 7); }
int main(int argc, char **argv) {
  unsigned x = argc;
  for (unsigned i = 0; i < 60000; ++i) x = local(&x) + i;
  for (unsigned i = 0; i < 60000; ++i) {
    volatile unsigned k = i % 6;
    switch (k) {
      case 0: x = arm(x); break;
      case 1: x += 7; break;
      case 2: x /= 5; break;
      case 3: x ^= i; break;
      default: x *= 3; break;
    }
  }
  printf("%u", x);
}
""")
    clang = tools / "clang"
    run(clang, "-O1", "-fprofile-instr-generate", "helpers.c", "-o", "train")
    expected = run("./train", env={**os.environ, "LLVM_PROFILE_FILE": "helpers.raw"}).stdout
    run(tools / "llvm-profdata", "merge", "helpers.raw", "-o", "helpers.profdata")
    ir = run(clang, "-O1", "-fprofile-instr-use=helpers.profdata", "-S", "-emit-llvm",
             "helpers.c", "-o", "-").stdout
    for policy, callee, other in [("dispatch", "arm", "local"), ("scratch", "local", "arm")]:
        for keep in (True, False):
            out = run(tools / "opt", "-load-pass-plugin", plugin, "-verify-each",
                      "-passes=veyk-" + policy + "-inline", "-S", "-o", "-",
                      input=ir if keep else ir.replace("noinline", "")).stdout
            body = out.split("@main(", 1)[1].split("}", 1)[0]
            assert ("@" + callee + "(" in body) == keep and "@" + other + "(" in body, policy
            (work / "helpers.ll").write_text(out)
            run(clang, "helpers.ll", "-o", "verify")
            assert run("./verify").stdout == expected


with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    {"prefix": prefix, "hot": hot}[sys.argv[4]]()
