"""Replay the signed bridge, scenario search and two timing protocols offline."""
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
for module in ("benchmarks/v46", "benchmarks/v48", "tools/graph"):
    sys.path.insert(0, str(ROOT / module))

from evaluate import evaluate
from pairs import evaluate_pairs
from bridge import generate, MODES, prove
from flow import read, digest
from workload import raw, restore, scale, CASES, RC
from pareto import collect, search

DATA = ROOT / "benchmarks/reference/v49-linux-aarch64"


def signed(root):
    for width in ("full", "narrow"):
        for top, mode in MODES.items():
            f = DATA / width / top
            d = root / width / top
            d.mkdir(parents=True)
            (d / "bridge.json").write_bytes(raw(f / "bridge.json"))
            stamp = read(f / "bridge.json")
            assert stamp["result"] == "PROVED" and stamp["mode"] == mode
            for name, h in stamp["sha256"].items():
                (d / name).write_bytes(raw(f / name))
                assert digest(d / name) == h
            assert digest(d / "source.cpp") == digest(ROOT / "examples/hls/signed.cpp")
            assert read(d / "kernel.json")["name"] == top
            lean = generate(read(d / "kernel.json"), raw(d / "raw.ir").decode(),
                            raw(d / "opt.ir").decode(), mode)
            assert lean == (d / "Bridge.lean").read_text()
            assert b"SAT proof finished - no model found: SUCCESS!" in raw(f / "sat.log")
            if "--prove" in sys.argv:
                prove(d, mode)
                assert read(d / "bridge.json") == stamp
    print("Checked six signed translations")


def reject(operation, message):
    try:
        operation()
    except ValueError as e:
        assert message in str(e), e
        return
    raise AssertionError(message)


def physical(root):
    restore(root, root / "narrow/mac", True)
    data = DATA / "search"
    assert digest(data / "sobel.hex") == digest(root / "sobel.hex")
    for group in ("ref", "compact"):
        for case in CASES:
            d = root / group / case
            source = data / group / case
            for f in source.iterdir():
                name = f.name.removesuffix(".gz")
                (d / name).write_bytes(raw(source / name))
            (d / "sobel.hex").write_bytes(raw(data / "sobel.hex"))
            for name, factors in RC.items():
                (d / (name + ".spef")).write_text(scale((d / "routed.spef").read_text(), *factors))
    saved = read(data / "selection.json")
    limits = saved["limits"]
    assert search(root, **limits) == saved
    assert len(saved["candidates"]) == 8
    assert all(len(r["corners"]) == 9 for r in saved["candidates"])
    assert digest(root / "selected.v") == digest(root / saved["selected"] / "pipe.v")
    assert saved["selected"] == "ref/s1i1"
    assert search(root, search=0)["selected"] == "ref/s1i0"
    assert search(root, min_mhz=175)["selected"] == "compact/s2i0"
    assert search(root, area=0, power=0)["selected"] == "compact/s2i1"
    assert search(root, area=0, speed=0)["selected"] == "compact/s1i1"
    reject(lambda: search(root, max_mw=1.1, min_mhz=175), "no feasible")
    assert search(root, depth="2", isolate="0")["selected"].endswith("/s2i0")
    reject(lambda: search(root, max_area=1), "no feasible")
    assert not (root / "selected.v").exists() and not (root / "selected-routed.v").exists()
    (d / "low.spef").write_bytes(raw(d / "high.spef"))
    reject(lambda: collect(d, True, True), "bad RC")
    (d / "trace.vcd").write_bytes(b"")
    reject(lambda: collect(d, True, True), "missing VCD")


def software():
    d = DATA / "software"
    for name in ("software", "confirmation"):
        assert evaluate(DATA / name) == read(DATA / name / "summary.json")
    assert digest(d / "sizes.csv") == digest(DATA / "confirmation/sizes.csv")
    assert evaluate_pairs(d) == read(d / "pairs.json")
    for project, count in (("sqlite", 9086), ("fmt", 876)):
        header, *sites = (d / (project + ".edges")).read_text().splitlines()
        assert header.startswith("VEYKE1 ") and len(sites) == count
        assert len(set(line.rsplit("\t", 1)[0] for line in sites)) == count
        assert [s.split("\t")[-1] for s in sites if
                s.startswith("sqlite3VdbeExec\tsqlite3BtreeNext\t")] == (
                    ["28", "0"] if project == "sqlite" else [])
    print("Recomputed full and paired timing summaries")


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        signed(Path(tmp))
        physical(Path(tmp))
    software()
