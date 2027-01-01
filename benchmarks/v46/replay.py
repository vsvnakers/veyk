"""Audit archived induction inputs, physical selection and paired measurements."""
import gzip
from hashlib import sha256
import json
from pathlib import Path
import sys

from evaluate import evaluate

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/graph"))
from flow import Graph, emit, read, select, testbench
from prove import obligations, CHECK, solve

DATA = ROOT / "benchmarks/reference/v46-linux-aarch64"


def raw(path):
    if path.is_file():
        return path.read_bytes()
    return gzip.decompress(Path(str(path) + ".gz").read_bytes())


def audit(top, rerun):
    directory = DATA / top
    g = Graph(json.loads(raw(directory / "graph.json"))["modules"][top])
    result = read(directory / "result.json")
    rows = []
    for variant in read(directory / "variants.json"):
        d = directory / variant
        plan = g.schedule(int(variant[1:]))
        pipe, monitor = emit(g, top, plan, True)
        assert read(d / "plan.json") == plan and raw(d / "pipe.v") == pipe.encode()
        assert raw(d / "monitor.vh") == monitor.encode()
        assert raw(d / "tb.v") == testbench(g, top, plan["latency"]).encode()
        proof = read(d / "proof.json")
        assert proof["result"] == "PROVED"
        for path, digest in proof["sha256"].items():
            assert sha256(raw(d / path)).hexdigest() == digest, d / path
        for phase in ("base", "step"):
            prefix, cases = obligations(raw(d / "actual.smt2").decode(), plan["latency"], phase)
            query = prefix + "".join("(push)\n" + c + CHECK + "(pop)\n" for c in cases)
            assert raw(d / (phase + ".smt2")) == query.encode()
            if rerun:
                assert solve(query).splitlines() == ["unsat"] * len(cases)
        assert proof["obligations"] == 1 + (2 << plan["latency"])
        r = read(d / "physical.json")
        assert r["name"] == variant and r["latency"] == plan["latency"]
        assert r["rtl"] == proof["sha256"]["pipe.v"]
        assert sha256(raw(d / "mapped.v")).hexdigest() == r["mapped"]
        assert raw(d / "rtl.txt") == raw(d / "gates.txt") and raw(d / "rtl.txt").startswith(b"PASS count=")
        sta = raw(d / "route.log").decode().split("ROUTED_TIMING\n")[1]
        assert f'Design area {r["area"]} um^2' in sta
        assert f'worst slack max {r["setup"]:.4f}' in sta
        assert f'worst slack min {r["hold"]:.4f}' in sta
        assert r["drc"] == 0 and b"*D_NET" in raw(d / "routed.spef")
        rows.append(r)
    winner = select(rows, result["growth"], result["latency"])
    assert result["selected"] == winner and result["candidates"] == rows
    print(top, winner, flush=True)


if __name__ == "__main__":
    for name in ["blend", "delta", "dot8", "accumulate"]:
        audit(name, "--z3" in sys.argv)
    auto = read(DATA / "auto/result.json")
    assert auto["selected"] == "s2"
    assert auto["candidates"] == read(DATA / "blend/result.json")["candidates"][:2]
    assert evaluate(DATA / "software") == read(DATA / "software/summary.json")
    assert raw(DATA / "software/sizes.csv") == raw(DATA / "confirmation/sizes.csv")
    assert evaluate(DATA / "confirmation") == read(DATA / "confirmation/summary.json")
    print("Physical selection and software summaries reproduced")
