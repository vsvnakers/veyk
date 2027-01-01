"""Replay each standalone F7 theorem and reject well-typed false variants."""
import gzip
import json
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/graph"))
from certificate import certify, generate
from lower import lower
from prove import yosys

DATA = ROOT / "benchmarks/reference/v47-linux-aarch64/certificates"


def replay(name, d):
    source = DATA / name
    for stamp, rtl in (("certificate.json", False), ("rtl-certificate.json", True)):
        expected = json.loads((source / stamp).read_text())
        for file in expected["sha256"]:
            if file.endswith(".lean"):
                continue
            path = source / file
            data = path.read_bytes() if path.exists() else gzip.decompress((source / (file + ".gz")).read_bytes())
            (d / file).write_bytes(data)
        certify(d, rtl)
        assert json.loads((d / stamp).read_text()) == expected
        proof = "RTL.lean" if rtl else "Equivalent.lean"
        assert (d / proof).read_bytes() == (source / proof).read_bytes()
    print(name, "both theorems verified", flush=True)


def mutations(d):
    raw = (d / "raw.ir").read_text()
    opt = (d / "opt.ir").read_text()
    for old, new in (("umul(v3, v5,", "umul(v5, v5,"), ("start=8, width=8", "start=7, width=8")):
        bad = opt.replace(old, new, 1)
        assert bad != opt
        (d / "Wrong.lean").write_text(generate(raw, bad))
        p = subprocess.run(["lean", "-DwarningAsError=true", "Wrong.lean"], cwd=d,
                           capture_output=True, text=True, timeout=90)
        assert p.returncode != 0 and "tactic 'rfl' failed" in p.stdout, p.stdout
    (d / "opt.ir").write_text(bad)
    for file in ("kernel.json", "report.json"):
        (d / file).write_bytes((DATA / "xls8" / file).read_bytes())
    try:
        lower(d, "emit")
    except ValueError as e:
        assert str(e) == "stale certificate"
    else:
        raise AssertionError("accepted changed input")
    rtl = (d / "kernel.v").read_text()
    assert rtl.count("umul_169[15:8]") == 1
    (d / "kernel.v").write_text(rtl.replace("umul_169[15:8]", "umul_169[14:7]"))
    yosys(d, "read_verilog kernel.v; hierarchy -check -top cascade; proc; opt; check -assert; "
          "write_json graph.json", "graph.log")
    try:
        certify(d, rtl=True)
    except ValueError as e:
        assert str(e) == "Lean did not establish equivalence"
        assert not (d / "rtl-certificate.json").exists()
    else:
        raise AssertionError("accepted shifted RTL")
    print("Wrong operand, slice, stale input and shifted RTL rejected")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        for case in ("dot8", "xls6", "xls8"):
            replay(case, Path(tmp))
        mutations(Path(tmp))
