"""XLS container side of the optional Lean IR check."""
from hashlib import sha256
import json
from pathlib import Path
import re
import runpy
import sys

lab = runpy.run_path(str(Path(__file__).resolve().parents[1] / "lab/veyk-lab.py"))


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def lower(root, phase):
    top = json.loads((root / "kernel.json").read_text())["name"]
    if (not re.fullmatch(r"[A-Za-z_]\w*", top) or
            json.loads((root / "report.json").read_text())["status"] != "GENERATED"):
        raise ValueError("invalid source")
    if phase == "ir":
        lab["xls_ir"](root, top)
    elif phase == "emit":
        result = json.loads((root / "certificate.json").read_text())
        hashes = {f: digest(root / f) for f in ("raw.ir", "opt.ir", "Equivalent.lean")}
        if result != dict(result="PROVED", sha256=hashes):
            raise ValueError("stale certificate")
        lab["xls_comb"](root, top)
        lab["write"](root / "xls.json", dict(raw_to_optimized="PROVED", rtl="GENERATED", top=top,
                                             checker="lean", ir=hashes["opt.ir"],
                                             rtl_sha256=digest(root / "kernel.v")))
    else:
        raise ValueError(phase)


if __name__ == "__main__":
    lower(Path(sys.argv[1]), sys.argv[2])
