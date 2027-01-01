"""Reconstruct F7 bindings, H3.3 proposals and V4.7 timing summaries offline."""
from hashlib import sha256
import json
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "benchmarks"))
sys.path.insert(0, str(ROOT / "benchmarks/v46"))
from v46.replay import raw, evaluate, Graph, read, emit, testbench, obligations, CHECK, solve
from certificate import generate
from joint import paths, propose, rank

DATA = ROOT / "benchmarks/reference/v47-linux-aarch64"


def certificates():
    for name in ("xls6", "xls8", "dot8"):
        d = DATA / "certificates" / name
        before = raw(d / "raw.ir").decode()
        for stamp, file, other in [
                ("certificate.json", "Equivalent.lean", raw(d / "opt.ir").decode()),
                ("rtl-certificate.json", "RTL.lean", json.loads(raw(d / "graph.json")))]:
            assert generate(before, other) == raw(d / file).decode()
            proof = read(d / stamp)
            assert proof["result"] == "PROVED"
            for f, digest in proof["sha256"].items():
                assert sha256(raw(d / f)).hexdigest() == digest
        if name == "xls8":
            for f in ("kernel.v", "graph.json", "raw.ir", "opt.ir"):
                assert raw(d / f) == raw(DATA / "cascade" / f)


def evidence(d, config, plan):
    row = read(d / "evidence.json")
    proof = read(d / "proof.json")
    assert proof["result"] == "PROVED" and proof["sha256"]["pipe.v"] == row["rtl"]
    for f, digest in proof["sha256"].items():
        assert sha256(raw(d / f)).hexdigest() == digest
    assert row["latency"] == plan["latency"] and row["name"] == d.name
    for phase in ("base", "step"):
        prefix, cases = obligations(raw(d / "actual.smt2").decode(), plan["latency"], phase)
        query = prefix + "".join("(push)\n" + c + CHECK + "(pop)\n" for c in cases)
        assert raw(d / (phase + ".smt2")) == query.encode()
        assert raw(d / (phase + ".answers")).decode().splitlines() == ["unsat"] * len(cases)
        if "--z3" in sys.argv:
            assert solve(query).splitlines() == ["unsat"] * len(cases)
    assert raw(d / "rtl.txt") == raw(d / "gates.txt") and raw(d / "rtl.txt").startswith(b"PASS count=")
    for f, key in (("routed.spef", "spef"), ("paths.rpt", "report"), ("mapped.v", "mapped")):
        assert sha256(raw(d / f)).hexdigest() == row[key]
    with tempfile.TemporaryDirectory() as tmp:
        for f in ("mapped.v", "paths.rpt"):
            (Path(tmp) / f).write_bytes(raw(d / f))
        assert paths(Path(tmp), config["count"]) == row["paths"]
        assert paths(Path(tmp), 1) == row["paths"][:1]
    assert row["paths"][0]["slack"] == row["setup"]
    debt = [max(0, round((config["guard"] - t["slack"]) * 10000)) for t in row["paths"]]
    assert sum(v > 0 for v in debt) == row["below"] and sum(debt) / 10000 == row["deficit_ns"]
    sta = raw(d / "route.log").decode().split("ROUTED_TIMING\n")[1]
    assert f'Design area {row["area"]} um^2' in sta
    assert f'worst slack max {row["setup"]:.4f}' in sta and f'worst slack min {row["hold"]:.4f}' in sta
    assert row["drc"] == 0 and b"*D_NET" in raw(d / "routed.spef")
    return row


def audit(top):
    root = DATA / top
    config = read(root / "joint.json")
    result = read(root / "joint-result.json")
    g = Graph(json.loads(raw(root / "graph.json"))["modules"][top])
    base = read(root / "s2/plan.json")
    sample = read(root / "s2/evidence.json")
    assert sample["report"] == config["report"] and config["seed"] == "s2"
    traces, plans = propose(g, base, sample["paths"], config["latency"], config["guard"], config["alternate"])
    assert traces == config["traces"] and len(traces) == config["count"] == 32
    assert sum(bool(t["nodes"] and t["deficit"]) for t in traces) == sample["below"] > 1
    assert not propose(g, base, sample["paths"], 5, 0, True)[1]
    assert not propose(g, base, [dict(start="rst", end="in_ready", slack=-1)], 5, .2, True)[1]
    single = propose(g, base, sample["paths"][:1], config["latency"], .2, True)[1]
    assert plans[0]["cost"] != single[0]["cost"]
    by_name = {"j" + str(p["limit"]) + ("r" if p["late"] else "f"): p for p in plans}
    assert config["control"] and config["variants"] == ["s2", *by_name, "s3"]
    rows = []
    for name in config["variants"]:
        d = root / name
        plan = by_name[name] if name in by_name else g.schedule(int(name[1:]))
        pipe, monitor = emit(g, top, plan, True)
        assert read(d / "plan.json") == plan and raw(d / "pipe.v") == pipe.encode()
        assert raw(d / "monitor.vh") == monitor.encode()
        assert raw(d / "tb.v") == testbench(g, top, plan["latency"]).encode()
        rows.append(evidence(d, config, plan))
    assert rank(rows, result["growth"], config["latency"]) == result["selected"]
    assert rows == result["candidates"]
    assert rank(rows, 0, base["latency"]) == "s2"
    for key, value in (("drc", 1), ("hold", -.1), ("setup", -.1), ("latency", 6)):
        assert rank([dict(rows[0], **{key: value})], .3, 5) is None
    print(top, result["selected"], flush=True)


if __name__ == "__main__":
    certificates()
    for top in ("cascade", "accumulate"):
        audit(top)
    for name in ("software", "confirmation"):
        assert evaluate(DATA / name) == read(DATA / name / "summary.json")
    assert raw(DATA / "software/sizes.csv") == raw(DATA / "confirmation/sizes.csv")
    print("Certificate sources, schedules, timing choices and paired results reproduced")
