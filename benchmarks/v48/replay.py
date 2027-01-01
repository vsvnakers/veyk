"""Offline reconstruction of F8, H3.4 and both V4.8 measurement protocols."""
from copy import deepcopy
import gzip
from hashlib import sha256
import json
from pathlib import Path
import sys
import tempfile

from pairs import evaluate_pairs
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/graph"))
sys.path.insert(0, str(ROOT / "benchmarks/v46"))
from evaluate import evaluate
from mac import read, check, Graph, emit, testbench, generate, timing_source
from ppa import validate, collect, choose, CORNERS
from prove import obligations, solve, CHECK

DATA = ROOT / "benchmarks/reference/v48-linux-aarch64"


def raw(path):
    return path.read_bytes() if path.exists() else gzip.decompress(Path(str(path) + ".gz").read_bytes())


def verify(d, manifest):
    for f, h in manifest.items():
        assert sha256(raw(d / f)).hexdigest() == h, d / f


def audit(w):
    d = DATA / f"mac{w}"
    manifest = read(d / "mac.json")
    verify(d, manifest["sha256"])
    g = Graph(json.loads(raw(d / "graph.json"))["modules"]["mac"], signed_mul=True)
    signed = generate(raw(d / "raw.ir").decode(), raw(d / "opt.ir").decode(), g, w)
    timing = timing_source(g, w)
    for name, content in (("Signed", signed), ("Timing", timing)):
        assert content.encode() == raw(d / (name + ".lean"))
        if "--lean" in sys.argv:
            with tempfile.TemporaryDirectory() as t:
                check(Path(t), name, content)
    assert manifest["width"] == w and manifest["timing"]
    assert manifest["variants"] == ["s1i0", "s1i1", "s2i0", "s2i1"]
    rows = []
    for v in manifest["variants"]:
        sub = d / v
        plan = g.schedule(int(v[1]))
        rtl, monitor = emit(g, "mac", plan, v[3] == "1")
        assert plan == read(sub / "plan.json")
        assert rtl.encode() == raw(sub / "pipe.v") and monitor.encode() == raw(sub / "monitor.vh")
        assert testbench(g, "mac", plan["latency"]).encode() == raw(sub / "tb.v")
        proof = read(sub / "proof.json")
        assert proof["result"] == "PROVED"
        verify(sub, proof["sha256"])
        for phase in ("base", "step"):
            prefix, cases = obligations(raw(sub / "actual.smt2").decode(), plan["latency"], phase)
            query = prefix + "".join("(push)\n" + c + CHECK + "(pop)\n" for c in cases)
            assert raw(sub / (phase + ".smt2")) == query.encode()
            assert raw(sub / (phase + ".answers")).decode().splitlines() == ["unsat"] * len(cases)
            if "--z3" in sys.argv:
                assert solve(query).splitlines() == ["unsat"] * len(cases)
        assert raw(sub / "rtl.txt").startswith(b"PASS count=")
        if w == 16:
            assert raw(sub / "rtl.txt") == raw(sub / "gates.txt") == raw(sub / "routed.txt")
            with tempfile.TemporaryDirectory() as t:
                tmp = Path(t) / v
                tmp.mkdir()
                for file in sub.iterdir():
                    if file.is_file():
                        name = file.name.removesuffix(".gz")
                        (tmp / name).write_bytes(raw(sub / name))
                validate(tmp)
                rows.append(collect(tmp, plan))
    if w == 16:
        result = read(d / "selection.json")
        assert choose(rows, **result["limits"]) == result["selected"] == "s1i1"
        assert result["candidates"] == rows
        assert choose(rows, min_mhz=175) == "s2i0"
        assert choose(rows, area=0, power=0) == "s2i1"
        assert choose(rows, min_mhz=175, max_mw=1.2) is None
        assert choose(rows, corners="typ", min_mhz=175, max_mw=1.2) == "s1i1"
        for key in ("setup", "hold"):
            broken = deepcopy(rows)
            for r in broken:
                r["corners"][CORNERS[-1]][key] = -0.001
            assert choose(broken) is None
        assert choose([dict(r, drc=1) for r in rows]) is None
    print("MAC", w, "checked", flush=True)


if __name__ == "__main__":
    for width in (16, 17):
        audit(width)
    for name in ("software", "confirmation"):
        assert evaluate(DATA / name) == read(DATA / name / "summary.json")
    assert raw(DATA / "software/sizes.csv") == raw(DATA / "confirmation/sizes.csv")
    assert evaluate_pairs(DATA / "software") == read(DATA / "software/pairs.json")
    print("Reproduced corner selection and CPU summaries")
