"""Replay F5 statements and H3.1 decisions, including held-out negative cases."""
from copy import deepcopy
import gzip
import json
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/feedback"))
from proof import certificate
from retime import BASE, SEARCH, baseline, proposals, read, sha, split
from run import choose, retry

ARCHIVE = ROOT / "benchmarks/reference/v45-linux-aarch64"


def lean(path, valid):
    p = subprocess.run(["lean", "-DwarningAsError=true", path.name], cwd=path.parent,
                       capture_output=True, text=True, timeout=60)
    if valid:
        allowed = ({"'stream' does not depend on any axioms"} if path.name == "Stream.lean" else
                   {"'aligned' does not depend on any axioms", "'aligned' depends on axioms: [propext]"})
        assert p.returncode == 0 and p.stdout.strip() in allowed, (p.stdout, p.stderr)
    else:
        assert p.returncode and "tactic 'rfl' failed" in p.stdout, (p.stdout, p.stderr)
    print(path.name, "checked" if valid else "rejected")


def negative(gold, graph, tmp):
    # Change the delay of one product while leaving every other lane intact.
    bad = deepcopy(graph)
    cells = bad["modules"]["veyk_data"]["cells"].values()
    bank = next(c["connections"] for c in cells if c["type"] == "$dffe"
                and len(c["connections"]["Q"]) == 16)
    add = next(c["connections"] for c in cells if c["type"] == "$add"
               and c["connections"]["A"][:16] == bank["Q"])
    add["A"][:16] = bank["D"]
    # Duplicate one product instead of summing two distinct products.
    wrong = deepcopy(graph)
    gate = next(c["connections"] for c in wrong["modules"]["veyk_data"]["cells"].values()
                if c["type"] == "$add" and len(c["connections"]["Y"]) == 17)
    gate["B"] = gate["A"]
    for name, mutated in [("Bypass", bad), ("Duplicate", wrong)]:
        file = tmp / (name + ".lean")
        file.write_text(certificate(gold, mutated, 1))
        lean(file, False)
    # A swapped port, missing enable or different valid depth must fail translation.
    for field in ("v0", "advance", "valid"):
        bad = deepcopy(graph)
        top = bad["modules"]["dot8"]
        if field == "valid":
            top["netnames"]["valid"]["bits"].pop()
        else:
            instance = next(c["connections"] for c in top["cells"].values() if c["type"] == "veyk_data")
            instance[field] = instance["v1"]
        try:
            certificate(gold, bad, 1)
        except ValueError:
            continue
        raise AssertionError(field)


def raw(path):
    return gzip.decompress(path.read_bytes()) if path.suffix == ".gz" else path.read_bytes()


def replay(tmp):
    kernel, original, feedback, log = baseline(BASE)
    cuts = ["mul", "pair"]
    assert proposals(kernel, feedback, cuts, 0.15) == cuts
    assert proposals(kernel, feedback, cuts, 0.09) == []
    control = deepcopy(feedback)
    control["routed"]["end"] = {"name": "in_ready"}
    assert not proposals(kernel, control, cuts, 1)
    assert split(original, "off", False) == original
    lean(ROOT / "tools/feedback/Stream.lean", True)
    gold = json.loads(raw(ARCHIVE / "ref.json.gz"))
    rows = []
    for stage in ("loop", "isolated", "enable"):
        folder = ARCHIVE / stage
        plan = read(folder / "plan.json")
        assert plan["report_sha256"] == log and plan["baseline"] == feedback
        assert plan["isolate"] == (stage != "loop")
        decision = read(folder / "decision.json")
        assert choose(feedback, deepcopy(decision["candidates"]), 0.20, 3) == decision["selected"]
        for row in decision["candidates"]:
            cut = row["name"]
            d = folder / cut
            proof = read(d / "proof.json")
            for k, path in (("rtl", d / "kernel.v"), ("graph", d / "data.json.gz"),
                            ("query", d / "Aligned.lean"), ("reference", ARCHIVE / "ref.json.gz")):
                assert sha(raw(path)) == proof[k], path
            assert split(original, cut, plan["isolate"]) == (d / "kernel.v").read_text()
            graph = json.loads(raw(d / "data.json.gz"))
            assert certificate(gold, graph, row["latency"] - 2) == (d / "Aligned.lean").read_text()
            lean(d / "Aligned.lean", True)
            if stage == "loop" and cut == "mul":
                negative(gold, graph, tmp)
            assert "SAT proof finished - no model found: SUCCESS" in raw(d / "formal.log.gz").decode()
            assert sha(raw(d / "mapped.v.gz")) == (d / "mapped.sha256").read_text().split()[0]
            assert (d / "simulation.txt").read_bytes() == (d / "gates.txt").read_bytes()
            assert "PASS count=10225" in (d / "gates.txt").read_text()
            assert read(d / "xls.json") == dict(latency=row["latency"], ii=1)
            assert row["latency"] == 2 + int(cut != "off")
            assert proof["result"] == row["proof"] == "PROVED"
            assert raw(d / "routed.spef.gz").strip()
            before, route = (d / "route.log").read_text().split("ROUTED_TIMING\n")
            mapped = raw(d / "mapped.v.gz").decode()
            assert SEARCH["trace"](kernel, mapped, before) == row["mapped"]
            assert SEARCH["trace"](kernel, mapped, route) == row["routed"]
            assert f'worst slack max {row["routed"]["setup_ns"]:.4f}' in route
            assert f'worst slack min {row["hold_ns"]:.4f}' in route
            assert f'Design area {row["area_um2"]} um^2' in route
            assert row["drc_bytes"] == 0
            if stage != "enable":
                rows.append(dict(row, name=f"{stage}/{cut}", isolate=plan["isolate"]))
    assert retry(read(ARCHIVE / "loop/decision.json")["candidates"]) == cuts
    result = read(ARCHIVE / "result.json")
    assert choose(feedback, rows, 0.20, 3) == result["selected"] and result["candidates"] == rows
    assert choose(feedback, deepcopy(rows), 0.10, 3) == "isolated/pair"
    auto = read(ARCHIVE / "auto/result.json")
    assert auto["selected"] == "isolated/pair"
    assert auto["candidates"] == [r for r in rows if r["name"].endswith("/pair")]
    for stage in ("loop", "isolated"):
        for name in ("mapped.sha256", "rtl.sha256", "gates.txt"):
            assert raw(ARCHIVE / stage / "pair" / name) == raw(ARCHIVE / "auto" / stage / name)
    sys.path.insert(0, str(ROOT / "benchmarks/v45"))
    from summary import summarize
    assert summarize(ARCHIVE / "software") == read(ARCHIVE / "software/summary.json")
    assert choose(feedback, rows, 0, 3) == "baseline"
    assert choose(feedback, rows, 0.20, 2) == "baseline"
    for key, value in [("hold_ns", -0.1), ("drc_bytes", 1)]:
        assert choose(feedback, [dict(r, **{key: value}) for r in rows], 1, 4) == "baseline"


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as work:
        replay(Path(work))
