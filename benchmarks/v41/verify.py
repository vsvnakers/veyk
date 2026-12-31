"""Recompute V4.1 paired speedups and validate every sample offline."""
import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
import random
from statistics import median

from paired import BATCH, PGO, ROUNDS, VARIANTS, projects
from library import train_reference

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("base", type=Path)
parser.add_argument("--replay", action="store_true")
args = parser.parse_args()
base = args.base
out = base / "v41"
rng = random.Random(410)


def require(test, message):
    if not test:
        raise ValueError(message)


def rows(path):
    with path.open() as f:
        return list(csv.DictReader(f))


def table(path, keys):
    raw = rows(path)
    result = {tuple(r[k] for k in keys.split()): r for r in raw}
    require(len(raw) == len(result), path)
    return result


meta = json.loads((base / "manifest.json").read_text())
refs = meta["reference"]
matrix = table(base / "results.csv", "target case variant")
target, = {t for t, _, _ in matrix if t.endswith("-native")}
data = table(out / ("replay.csv" if args.replay else "paired.csv"), "case variant round")
sizes = table(out / "sizes.csv", "case variant")
profiles = table(out / "profile.csv", "project variant")
cold = table(out / "cold.csv", "project function")
expected_keys = {(name, v) for name, order in VARIANTS.items() for v in order}
require(set(sizes) == expected_keys and len(data) == len(sizes) * (ROUNDS + 1), "paired matrix")
require(set(profiles) == {(name, v) for name in projects.SOURCES for v in PGO}, "profiles")
for name, variants in VARIANTS.items():
    if name in projects.SOURCES:
        refs[name] = projects.reference(name)
        train = train_reference(name)
        require(train != refs[name], "training leakage")
        counts = rows(out / (name + "-entries.csv"))
        require(max(int(r["entries"]) for r in counts) > 0, "missing training counts")
        hits = sum(n == name for n, _ in cold)
        require(hits > 0, "cold pass inactive")
        entries = {r["function"].rsplit(":", 1)[-1]: int(r["entries"]) for r in counts}
        require(all(entries.get(fn) == 0 for n, fn in cold if n == name), "unexpected cold selection")
        symbols = out / (name + "-symbols.csv")
        if symbols.exists():
            names = table(symbols, "function")
            require(all(names[fn,]["training_entries"] == str(num) for fn, num in entries.items()),
                    "profile/symbol mismatch")
            require(all(any(r[v] and int(r[v]) > 0 for r in names.values()) for v in variants),
                    "missing symbol sizes")
        hashes = set()
        for v in PGO:
            r = profiles[name, v]
            hashes.add(r["profile_sha256"])
            require(r["training_signature"] == train and float(r["compile_ms"]) > 0 and
                    r["library_sha256"] == sizes[name, v]["object_sha256"], (name, v))
        require(len(hashes) == 1 and len(next(iter(hashes))) == 64, "unpaired profiles")
        profile = out / name / "train.profdata"
        if profile.exists():
            require(sha256(profile.read_bytes()).hexdigest() in hashes, "profile hash")
        print(name, hits, "cold functions,", len(counts), "instrumented entries")
    for v in variants:
        size = sizes[name, v]
        require(int(size["bytes"]) > 0 and len(size["object_sha256"]) == len(size["elf_sha256"]) == 64, size)
        if (target, name, v) in matrix:
            require(size["object_sha256"] == matrix[target, name, v]["object_sha256"], (name, v))
    for i in range(ROUNDS + 1):
        group = [data[name, v, str(i)] for v in variants]
        require({int(r["position"]) for r in group} == set(range(len(variants))), "positions")
        require(all(r["signature"] == refs[name] and int(r["calls"]) == BATCH[name] and
                    min(int(r["wall_ns"]), int(r["cpu_ns"])) > 0 for r in group), (name, i))
    times = {v: [int(data[name, v, str(i)]["wall_ns"]) / BATCH[name] / 1e6
                 for i in range(1, ROUNDS + 1)] for v in variants}
    print(name, "ms/call", {k: round(median(t), 5) for k, t in times.items()})
    print(name, "bytes", {v: int(sizes[name, v]["bytes"]) for v in variants})
    comparisons = [("all", c) for c in ("gcc", "clang")]
    if name in projects.SOURCES:
        comparisons += [("all-pgo", "all"), ("all-pgo", "clang-pgo"), ("all-pgo", "without-cold-pgo"),
                        ("cold-pgo", "clang-pgo"), ("all-pgo", "gcc")]
    else:
        comparisons.append(("all", "v4"))
        if name == "gather":
            comparisons += [("compact", "v4compact"), ("compact", "gcc"), ("gather", "gcc")]
    for new, old in comparisons:
        ratios = [a / b for a, b in zip(times[old], times[new])]
        boot = sorted(median(rng.choices(ratios, k=ROUNDS)) for _ in range(10000))
        print(name, new, "vs", old, round(median(ratios), 4), "95% interval",
              round(boot[249], 4), round(boot[9749], 4), "wins", sum(x > 1 for x in ratios))
print("Verified", len(data), "paired batches including warmups")
