"""Compare each switch and the full Clang pipeline over a deterministic input stream."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

driver = Path(sys.argv[1]).resolve()
root = Path(__file__).resolve().parents[2]
source = root / "tests/ir/differential.c"
passes = "ssa fold algebra cfg cse load dce licm reduce mem loadlicm unroll fuse interchange tile inline specialize ring stencil gather coldsize prefix hotinline hotlayout".split()
clang = os.getenv("VEYK_CC", "clang")


def run(*args, ok=True, **env):
    p = subprocess.run(args, cwd=work, text=True, capture_output=True, timeout=45,
                       env={**os.environ, **env})
    assert (p.returncode == 0) == ok, (args, p.returncode, p.stderr)
    return p


def compile_and_run(cc, *flags):
    p = run(cc, "-std=c17", "-O2", *flags, source, "-o", "test")
    seen = {json.loads(line[9:])["pass"] for line in p.stderr.splitlines()
            if line.startswith("veyk-opt ")}
    return run("./test").stdout, seen


with tempfile.TemporaryDirectory() as work:
    baseline, _ = compile_and_run(clang)
    assert len(baseline.splitlines()) == 4096
    for choice in ["none", "observe", *passes, "all"]:
        output, seen = compile_and_run(driver, "--passes=" + choice, "--opt-report")
        expected = set(passes) if choice == "all" else {choice} & set(passes)
        assert seen == expected, (choice, seen)
        assert output == baseline, choice
    changed, seen = compile_and_run(driver, "--passes=all", "--disable=load,fold",
                                    "--enable=load", "--opt-report")
    assert changed == baseline and seen == set(passes) - {"fold"}
    for level in ("-O1", "-O3", "-Os", "-Oz"):
        run(driver, level, "--passes=all", source, "-o", "test")
        assert run("./test").stdout == baseline
    run(driver.with_name("veyk++"), "-std=c++20", "-O2", "--passes=all",
        root / "examples/hello.cpp", "-o", "hello")
    assert "42" in run("./hello").stdout
    run(driver, "-O2", "--passes=all", "-S", "-emit-llvm", source)
    assert "define" in (Path(work) / "differential.ll").read_text()
    run(driver, "-O2", "--passes=fold", "-c", "-emit-llvm", source)
    assert (Path(work) / "differential.bc").read_bytes().startswith(b"BC\xc0\xde")
    plan = run(driver, "-###", "-O2", "--passes=all", "--passes=none", source)
    assert "pass-plugin" not in plan.stderr
    other = run(driver, "-O2", "--passes=all", source, ok=False, VEYK_CC="/bin/false")
    assert "matching clang" in other.stderr
