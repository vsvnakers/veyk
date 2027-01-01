"""Reconstruct F11 results, rerun H4.1 on the original routes and audit V5.1."""
import argparse
import gzip
from pathlib import Path
import shutil
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
for path in ("tools/graph", "benchmarks/v46", "benchmarks/v48"):
    sys.path.insert(0, str(ROOT / path))
from dag import certify
from evaluate import evaluate
from explore import check_source, digest, eligible, finish, read
from netlist import CELLS, check
from pairs import evaluate_pairs
from ppa import validate

DATA = ROOT / "benchmarks/reference/v51-linux-aarch64"
PREVIOUS = DATA.parent / "v50-linux-aarch64/narrow/filter"
LIBRARY = Path(__file__).with_name("cells.v")


def restore(folder, dst):
    for path in folder.rglob("*"):
        if path.is_file():
            out = dst / path.relative_to(folder)
            out.parent.mkdir(exist_ok=True, parents=True)
            if path.suffix == ".gz":
                out.with_suffix("").write_bytes(gzip.decompress(path.read_bytes()))
            else:
                shutil.copyfile(path, out)


def software():
    for tag in ("first", "software", "confirmation"):
        d = DATA / tag
        assert evaluate(d) == read(d / "summary.json")
        assert digest(d / "sizes.csv") == digest(DATA / "software/sizes.csv")
    for tag in ("software", "alternate"):
        d = DATA / tag
        assert evaluate_pairs(d) == read(d / "pairs.json")
        repeat = DATA / ("recheck-" + tag)
        assert digest(d / "sizes.csv") == digest(repeat / "sizes.csv")
        assert evaluate_pairs(repeat, seed=5107) == read(repeat / "pairs.json")
        for project in ("sqlite", "fmt"):
            counts = d / (project + ".edges")
            assert (d / "sizes.csv").read_text().count(digest(counts)) == 5
            lines = counts.read_text().splitlines()
            assert lines[0].startswith("VEYKC1 ")
            rows = [line.split("\t") for line in lines[1:]]
            if project == "sqlite":
                assert [r[-1] for r in rows if r[1] == "vdbeUnbind"] == ["64", "64"]
                assert [r[-1] for r in rows if r[1].startswith("sqlite3_step.veyk.ctx.")] == [
                    "4165" if tag == "alternate" else "64"]
            else:
                assert any(".veyk.ctx." in r[0] and "vformat_to" in r[1] and r[-1] == "25000"
                           for r in rows)
    print("Recomputed three timing sets and four paired trials")


def translations(root, lean):
    for mode in ("narrow", "full"):
        restore(DATA / mode, root / mode)
        for top in ("satmix", "satprod", "flagmix", "flagprod"):
            d = root / mode / top
            assert digest(d / "source.cpp") == digest(ROOT / "examples/hls/bounded.cpp")
            assert check_source(d) == top
            assert read(d / "kernel.json")["contract"] == ("sat" if top.startswith("sat") else "flag")
            if lean:
                proof = read(d / "dag.json")
                certify(d)
                assert proof == read(d / "dag.json")
    print("Checked eight signed translations")


def mutations(d):
    # Bypass the file checksum here to exercise the actual equivalence engine.
    target = d / "routed.v"
    original = target.read_text()
    for old, new, reason in ((".D(_0068_)", ".D(1'b0)", "equivalence failed"),
                             (".CLK(clknet_4_3_0_clk)", ".CLK(rst)", "different clock")):
        assert old in original
        target.write_text(original.replace(old, new, 1))
        try:
            check(d, LIBRARY, d / "cec")
        except ValueError as err:
            assert reason in str(err), err
        else:
            raise AssertionError("accepted " + new)
        finally:
            target.write_text(original)
        assert not (d / "cec/equivalence.json").exists()
        print("Rejected", new)


def routes(root, rerun, capture):
    assert digest(LIBRARY) == CELLS
    d = root / "filter"
    restore(PREVIOUS, d)
    shutil.copyfile(LIBRARY, root / "cells.v")
    decision = read(d / "selection.json")
    candidates = eligible(d)
    assert candidates == ["p0000", "p0014", "p0002"]
    if rerun or capture:
        finish(d, decision["limits"], simulate_gates=False, net_equiv=True)
        if capture:
            capture.mkdir()
            for name in candidates:
                shutil.copytree(d / name / "cec", capture / name)
            shutil.copyfile(d / "selection.json", capture / "selection.json")
        if capture:
            mutations(d / "p0002")
            return
    evidence = root / "archive"
    restore(DATA / "cec", evidence)
    chosen = read(evidence / "selection.json")
    refs = chosen.pop("net_equiv")
    assert chosen == decision and set(refs) == set(candidates)
    for name in candidates:
        validate(d / name)
        sub = evidence / name
        assert digest(sub / "equivalence.json") == refs[name]
        proof = read(sub / "equivalence.json")
        assert proof["result"] == "PROVED" and proof["cells"] == CELLS
        assert set(proof["inputs"]) == {"pipe.v", "mapped.v", "routed.v"}
        for f, h in proof["inputs"].items():
            assert digest(d / name / f) == h
        for f, h in proof["evidence"].items():
            assert digest(sub / f) == h
            if f.endswith(".log"):
                assert "Networks are equivalent" in (sub / f).read_text()
        if rerun:
            fresh = read(d / name / "cec/equivalence.json")
            for field in ("result", "interface", "cells", "inputs", "pins"):
                assert fresh[field] == proof[field]
    if rerun:
        mutations(d / "p0002")
    print("Checked all three routed state transitions")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--capture", type=Path)
    p.add_argument("--cec", action="store_true")
    p.add_argument("--lean", action="store_true")
    args = p.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        routes(root, args.cec, args.capture)
        if not args.capture:
            translations(root, args.lean)
            software()
