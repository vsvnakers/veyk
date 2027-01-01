"""Reconstruct the translations, legal schedules, proof obligations and measurements."""
import gzip
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
for path in ("tools/graph", "benchmarks/v46", "benchmarks/v48"):
    sys.path.insert(0, str(ROOT / path))
from dag import certify
from evaluate import evaluate
from explore import Graph, plans, read, eligible, finish, check_source, digest, testbench
from pairs import evaluate_pairs
from prove import solve
from ppa import choose

DATA = ROOT / "benchmarks/reference/v50-linux-aarch64"


def software():
    for tag in ("initial", "concurrent", "retest"):
        group = DATA / tag
        for case in ("software", "confirmation"):
            assert evaluate(group / case) == read(group / case / "summary.json")
        assert digest(group / "software/sizes.csv") == digest(group / "confirmation/sizes.csv")
    for piece in ("sizes.csv", "sqlite.edges", "fmt.edges", "sites.jsonl"):
        assert digest(DATA / "retest/software" / piece) == digest(DATA / "concurrent/software" / piece)
    for tag in ("initial/software", "concurrent/software", "retest/software", "alternate"):
        directory = DATA / tag
        assert evaluate_pairs(directory) == read(directory / "pairs.json")
        for project in ("sqlite", "fmt"):
            path = directory / (project + ".edges")
            lines = path.read_text().splitlines()
            assert lines[0].startswith("VEYKE1 ") and all(row.startswith("main\t") for row in lines[1:])
            if project == "sqlite":
                expected = 4165 if tag == "alternate" else 64
                assert f"main\tsqlite3_step\t5\t{expected}" in lines
            else:
                assert len(lines) == 2 and lines[1].endswith("\t0\t25000")
            sizes = (directory / "sizes.csv").read_text()
            assert sizes.count(digest(path)) == 5
    print("Recomputed six timing sets and four order-balanced trials")


def hardware(root):
    for mode in ("narrow", "full"):
        for name in ("filter", "dotpair", "butterfly", "polynomial"):
            folder = root / mode / name
            assert check_source(folder) == name
            assert digest(folder / "source.cpp") == digest(ROOT / "examples/hls/graphs.cpp")
            if "--lean" in sys.argv:
                stamp = read(folder / "dag.json")
                certify(folder)
                assert stamp == read(folder / "dag.json")
    d = root / "narrow/filter"
    search = read(d / "search.json")
    g = Graph(read(d / "graph.json")["modules"]["filter"], signed_mul=True)
    candidates = list(plans(g, "filter", **search["options"]["space"]))
    rows = read(d / "trials.json")
    assert len(candidates) == len(rows) == 20
    assert eligible(d) == ["p0000", "p0014", "p0002"]
    count = 0
    for row, (name, plan, rtl, monitor) in zip(rows, candidates):
        sub = d / name
        assert (name, plan["peak"], plan["register_bits"], plan["latency"]) == (
            row["name"], row["peak"], row["bits"], row["latency"])
        assert row["status"] == "PROVED" and read(sub / "plan.json") == plan
        assert rtl == (sub / "pipe.v").read_text() and monitor == (sub / "monitor.vh").read_text()
        assert testbench(g, "filter", plan["latency"]) == (sub / "tb.v").read_text()
        assert (sub / "rtl.txt").read_text().startswith("PASS count=")
        count += read(sub / "proof.json")["obligations"]
        if "--z3" in sys.argv:
            for phase in ("base", "step"):
                result = solve((sub / (phase + ".smt2")).read_text())
                assert result.splitlines() == (sub / (phase + ".answers")).read_text().splitlines()
    assert count == 484
    decision = read(d / "selection.json")
    winner = digest(d / "selected.v")
    finish(d, decision["limits"], simulate_gates=False)
    assert decision == read(d / "selection.json") and digest(d / "selected.v") == winner
    assert decision["selected"] == "p0002"
    assert choose(decision["candidates"], latency=2) is None
    assert choose(decision["candidates"], scenarios=tuple(decision["candidates"][0]["corners"]),
                  latency=4, min_mhz=160) == "p0014"
    print("Replayed eight translations, 20 schedules and 484 obligations")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for mode in ("narrow", "full"):
            for f in (DATA / mode).rglob("*"):
                if f.is_file():
                    out = root / f.relative_to(DATA)
                    out.parent.mkdir(exist_ok=True, parents=True)
                    if f.suffix == ".gz":
                        out.with_suffix("").write_bytes(gzip.decompress(f.read_bytes()))
                    else:
                        out.write_bytes(f.read_bytes())
        hardware(root)
    software()
