"""Run on a fresh graph.sh output, including actual RTL mutations."""
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/graph"))
from flow import Graph, build, continue_search, read, select
from prove import Counterexample, prove
from rtl import emit

work = Path(sys.argv[1])


def negative(root):
    source = root / "s3"
    for name, old, new, expected in [
        ("reset", "if (rst) valid <= 0", "if (rst) valid <= 1", "base"),
        ("stall", "if (advance) begin", "if (1'b1) begin", "step"),
        ("bypass", "v0_s2 <= v0_s1", "v0_s2 <= v0_s0", "step"),
        ("sum", "assign out = result", "assign out = result ^ 1", "step"),
    ]:
        d = root / name
        d.mkdir()
        for f in ["pipe.v", "monitor.vh", "plan.json", "proof.json"]:
            shutil.copy(source / f, d)
        rtl = (d / "pipe.v").read_text()
        assert rtl.count(old) == 1
        (d / "pipe.v").write_text(rtl.replace(old, new))
        try:
            prove(d)
        except Counterexample as e:
            assert str(e) == expected and not (d / "proof.json").exists()
            assert (d / (expected + ".model")).read_text().startswith("sat\n")
            print(name, "rejected", expected, flush=True)
        else:
            raise AssertionError(name)


def check():
    lean = subprocess.run(["lean", "-DwarningAsError=true", ROOT / "tools/graph/Induction.lean"],
                          capture_output=True, text=True, check=True)
    assert lean.stdout.strip() == "'pipeline' does not depend on any axioms"
    (work / "induction.txt").write_text(lean.stdout)
    for name in ("blend", "delta", "dot8", "accumulate"):
        d = work / name
        graph = read(d / "graph.json")["modules"][name]
        g = Graph(graph)
        peaks = []
        for v in read(d / "variants.json"):
            p = read(d / v / "plan.json")
            plan = g.schedule(p["limit"])
            design, monitor = emit(g, name, plan, True)
            assert p == plan and design == (d / v / "pipe.v").read_text()
            assert monitor == (d / v / "monitor.vh").read_text()
            assert read(d / v / "proof.json")["obligations"] == 1 + (2 << p["latency"])
            peaks.append(p["peak"])
        assert len(peaks) >= 3 and peaks == sorted(set(peaks), reverse=True)
        next(iter(graph["cells"].values()))["type"] = "$dff"
        try:
            Graph(graph)
        except ValueError:
            pass
        else:
            raise AssertionError("state in combinational graph")
    negative(work / "blend")
    for label, flags in [("unit", (False, False, True)), ("late", (True, True, True)),
                         ("shared", (True, False, False))]:
        d = work / label
        d.mkdir()
        for file in ("kernel.v", "xls.json", "xls-check.txt"):
            shutil.copy(work / "blend" / file, d)
        build(d, "blend", [3], *flags)
    rows = [dict(name="s1", latency=2, area=100, setup=-0.1, hold=0.01, drc=0, end="dff"),
            dict(name="s2", latency=3, area=130, setup=0.3, hold=0.01, drc=0, end="in_ready")]
    assert continue_search(rows[0], 0.2) and not continue_search(rows[1], 0.4)
    assert select(rows, 0.3, 3) == "s2" and select(rows, 0.2, 3) is None
    assert select(rows, 0.4, 2) is None
    for k, v in [("drc", 1), ("hold", -0.1)]:
        assert select([dict(r, **{k: v}) for r in rows], 0.6, 4) is None


if __name__ == "__main__":
    check()
