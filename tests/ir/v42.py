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
    source = """target triple = "aarch64-unknown-linux-gnu"
@data = internal global [128 x i32] zeroinitializer
@tab = internal global [32 x i32] zeroinitializer
define void @set(i64 %i, i32 %v) {
  %d = getelementptr [128 x i32], ptr @data, i64 0, i64 %i
  store i32 %v, ptr %d
  %j = and i64 %i, 31
  %t = getelementptr [32 x i32], ptr @tab, i64 0, i64 %j
  store i32 %v, ptr %t
  ret void
}
define internal i32 @fold(ptr %p, i32 %seed) {
entry:
  br label %body
body:
  %i = phi i64 [ 0, %entry ], [ %inc, %body ]
  %s = phi i32 [ %seed, %entry ], [ %sum, %body ]
  %a = getelementptr i32, ptr %p, i64 %i
  %r = load i32, ptr %a
  %m = and i32 %r, 31
  %z = zext i32 %m to i64
  %b = getelementptr [32 x i32], ptr @tab, i64 0, i64 %z
  %v = load i32, ptr %b
  %sum = add i32 %s, %v
  %inc = add i64 %i, 1
  %more = icmp ne i64 %inc, 64
  br i1 %more, label %body, label %exit
exit:
  ret i32 %sum
}
define i32 @query(i32 %seed) {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %next, %loop ]
  %state = phi i32 [ %seed, %entry ], [ %result, %loop ]
  %k = and i32 %state, 63
  %idx = zext i32 %k to i64
  %ptr = getelementptr [128 x i32], ptr @data, i64 0, i64 %idx
  %result = call i32 @fold(ptr %ptr, i32 %state)
  %next = add i32 %i, 1
  %more = icmp ne i32 %next, 513
  br i1 %more, label %loop, label %exit
exit:
  ret i32 %result
}
"""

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
            build(",".join(both), both, profile, "--cost=balanced")
            build(",".join(both), [], profile, "--cost=size")
            result = build("v4.1", ["hotlayout"], profile, "--enable=hotlayout,hotinline", "--disable=hotinline")
            assert len({r["pass"] for r in result}) == 22
    run(driver, "-O2", "-fprofile-generate", profile, "hot.c", ok=False)


with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    {"prefix": prefix, "hot": hot}[sys.argv[4]]()
