"""Audit a saved V4.4 run using Python, with optional Z3 proof replay."""
import argparse
import csv
import gzip
import hashlib
import json
from pathlib import Path
import re
import runpy
import statistics
import subprocess

ROOT = Path(__file__).resolve().parents[2]
api = runpy.run_path(str(ROOT / "docker/lab/search.py"))


def require(condition, item):
    if not condition:
        raise ValueError(f"evidence mismatch for {item}")


def text(path):
    return gzip.decompress(path.read_bytes()).decode() if path.suffix == ".gz" else path.read_text()


def digest(data):
    return hashlib.sha256(data).hexdigest()


def cpu(folder):
    with (folder / "paired.csv").open() as stream:
        rows = list(csv.DictReader(stream))
    with (folder / "sizes.csv").open() as stream:
        builds = list(csv.DictReader(stream))
    for project in ("sqlite", "fmt"):
        batches = [r for r in rows if r["case"] == project]
        variants = {r["variant"] for r in builds if r["case"] == project}
        require(variants == {"base", "both", "clang", "path", "pressure"}, project)
        require(len({r["signature"] for r in batches}) == 1 and len(batches) == 110, project)
        pairs = {(int(r["round"]), r["variant"]): int(r["cpu_ns"]) for r in batches}
        require(len(pairs) == 110, project)
        for variant in sorted(variants):
            ratios = [pairs[i, "base"] / pairs[i, variant] for i in range(1, 22)]
            print(folder.name, project, variant, f"{statistics.median(ratios):.4f}x vs base")


def hardware(folder):
    report = json.loads((folder / "results.json").read_text())
    rows = report["candidates"]
    names = {f"{name}/s{i}" for name in api["FORMS"] for i in range(1, 4)}
    require({r["name"] for r in rows} == names and len(rows) == len(names), folder)
    for row in rows:
        d = folder / row["name"]
        api["check_form"](d.parent)
        require((d.parent / "xls-check.txt").read_text().strip() == "Verified equivalent", d)
        require(digest((d / "kernel.v").read_bytes()) == (d / "rtl.sha256").read_text().strip(), d)
        require("SAT proof finished - no model found: SUCCESS" in text(d / "formal.log.gz"), d)
        sim = text(d / "simulation.txt")
        require(sim.startswith("PASS count=10225 ") and sim == text(d / "gates.txt"), d)
        synth = text(d / "synth.log.gz")
        require(row["registers"] == api["registers"](synth), d)
        require(row["area"] == float(api["scalar"](r"Chip area for module .*?: ([0-9.]+)", synth)), d)
        slack = float(api["scalar"](r"^worst slack max ([-0-9.]+)$", text(d / "timing.log")))
        latency = json.loads(text(d / "xls.json"))["latency"]
        reason = "latency" if latency > report["limit"] else "setup" if slack < 0 else "eligible"
        require((row["latency"], row["slack"], row["reason"]) == (latency, slack, reason), d)
    winner = api["select"](rows, report["objective"])
    require(winner and winner == report["winner"], folder)
    require("model found: FAIL" in text(folder / "control/negative.log.gz"), "stall mutation")
    placed = folder / winner
    require(digest(gzip.decompress((placed / "mapped.v.gz").read_bytes())) ==
            text(placed / "mapped.sha256").split()[0], "mapped hash")
    before, timing = text(placed / "route.log").split("ROUTED_TIMING\n")
    feedback = json.loads(text(folder / "feedback.json"))
    kernel = json.loads(text(placed.parent / "kernel.json"))
    netlist = text(placed / "mapped.v.gz")
    for stage, log in (("mapped", before), ("routed", timing)):
        require(api["trace"](kernel, netlist, log) == feedback[stage], stage)
    margins = [float(api["scalar"](rf"^worst slack {k} ([-0-9.]+)$", timing)) for k in ("max", "min")]
    require(text(placed / "drc.txt").strip() == "drc.rpt bytes 0" and min(margins) >= 0, winner)
    print(len(rows), "candidates,", winner, "routed setup and hold", *margins)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--z3", action="store_true")
    args = parser.parse_args()
    data = ROOT / "benchmarks/reference/v44-linux-aarch64"
    vectors, expected = (text(data / name).splitlines() for name in ("vectors.txt.gz", "opt.txt.gz"))
    require(len(vectors) == len(expected) == 10225, "vector count")
    for line, value in zip(vectors, expected):
        a, b = [int(s, 16).to_bytes(8, "little") for s in line.split()]
        require(sum(x*y for x, y in zip(a, b)) == int(value, 16), line)
    if args.z3:
        for path in sorted(data.rglob("*.smt2")):
            result = subprocess.run(["z3", path], text=True, capture_output=True, timeout=60, check=True)
            expected = "sat" if "counterexamples" in path.parts else "unsat"
            require(result.stdout.splitlines()[0] == expected, path)
            print(path.relative_to(data), expected)
    hardware(data / "search")
    tight = json.loads(text(data / "tight/results.json"))
    rows = tight["candidates"]
    require(len(rows) == 12 and api["select"](rows, tight["objective"]) == tight["winner"], "tight")
    for r in rows:
        for f in ("gates.txt", "rtl.sha256", "mapped.sha256"):
            require(text(data / "tight" / r["name"] / f) == text(data / "search" / r["name"] / f), f)
        slack = float(api["scalar"](r"^worst slack max ([-0-9.]+)$",
                                    text(data / "tight" / r["name"] / "timing.log")))
        reason = "latency" if r["latency"] > tight["limit"] else "setup" if slack < 0 else "eligible"
        require((r["reason"], r["slack"]) == (reason, slack), r["name"])
    for run in ("pgo", "replay"):
        cpu(data / run)


if __name__ == "__main__":
    main()
