"""Verify every Veyk transform in isolation, including cases the frontend folds away."""
import json
from pathlib import Path
import os
import re
import subprocess
import sys

opt, plugin, name = sys.argv[1:]
directory = Path(__file__).resolve().parent
ir = (directory / ("reduce.ll" if name == "reduce" else "scalar.ll")).read_text()
if name == "reduce":
    loop = ir.split("define i32 @reduce_no")[0]
    for kind, source in {
        "short": loop.replace("%next, 16", "%next, 2"),
        "unknown": loop.replace("%next, 16", "%next, %x"),
        "shared": loop.replace("%v = xor i32 %x", "%v = xor i32 %acc"),
        "size": loop.replace("%x) {", "%x) optsize {"),
        "direct": loop.replace("%out = phi i32 [ %r, %loop ]\n  ret i32 %out", "ret i32 %r"),
        "pressure": loop.replace("  %v = ", "".join(f"  %temp{i} = xor i32 %x, %i\n"
                                                      for i in range(50)) + "  %v = "),
    }.items():
        ir += source.replace("reduce_yes", kind)
cmd = [opt, "-load-pass-plugin", plugin, "-verify-each", "-S", "-o", "-"]
env = {**os.environ, "VEYK_REPORT": "1", "VEYK_PIPELINE": "", "VEYK_REDUCTION": "legacy"}


def run(pipeline):
    p = subprocess.run([*cmd, "-passes=" + pipeline], text=True, input=ir,
                       capture_output=True, env=env, timeout=15)
    if p.returncode:
        raise RuntimeError(p.stderr)
    records = [json.loads(s[9:]) for s in p.stderr.splitlines() if s.startswith("veyk-opt ")]
    assert all(r["pass"] == name for r in records), records
    bodies = dict(re.findall(r"define [^@]+@(\w+)\([^\n]+\{(.*?)\n}", p.stdout, re.S))
    return bodies, {r["function"]: r for r in records}


before, _ = run("verify")
after, reports = run("function(veyk-" + name + ")")
positive, negative = name + "_yes", name + "_no"
body = after[positive]
assert reports[positive]["changed"] and body != before[positive], (reports[positive], body)
assert not reports[negative]["changed"] and before[negative] == after[negative], after[negative]
if name == "ssa":
    assert "phi i32" in body and "alloca" not in body and "load" not in body
elif name == "fold":
    assert "ret i8 -48" in body
elif name == "algebra":
    assert "shl i32 %x, 3" in body and "mul" not in body and "add" not in body
elif name == "cfg":
    assert "br i1" not in body and "ret i32 %x" in body
elif name == "cse":
    assert "sub i32 %a, %a" in body and body.count("mul") == 1
elif name == "load":
    assert "load" not in body and "add i32 %x, %x" in body
elif name == "dce":
    assert "mul" not in body and "add" not in body
elif name == "licm":
    assert body.index("mul") < body.index("br label")
elif name == "reduce":
    assert "veyk.total" in body and "veyk.lane" in body
    assert reports[positive]["trips"] == 16 and reports[positive]["lanes"] == 2
    assert reports["direct"]["changed"] == 1
    for fn, reason in {"short": "short-loop", "unknown": "unknown-trip-count",
                       "size": "size-mode", "shared": "no-independent-chain",
                       "pressure": "register-pressure"}.items():
        assert reports[fn]["reason"] == reason and before[fn] == after[fn], reports[fn]
print(json.dumps([reports[positive], reports[negative]]))
