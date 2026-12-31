"""Structural, rejection and executable tests for the additional V3 decisions."""
from pathlib import Path
import json
import os
import subprocess
import sys
import tempfile

driver, plugin, tools = [Path(x) for x in sys.argv[1:4]]
case = sys.argv[4]
here = Path(__file__).resolve().parent
clang = tools / "clang"


def run(*cmd, ok=True, **env):
    p = subprocess.run(cmd, cwd=work, capture_output=True, text=True, timeout=60,
                       env={**os.environ, **env})
    assert (p.returncode == 0) == ok, (cmd, p.stderr[-2000:])
    return p


def records(p, prefix="veyk-opt "):
    return [json.loads(s[len(prefix):]) for s in p.stderr.splitlines() if s.startswith(prefix)]


def transform(source, pipeline, dest):
    p = run(tools / "opt", "-load-pass-plugin", plugin, "-verify-each",
            "-passes=" + pipeline, source, "-S", "-o", dest, VEYK_REPORT="1", VEYK_PIPELINE="")
    return {r["function"]: r for r in records(p)}


def execute(ir):
    run(clang, "-O0", ir, here / "nest_driver.c", "-o", "test")
    return run("./test").stdout


def nest():
    run(clang, "-O2", "-Xclang", "-disable-llvm-passes", "-S", "-emit-llvm",
        here / "nests.c", "-o", "raw.ll")
    transform("raw.ll", "function(mem2reg,simplifycfg,instcombine,loop-simplify,loop(loop-rotate),"
              "instcombine,loop-simplify,lcssa,loop(indvars,loop-simplifycfg))", "pre.ll")
    base = execute("pre.ll")
    reports = transform("pre.ll", "function(veyk-" + case + ")", "out.ll")
    assert reports[case + "_yes"]["changed"], reports
    negative = "tile_no" if case == "interchange" else case + "_no"
    assert not reports[negative]["changed"], reports
    if case == "unroll":
        for name in ("unroll_init", "unroll_nested"):
            assert not reports[name]["changed"], reports
    assert execute("out.ll") == base
    run(driver, "-O2", "--passes=" + case, here / "nests.c", here / "nest_driver.c", "-o", "test")
    assert run("./test").stdout == base


def advanced():
    reports = transform(here / "advanced.ll", "veyk-" + case, "out.ll")
    text = (work / "out.ll").read_text()
    if case == "loadlicm":
        assert reports["read_yes"]["changed"] == 1 and not reports["read_no"]["changed"]
        assert "load i32" in text.split("@read_yes")[1].split("loop:")[0]
    elif case == "mem":
        assert reports["mem_yes"]["changed"] == 1 and "ret i32 %x" in text.split("@mem_no")[0]
        for name in ("mem_no", "mem_order", "mem_partial", "mem_phi", "mem_call", "mem_atomic", "mem_volatile"):
            assert not reports[name]["changed"], reports
    else:
        assert reports["ipo_yes"]["changed"] and not reports["ipo_no"]["changed"], reports
        assert "call i32 @skip" in text
        if case == "inline":
            assert "call i32 @add" not in text
        else:
            assert "call i32 @add.veyk.const" in text


def reduction():
    source = here.parents[1] / "benchmarks/reduction.c"
    flags = ["-O2", "-DGATHER", "--passes=reduce", "--opt-report", source]
    for choice in ["keep", "report", "auto", "pair", "full", "late", "legacy", "compact"]:
        p = run(driver, *flags, "--reduction=" + choice, "-o", choice)
        assert run("./" + choice).stdout.strip() == "a3100011"
        plan = next(r for r in records(p, "veyk-plan ") if r["function"] == "window")
        assert set(plan["costs"]) == {"keep", "pair", "full", "late"}
        if choice in ("pair", "full", "late"):
            assert plan["selected"] and plan["choice"] == choice
        if choice == "compact":
            assert plan["choice"] in ("keep", "late")
            if os.uname().machine == "aarch64":
                assert plan["selected"] and plan["choice"] == "late"
        if choice in ("keep", "report"):
            assert not plan["selected"]
    assert (work / "keep").read_bytes() == (work / "report").read_bytes()
    for bad in ("--reduction=bogus", "--reduction=pair"):
        run(driver, "-O2", bad, source, ok=False)
    p = run(driver, "-O2", "--passes=v2", "--opt-report", "-c", source)
    assert {r["pass"] for r in records(p)} == set("ssa fold algebra cfg cse load dce licm reduce".split())


def profile():
    (work / "app.c").write_text('''#include <stdio.h>
unsigned value(unsigned);
int main(int argc, char **argv) {
  unsigned x = argc;
  for (unsigned i = 0; i < 128; ++i) x = value(x);
  printf("%u\\n", x);
}
''')
    lib = work / "lib.c"
    lib.write_text("unsigned value(unsigned x){return x & 3u ? x+1u : x+3u;}")
    cc = [driver, "-O2", "--passes=all"]
    run(*cc, "app.c", "lib.c", "-o", "plain")
    expected = run("./plain").stdout
    run(*cc, "-fprofile-instr-generate", "app.c", "lib.c", "-o", "train")
    run("./train", "other-input", LLVM_PROFILE_FILE="training.profraw")
    run(tools / "llvm-profdata", "merge", "training.profraw", "-o", "training.profdata")
    assert "value" in run(tools / "llvm-profdata", "show", "--all-functions", "training.profdata").stdout
    use = "-fprofile-instr-use=training.profdata"
    run(*cc, use, "-S", "-emit-llvm", "lib.c")
    assert "function_entry_count" in (work / "lib.ll").read_text()
    for src in ("app", "lib"):
        p = run(*cc, "-flto=thin", use, "--opt-report", "-c", src + ".c")
        assert records(p) and (work / (src + ".o")).read_bytes()[:2] == b"BC"
    link = [*cc, "-flto=thin", "--thin-cache=cache", "--opt-report", "app.o", "lib.o", "-o", "test"]
    assert not records(run(*link))
    assert run("./test").stdout == expected
    artifacts = {p.name: p.stat().st_mtime_ns for p in (work / "cache").glob("llvmcache-*")}
    assert artifacts
    run(*link)
    assert all((work / "cache" / k).stat().st_mtime_ns == v for k, v in artifacts.items())
    assert run("./test").stdout == expected
    assert " U value" not in run(tools / "llvm-nm", "test").stdout
    run(*cc, "-fprofile-instr-use=bad", "lib.c", "-c", ok=False)
    assert "without PGO" in run(*cc, "--pgo-optional=absent", "-c", "lib.c").stderr
    run(*cc, "--thin-cache=cache", "lib.c", "-c", ok=False)
    run(*cc, use, "-fprofile-instr-generate", "lib.c", "-c", ok=False)
    lib.write_text("unsigned value(unsigned x){if(x<9)return 42; if(x>10)return x; return 0;}")
    assert "profile" in run(*cc, use, "-c", "lib.c", ok=False).stderr
    (work / "corrupt").write_bytes(b"broken profile")
    run(*cc, "--pgo-optional=corrupt", "-c", "lib.c", ok=False)


with tempfile.TemporaryDirectory() as temp:
    work = Path(temp)
    if case in ("mem", "loadlicm", "inline", "specialize"):
        advanced()
    elif case == "reduction":
        reduction()
    elif case == "profile":
        profile()
    else:
        nest()
