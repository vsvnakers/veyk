"""Verify the archived V4 batch data without a compiler or Docker."""
import csv
import hashlib
import itertools
import json
import random
from pathlib import Path
from statistics import median
import sys

HERE = Path(__file__).resolve().parent
root = Path(sys.argv[1])
meta = json.loads((root / "manifest.json").read_text())
expected = meta["reference"]


def require(cond, msg):
    if not cond:
        raise ValueError(msg)


def table(path, keys):
    with (root / path).open() as f:
        rows = list(csv.DictReader(f))
    indexed = {tuple(x[k] for k in keys.split()): x for x in rows}
    require(len(indexed) == len(rows), "duplicate row in " + path)
    return indexed


hashes = json.loads((root / "v4/inputs.json").read_text())
for f in [HERE / "measure.py", HERE.parent / "batch.c"]:
    require(hashes[f.name] == hashlib.sha256(f.read_bytes()).hexdigest(), f)
matrix = table("results.csv", "target case variant")
data = table("v4/paired.csv", "case variant round")
sizes = table("v4/sizes.csv", "case variant")
coverage = table("v4/coverage.csv", "case variant")
cases = ["dot", "weighted_diff", "stencil", "gather"]
require(set(coverage) == set(itertools.product(cases[:3], ["clang", "v3", "all"])), "coverage matrix")
require(len(data) == 4*8*22 and len(sizes) == 4*8, "incomplete data")
runs = {"primary": data}
if (root / "exploratory").is_dir():
    require(table("exploratory/sizes.csv", "case variant") == sizes, "exploratory objects changed")
    runs["exploratory"] = table("exploratory/paired.csv", "case variant round")
    require(runs["exploratory"].keys() == data.keys(), "incomplete exploratory data")
rng = random.Random(404)
target, = {t for t, _, _ in matrix if t.endswith("-native")}
for c in cases:
    new = {"stencil": "stencil", "gather": "compact"}.get(c, "ring")
    variants = ["gcc", "clang", "none", "v3", "all", new, "gcc3", "clang3"]
    for run, records in runs.items():
        for r in range(22):
            rows = [records[c, v, str(r)] for v in variants]
            require({int(x["position"]) for x in rows} == set(range(8)), (run, c, r))
            require(all(x["signature"] == expected[c] and x["calls"] == "32" and
                        min(int(x["wall_ns"]), int(x["cpu_ns"])) > 0 for x in rows), (run, c, r))
    for v in variants:
        h = sizes[c, v]["object_sha256"]
        if (target, c, v) in matrix:
            require(matrix[target, c, v]["object_sha256"] == h, (c, v))
        if (c, v) in coverage:
            row = coverage[c, v]
            scalar, vector = int(row["scalar_elements"]), int(row["vector_elements"])
            require(row["signature"] == expected[c] and min(scalar, vector) >= 0 and
                    scalar + vector == 1024**2, (c, v))
            print(c, v, "vector share", round(vector / 1024**2, 5))
    chosen = new if c == "gather" else "all"

    def times(v, records=data):
        return [int(records[c, v, str(r)]["wall_ns"]) / 32e6 for r in range(1, 22)]

    print(c, "ms/call", {v: round(median(times(v)), 5) for v in variants})
    print(c, "bytes", {v: int(sizes[c, v]["bytes"]) for v in variants})
    for v in ["v3", "clang", "gcc", "gcc3", "clang3"]:
        ratios = [x/y for x, y in zip(times(v), times(chosen))]
        # Keep all 32 invocations in a round together when resampling.
        estimates = sorted(median(rng.choices(ratios, k=len(ratios))) for _ in range(10000))
        print(c, chosen, "speedup vs", v, round(median(ratios), 4),
              "wins", sum(x > 1 for x in ratios), "95% interval",
              round(estimates[249], 4), round(estimates[9749], 4))
    if "exploratory" in runs:
        earlier = runs["exploratory"]
        ratios = [x/y for x, y in zip(times("v3", earlier), times(chosen, earlier))]
        print(c, "exploratory vs v3", round(median(ratios), 4), "wins", sum(x > 1 for x in ratios))
print("Verified", len(data), "paired batches including warmups per run for", ", ".join(runs))
