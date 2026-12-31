"""Verify both CFG rewrites on AArch64 IR, then execute the portable IR locally."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

driver, plugin, tools = map(Path, sys.argv[1:4])
here = Path(__file__).resolve().parent
source = (here / "ring.ll").read_text()
neighbors = source.replace("  %prod = mul i32 %x, %y", """  %prev = add i32 %j, -1
  %left = and i32 %prev, 1023
  %p = getelementptr i32, ptr %b, i32 %left
  %l = load i32, ptr %p, align 4
  %succ = add i32 %j, 1
  %right = and i32 %succ, 1023
  %q = getelementptr i32, ptr %b, i32 %right
  %r = load i32, ptr %q, align 4
  %lr = add i32 %l, %r
  %v = add i32 %lr, %y
  %prod = mul i32 %x, %v""")


def run(*args, **kwargs):
    return subprocess.run(args, check=True, text=True, cwd=work, timeout=30,
                          stdout=subprocess.PIPE, **kwargs).stdout


def apply(ir, name, expected):
    text = run(tools / "opt", "-load-pass-plugin", plugin, "-verify-each",
               "-passes=veyk-" + name, "-S", "-o", "-", input=ir,
               env={**os.environ, "VEYK_PIPELINE": ""})
    assert ("veyk.ring" in text) == expected, (name, text)
    return text


with tempfile.TemporaryDirectory() as work:
    for ir, name in [(source, "ring"), (neighbors, "stencil")]:
        result = apply(ir, name, True)
        assert "and i32" not in result.split("body:")[1].split("veyk.wrap:")[0]
        if name == "stencil":
            assert "veyk.edge:" in result and "llvm.usub.sat.i32" in result
        apply(ir, "stencil" if name == "ring" else "ring", False)
        # Only the decision depends on the target. Run the transformed integer
        # operations even on CI machines without native AArch64 execution.
        portable = result.replace('"target-features"="+neon"', "")
        Path(work, "result.ll").write_text(portable)
        for level in ("-O0", "-O2"):
            run(tools / "clang", level, "-Wno-override-module", "result.ll",
                here / "ring_driver.c", *(["-DNEIGHBORS"] if name == "stencil" else []), "-o", "check")
            run("./check")
        # A non-LCSSA use must be redirected through the segment latch.
        direct = ir.replace("  %out = phi i32 [ %next, %body ]\n  ret i32 %out", "  ret i32 %next")
        assert "ret i32 %veyk.segment.sum" in apply(direct, name, True)
        hinted = ir.replace("label %exit, label %body", "label %exit, label %body, !llvm.loop !0")
        apply(hinted + '!0 = distinct !{!0, !1}\n!1 = !{!"llvm.loop.vectorize.enable", i1 false}\n',
              name, False)
        for before, after in [
            ("i64 %inc, 1024", "i64 %inc, 1000"),
            ("i64 %inc, 1024", "i64 %inc, 16"),
            ("%j, 1023", "%j, 511"),
            ("%shift, %low", "%low, %low"),
            ("load i32, ptr %pa", "load volatile i32, ptr %pa"),
            ("load i32, ptr %pa", "load atomic i32, ptr %pa monotonic"),
            ("  %inc =", "  store i32 %x, ptr %pb\n  %inc ="),
            ("%next = add i32", "%next = add nsw i32"),
            ("ret i32 %out", "ret i32 %x"),
            ("#0 = {", "#0 = { optsize"),
            ("aarch64-unknown-linux-gnu", "x86_64-unknown-linux-gnu"),
        ]:
            assert before in ir
            apply(ir.replace(before, after), name, False)
    for k, name in [(1, "ring"), (2, "ring"), (3, "stencil")]:
        args = ["-O2", f"-DCASE={k}", here.parents[1] / "benchmarks/kernels.c"]
        previous = subprocess.run([driver, *args, "--passes=v4", "--opt-report", "-o", "v4"],
                                  cwd=work, capture_output=True, text=True, check=True)
        passes = {json.loads(line[9:])["pass"] for line in previous.stderr.splitlines()
                  if line.startswith("veyk-opt ")}
        assert len(passes) == 19 and not passes.intersection({"gather", "coldsize"})
        run(driver, *args, "--passes=v3", "-o", "old")
        assert run("./old") == run("./v4")
        run(driver, *args, "--passes=all", "--disable=ring,stencil", "-o", "off")
        assert Path(work, "old").read_bytes() == Path(work, "off").read_bytes()
        p = subprocess.run([driver, *args, "--passes=" + name, "--opt-report", "-o", "new"],
                           cwd=work, capture_output=True, text=True, check=True)
        assert run("./old") == run("./new")
        reports = [json.loads(line[9:]) for line in p.stderr.splitlines() if line.startswith("veyk-opt ")]
        if os.uname().machine == "aarch64":
            assert any(r["changed"] and r["pass"] == name for r in reports), reports
        else:
            assert not any(r["changed"] for r in reports)
