"""Positive, counterexample, unsupported and inconclusive outcomes."""
import json
import os
import runpy
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[2]
driver = Path(sys.argv[1]).resolve()
dot = root / "examples/hls/dot8.cpp"
scale = root / "examples/formal/scale.ll"


def check(label, expected, *cmd, **kwargs):
    dest = tmp / label
    p = subprocess.run([driver, *cmd, "--out", dest], text=True, capture_output=True, timeout=80, **kwargs)
    assert (p.returncode == 0) == (expected in ("PROVED", "GENERATED", "CONDITIONAL")), (cmd, p.stderr, p.stdout)
    assert json.loads((dest / "report.json").read_text())["status"] == expected, p.stdout
    assert (dest / "verified.ll").exists() == (expected == "PROVED")
    return dest


with tempfile.TemporaryDirectory() as name:
    tmp = Path(name)
    if sys.argv[2] == "formal":
        window = root / "examples/formal/window.ll"
        result = check("window", "CONDITIONAL", "verify", window, "--pass=prefix")
        report = json.loads((result / "report.json").read_text())
        assert report["obligations"] == dict.fromkeys(["base", "step", "bounds", "memory"], "PROVED")
        unsafe = tmp / "unsafe.ll"
        unsafe.write_text(window.read_text().replace("i32 %state, 63", "i32 %state, 127"))
        check("oob", "UNKNOWN", "verify", unsafe, "--pass=prefix")
        api = runpy.run_path(str(root / "tools/lab/veyk-lab.py"))
        assert api["prefix_proof"](tmp, dict(report["match"], table_size=31), {}) == "FAILED"
        assert (tmp / "counterexample.txt").exists()
        cmd = ["verify", scale, "--pass=algebra"]
        proof = check("proof", "PROVED", *cmd)
        assert "shl" in (proof / "verified.ll").read_text()
        candidate = tmp / "other.ll"
        cases = {
            "fold": "%a = add i8 3, 4\n %r = mul i8 %x, %a\n ret i8 %r",
            "cse": "%a = add i8 %x, 2\n %b = add i8 %x, 2\n %r = add i8 %a, %b\n ret i8 %r",
            "dce": "%a = add i8 %x, 8\n ret i8 %x",
        }
        for name, body in cases.items():
            candidate.write_text("define i8 @f(i8 %x) { " + body + " }\n")
            result = check(name, "PROVED", "verify", candidate, "--pass=" + name)
            assert (result / "verified.ll").read_text().count("  %") < body.count(" = ")
        candidate.write_text(scale.read_text().replace("8", "9"))
        bad = check("bug", "FAILED", "verify", scale, "--against", candidate)
        assert "define-fun x0" in (bad / "counterexample.txt").read_text()
        for i, text in enumerate(("mul nsw i32 %x, 8", "shl i32 %x, 32", "mul i32 undef, 8",
                                  "mul i32 poison, 8", "shl i32 %x, %x")):
            candidate.write_text(scale.read_text().replace("mul i32 %x, 8", text))
            check("reject" + str(i), "UNKNOWN", "verify", scale, "--against", candidate)
        env = {**os.environ, "PATH": str(tmp) + os.pathsep + os.environ["PATH"]}
        for tool in ("alive-tv", "z3"):
            fake = tmp / tool
            fake.write_text("#!/bin/sh\necho unknown\n")
            fake.chmod(0o700)
            check("unknown-" + tool, "UNKNOWN", *cmd, env=env)
            fake.unlink()
        result = subprocess.run([driver, *cmd, "--out", proof], capture_output=True)
        assert result.returncode and "shl" in (proof / "verified.ll").read_text()
    else:
        cmd = ["hls", dot, "--emit=dslx", "--top=dot8"]
        plain = check("plain", "GENERATED", *cmd)
        slim = check("slim", "GENERATED", *cmd, "--narrow")
        assert "as u19" not in (plain / "kernel.x").read_text()
        assert "as u19" in (slim / "kernel.x").read_text()
        k = json.loads((slim / "kernel.json").read_text())
        assert k["nodes"][k["result"]]["upper"] == "520200"
        assert (slim / "solver.txt").read_text().strip() == "unsat"
        tree = check("tree", "GENERATED", *cmd, "--tree", "--stages=2")
        assert (tree / "tree.txt").read_text().strip() == "unsat"
        assert (tree / "kernel.x").read_text() != (plain / "kernel.x").read_text()
        assert (slim / "bounds.txt").read_text().strip() == "unsat"
        selection = runpy.run_path(str(root / "docker/lab/search.py"))
        for sample in ["      149  673.778   DFF_X1", " 278 1.26E+03   DFF_X1"]:
            assert selection["registers"](sample) == int(sample.split()[0])
        rows = [dict(name="smaller", area=1, latency=3, slack=0.01, reason="eligible"),
                dict(name="faster", area=2, latency=2, slack=0.2, reason="eligible"),
                dict(name="invalid", area=0, latency=1, slack=-0.1, reason="setup")]
        assert selection["select"](rows, "area") == "smaller"
        assert selection["select"](rows, "slack") == "faster"
        assert selection["select"](rows[2:], "area") is None
        k["nodes"][k["result"]]["required"] = 18
        api = runpy.run_path(str(root / "tools/lab/veyk-lab.py"))
        assert api["ranges"](tmp, k) == "FAILED"
        assert (tmp / "counterexample.txt").exists()
        other = tmp / "other.cpp"
        for i, expr in enumerate(("a >> b", "a / b", "a > b ? a : b", "*(&a)", "a++", "a << 33")):
            other.write_text('extern "C" unsigned test(unsigned a, unsigned b) { return ' + expr + '; }')
            check("unsupported" + str(i), "UNKNOWN", "hls", other, "--top=test", "--emit=dslx")
        other.write_text('extern "C" unsigned test(unsigned a, unsigned b) { return a*b + b; }')
        out = check("wrap", "GENERATED", "hls", other, "--top=test", "--emit=dslx", "--narrow")
        assert "as u" not in (out / "kernel.x").read_text()
        for i, text in enumerate(("i < 65", "i <= 8", "i < a")):
            other.write_text(dot.read_text().replace("i < 8", text))
            check("loop" + str(i), "UNKNOWN", "hls", other, "--top=dot8", "--emit=dslx")
