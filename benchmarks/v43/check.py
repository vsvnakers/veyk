"""Recompute vector signatures and check the recorded proof and mapping outcomes."""
import gzip
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tests/lab"))
from dot import vectors  # noqa: E402


def require(ok, what):
    if not ok:
        raise ValueError(what)


def check(base):
    def record(name):
        return json.loads((base / name).read_text())

    data = gzip.decompress((base / "vectors.txt.gz").read_bytes())
    inputs = list(vectors())
    require(data == "".join(f"{a:016x} {b:016x}\n" for a, b in inputs).encode(), "vectors")
    expected = [sum(((a >> j) & 255) * ((b >> j) & 255) for j in range(0, 64, 8)) for a, b in inputs]
    output = gzip.decompress((base / "outputs.txt.gz").read_bytes())
    require([int(v, 16) for v in output.splitlines()] == expected, "XLS outputs")
    for name in ("plain", "dot"):
        sim = record(name + "/simulation.json")
        require(sim["inputs"] == sha256(data).hexdigest() and sim["count"] == len(inputs), "input hash")
        require(sim["outputs"] == sha256(output).hexdigest() and sim["status"] == "TESTED", "RTL hash")
        require(record(name + "/xls.json")["raw_to_optimized"] == "PROVED", "XLS equivalence")
        area = re.search(r"Chip area for module .*?: ([0-9.]+)", (base / name / "synth.log").read_text())
        slack = re.search(r"worst slack max ([-0-9.]+)", (base / name / "timing.log").read_text())
        require(area and slack and float(area[1]) > 0, "mapping reports")
        print(name, len(inputs), "vectors, mapped area", area[1], "max slack", slack[1])
    require(record("dot/report.json")["width_equivalence"] == "PROVED", "width proof")
    require(record("proof/report.json")["status"] == "PROVED", "rewrite proof")
    require(record("negative/report.json")["status"] == "FAILED" and
            not (base / "negative/verified.ll").exists(), "negative result")
    match = re.search(r"define-fun x0 .*?\s+#x([0-9a-f]+)", (base / "negative/counterexample.txt").read_text())
    require(match and int(match[1], 16) != 0, "expected a distinguishing x for 8x and 9x")
    print("Recorded outcomes consistent. Replay the SMT queries separately for solver checks.")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
