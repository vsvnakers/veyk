"""Check both new switches independently, including on non-AArch64 CI hosts."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

driver, plugin, tools = map(Path, sys.argv[1:4])


def run(*cmd, **kwargs):
    return subprocess.run(cmd, cwd=work, check=True, capture_output=True, text=True, timeout=60, **kwargs)


def gather():
    body = """target triple = "aarch64-unknown-linux-gnu"
define i32 @walk(ptr %p, ptr %tab, i32 %initial) {
entry:
  br label %body
body:
  %i = phi i64 [ 0, %entry ], [ %inc, %body ]
  %s = phi i32 [ %initial, %entry ], [ %s3, %body ]
"""
    for j in range(4):
        offset = "%i" if not j else f"%off{j}"
        if j:
            body += f"  %off{j} = or i64 %i, {j}\n"
        prev = "%s" if not j else f"%s{j-1}"
        body += f"""  %a{j} = getelementptr i32, ptr %p, i64 {offset}
  %r{j} = load i32, ptr %a{j}, align 4
  %mask{j} = and i32 %r{j}, 255
  %idx{j} = zext i32 %mask{j} to i64
  %q{j} = getelementptr i32, ptr %tab, i64 %idx{j}
  %v{j} = load i32, ptr %q{j}, align 4
  %s{j} = add i32 %v{j}, {prev}
"""
    body += """  %inc = add nuw i64 %i, 4
  %more = icmp ult i64 %i, 1020
  br i1 %more, label %body, label %exit
exit:
  ret i32 %s3
}
"""

    def transform(src, accept, policy=""):
        out = run(tools / "opt", "-load-pass-plugin", plugin, "-verify-each", "-passes=veyk-gather",
                  "-S", "-o", "-", input=src, env={**os.environ, "VEYK_PIPELINE": policy}).stdout
        assert ("veyk.ptr" in out) == accept, out
        return out

    for old, new in [("1020", "1021"), ("1020", "12"), ("i64 %i, 4", "i64 %i, 8"),
                     ("or i64 %i, 1", "or i64 %i, 2"), ("load i32", "load volatile i32"),
                     ("  %inc =", "  store i32 %s3, ptr %p\n  %inc ="), ("icmp ult", "icmp ule"),
                     ("aarch64", "x86_64"), ("i32 %initial) {", "i32 %initial) optsize {")]:
        assert old in body
        transform(body.replace(old, new), False)
    (work / "driver.c").write_text("""
unsigned walk(unsigned*, unsigned*, unsigned);
int main(void) {
  unsigned a[1040], t[256], seed = 731;
  for (unsigned i=0;i<256;++i) t[i]=i*2654435761u;
  for (unsigned k=0;k<256;++k) {
    for (unsigned i=0;i<1040;++i) a[i]=seed=seed*1664525u+1013904223u;
    unsigned *p=a+(k&15), sum=seed;
    for (unsigned j=0;j<N;++j) sum+=t[p[j]&255];
    if(walk(p,t,seed)!=sum) return 1;
  }
}
""")
    for policy in ("", "gather-wide", "gather-wide,cost-size"):
        for n in (64, 100, 1024):
            out = transform(body.replace("1020", str(n-4)), True, policy)
            assert "icmp ne ptr" in out and "phi i64" not in out
            assert out.count("load i32") == (16 if policy == "gather-wide" and n % 8 == 0 else 8)
            (work / "out.ll").write_text(out)
            for opt in ("-O0", "-O2"):
                run(tools / "clang", opt, f"-DN={n}", "driver.c", "out.ll", "-o", "test")
                run("./test")
    for opts in [("--passes=gather", "--gather=bogus"), ("--passes=reduce", "--gather=wide")]:
        cmd = [driver, "-O2", *opts, "-DN=64", "-c", "driver.c"]
        assert subprocess.run(cmd, cwd=work, capture_output=True).returncode != 0


def coldsize():
    (work / "cold.c").write_text("""
#include <stdio.h>
__attribute__((noinline)) unsigned work(unsigned x) {
  for(unsigned i=0;i<64;++i) x=(x*33u+i)^(x>>3);
  return x;
}
int main(int argc,char **argv) { printf("%u",argc>1?work(3):2u); }
""")
    run(driver, "-O2", "-fprofile-instr-generate", "cold.c", "-o", "train")
    run("./train")
    run(tools / "llvm-profdata", "merge", "default.profraw", "-o", "use.profdata")
    for enabled in (False, True):
        flags = ["-fprofile-instr-use=use.profdata"] if enabled else []
        p = run(driver, "-O2", "--passes=coldsize", "--opt-report", *flags, "cold.c", "-o", "app")
        reports = [json.loads(s[9:]) for s in p.stderr.splitlines() if s.startswith("veyk-opt ")]
        assert {r["function"] for r in reports if r["changed"]} == ({"work"} if enabled else set()), reports
        result = run("./app", "evaluate").stdout
        if not enabled:
            expected = result
        assert result == expected


with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    {"gather": gather, "coldsize": coldsize}[sys.argv[4]]()
