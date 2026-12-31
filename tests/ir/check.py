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
if name == "ssa":
    # Repeated edges need repeated PHI operands. One overwritten slot has
    # no live-in at the merge. The slot budget must reject the whole function.
    for n in (1, 8, 32, 64, 65):
        lines = [f"define i32 @slots{n}(i32 %v) {{", "entry:"]
        for i in range(n):
            lines += [f"  %s{i} = alloca i32", f"  store i32 {i}, ptr %s{i}"]
        lines += ["  switch i32 %v, label %arm [ i32 0, label %join i32 1, label %join ]", "arm:"]
        lines += [f"  store i32 %v, ptr %s{i}" for i in range(n)]
        lines += ["  br label %join", "join:", "  store i32 41, ptr %s0"]
        last = "1"
        for i in range(n):
            lines += [f"  %x{i} = load i32, ptr %s{i}", f"  %a{i} = add i32 {last}, %x{i}"]
            last = f"%a{i}"
        ir += "\n".join([*lines, f"  ret i32 {last}", "}", ""])
if name == "reduce":
    loop = ir.split("define i32 @reduce_no")[0]
    for trips in (1, 2, 3, 4, 7, 8, 9, 15, 16, 17):
        ir += loop.replace("%next, 16", f"%next, {trips}").replace("reduce_yes", f"bound{trips}")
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
    for n in (1, 8, 32, 64):
        slots = after[f"slots{n}"]
        assert reports[f"slots{n}"]["changed"] == n and "alloca" not in slots
        assert slots.count("phi i32") == n - 1 and "ret i32" in slots
    assert reports["slots65"]["reason"] == "promotion-budget" and after["slots65"] == before["slots65"]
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
    for trips in (1, 2, 3, 4, 7, 8, 9, 15, 16, 17):
        row = reports[f"bound{trips}"]
        assert bool(row["changed"]) == (trips >= 8), row
    assert "veyk.total" in body and "veyk.lane" in body
    assert reports[positive]["trips"] == 16 and reports[positive]["lanes"] == 2
    assert reports["direct"]["changed"] == 1
    for fn, reason in {"short": "short-loop", "unknown": "unknown-trip-count",
                       "size": "size-mode", "shared": "no-independent-chain",
                       "pressure": "register-pressure"}.items():
        assert reports[fn]["reason"] == reason and before[fn] == after[fn], reports[fn]
print(json.dumps([reports[positive], reports[negative]]))
