"""Verify a V2, V3 or V4 reference from CSV and JSON. No compiler or Docker required."""
import argparse
from collections import defaultdict
import csv
import gzip
import hashlib
import json
from pathlib import Path
import statistics

import batch
from replay import ROUNDS, VARIANTS

ROOT = Path(__file__).resolve().parents[1]
DEFAULT = ROOT / "benchmarks/reference/v2-linux-aarch64"
PASSES = "ssa fold algebra cfg cse load dce licm reduce".split()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def key(row):
    return row["target"], row["case"], row["variant"]


def pass_names(variants):
    if "mem" in variants:
        base = PASSES + "mem loadlicm unroll fuse interchange tile inline specialize".split()
        return base + [p for p in ("ring", "stencil", "gather", "coldsize", "prefix", "hotinline", "hotlayout") if p in variants]
    return PASSES


def check(path):
    manifest = json.loads((path / "manifest.json").read_text())
    for name, expected in manifest["inputs"].items():
        source = (ROOT / name).resolve()
        if name == "benchmarks/matrix.py" and expected == "1358a5ed69951a40c3b2d8a54116579b6196b1f8b816d87b23af9f3dcf630051":
            source = ROOT / "benchmarks/reference/v3-linux-aarch64/matrix.py.txt"
        if name == "benchmarks/matrix.py" and expected == "ee388a03bdeebecc1f4dc65eea17f1b06962309d9dfbb3f2511a92ee9257edf3":
            source = ROOT / "benchmarks/reference/v4-linux-aarch64/matrix.py.txt"
        if name == "benchmarks/matrix.py" and expected == "07fd51ffc7e87da82563236d6dc8f9a28cd651ae5c0a1d91ef979cca3289b49e":
            source = ROOT / "benchmarks/reference/v41-linux-aarch64/matrix.py.txt"
        require(ROOT in source.parents and hashlib.sha256(source.read_bytes()).hexdigest() == expected,
                "checkout and measured input differ: " + name)
    with (path / "results.csv").open() as f:
        results = list(csv.DictReader(f))
    data = {key(r): r for r in results}
    targets = sorted({t for t, _, _ in data})
    require(len(targets) == 2 and "rv64imc-lp64" in targets, "missing target")
    cases = list(manifest["reference"])
    require(set(cases) == {"dot", "weighted_diff", "stencil", "window", "gather", "branches"},
            "unexpected cases")
    variants = list(manifest["variants"])
    names = pass_names(variants)
    require(set(variants) == set(names) | {"without-" + p for p in names} |
            {"gcc", "clang", "none", "observe", "all"}, "unexpected variants")
    expected = {(t, c, v) for t in targets for c in cases for v in variants}
    require(len(results) == len(expected) and set(data) == expected, "bad result matrix")
    samples = defaultdict(list)
    with (path / "samples.csv").open() as f:
        for row in csv.DictReader(f):
            samples[key(row)].append(row)
    require(set(samples) == expected, "bad sample matrix")
    reports = defaultdict(list)
    report = path / "reports.jsonl"
    with (report.open() if report.exists() else gzip.open(path / "reports.jsonl.gz", "rt")) as f:
        for line in f:
            r = json.loads(line)
            require(key(r) in data, "unrecognized pass report")
            reports[key(r)].append(r)
    count = manifest["repetitions"] + 1
    for k, row in data.items():
        t, c, v = k
        group = samples[k]
        require([int(s["round"]) for s in group] == list(range(count)), (k, "rounds"))
        require(all(s["signature"] == manifest["reference"][c] for s in group + [row]),
                (k, "signature"))
        for field in ["compile_ms", "link_ms", "qemu_ms" if t == "rv64imc-lp64" else "native_ms"]:
            middle = statistics.median(float(s[field]) for s in group[1:])
            require(round(middle, 5) == float(row[field]), (k, field))
        if v in ("none", "observe"):
            for field in ("object_sha256", "elf_sha256"):
                require(row[field] == data[t, c, "clang"][field], (k, field))
        enabled = set(names) if v == "all" else set(names) & {v}
        if v.startswith("without-"):
            enabled = set(names) - {v[8:]}
        require({r["pass"] for r in reports[k]} == enabled, (k, "pass selection"))
        require(sum(r["changed"] for r in reports[k]) == int(row["changes"]), (k, "change count"))
    for t in targets:
        for c in cases:
            for step in range(count):
                positions = {int(samples[t, c, v][step]["position"]) for v in variants}
                require(positions == set(range(len(variants))), (t, c, step))
    print(f"Verified {len(results)} configurations, {count * len(results)} samples including warmups")
    return data, targets, cases


def summarize(data, targets, cases):
    for t in targets:
        print("\n" + t)
        for field in ["compile_ms", "text_bytes"] + (["native_ms"] if t.endswith("-native") else []):
            print(f"{field:15}", *(f"{v:>10}" for v in ("gcc", "clang", "none", "observe", "all")))
            for case in cases:
                print(f"{case:15}", *(f"{float(data[t, case, v][field]):10.3f}"
                      for v in ("gcc", "clang", "none", "observe", "all")))
            for baseline in ("gcc", "clang", "none"):
                ratios = [float(data[t, c, "all"][field]) / float(data[t, c, baseline][field])
                          for c in cases]
                print(f"  all / {baseline}: geometric mean {statistics.geometric_mean(ratios):.3f}, "
                      f"max {max(ratios):.3f} ({cases[ratios.index(max(ratios))]})")
        print("single pass    IR changes   different ELFs vs none   different ELFs without vs all")
        for name in pass_names({k[2] for k in data}):
            changes = sum(int(data[t, c, name]["changes"]) for c in cases)

            def different(a, b):
                return sum(data[t, c, a]["elf_sha256"] != data[t, c, b]["elf_sha256"] for c in cases)

            print(f"{name:15} {changes:10} {different(name, 'none'):24} "
                  f"{different('without-' + name, 'all'):31}")


def replay_summary(path, data, cases):
    groups = defaultdict(list)
    with (path / "replay.csv").open() as f:
        for row in csv.DictReader(f):
            require(row["target"].endswith("-native") and
                    data[key(row)]["signature"] == row["signature"], "replay signature")
            groups[row["case"], row["variant"]].append(row)
    require(set(groups) == {(c, v) for c in cases for v in VARIANTS}, "replay matrix")
    require(all(len(rows) == ROUNDS + 1 for rows in groups.values()), "incomplete replay")
    print(f"\nNative replay, {ROUNDS} measured rounds and one warmup")
    print(f"{'case':15}", *(f"{v:>14}" for v in VARIANTS))
    print("  Paired ratios give median all / baseline and rounds where all was faster")
    for case in cases:
        for step in range(ROUNDS + 1):
            positions = {int(groups[case, v][step]["position"]) for v in VARIANTS}
            require(positions == set(range(len(VARIANTS))), (case, step))
        times = {}
        for v in VARIANTS:
            group = groups[case, v]
            require([int(r["round"]) for r in group] == list(range(ROUNDS + 1)), (case, v))
            times[v] = [float(r["native_ms"]) for r in group[1:]]

        def ratio(v):
            ratios = [a / b for a, b in zip(times["all"], times[v])]
            return f"{statistics.median(ratios):.3f} ({sum(x < 1 for x in ratios)}/{ROUNDS})"

        print(f"{case:15}", *(f"{statistics.median(times[v]):14.4f}" for v in VARIANTS))
        print("  ", *(f"{v} {ratio(v)}" for v in VARIANTS if v != "all"))


def batch_summary(path, data):
    groups = defaultdict(list)
    with (path / "batch.csv").open() as f:
        for row in csv.DictReader(f):
            require(row["target"].endswith("-native") and int(row["calls"]) == batch.BATCH and
                    row["signature"] == data[key(row)]["signature"], "batch signature")
            groups[row["case"], row["variant"]].append(row)
    require(set(groups) == {(c, v) for c in batch.CASES for v in batch.VARIANTS}, "batch matrix")
    require(all(len(rows) == batch.ROUNDS + 1 for rows in groups.values()), "incomplete batch")
    print(f"\nNative batches of {batch.BATCH} calls, {batch.ROUNDS} measured rounds and one warmup")
    for case in batch.CASES:
        for step in range(batch.ROUNDS + 1):
            positions = {int(groups[case, v][step]["position"]) for v in batch.VARIANTS}
            require(positions == set(range(len(batch.VARIANTS))), (case, step))
        for field in ("batch_wall_ns", "batch_cpu_ns"):
            times = {}
            for v in batch.VARIANTS:
                rows = groups[case, v]
                require([int(r["round"]) for r in rows] == list(range(batch.ROUNDS + 1)), (case, v))
                times[v] = [int(r[field]) / batch.BATCH / 1e6 for r in rows[1:]]
            print(case, field, "ms/call",
                  *(f"{v} {statistics.median(t):.4f}" for v, t in times.items()))
            for v in ("gcc", "clang", "none"):
                ratios = [a / b for a, b in zip(times["all"], times[v])]
                print(f"  all / {v} paired {statistics.median(ratios):.4f}, "
                      f"faster in {sum(x < 1 for x in ratios)}/{batch.ROUNDS}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path, default=DEFAULT)
    path = parser.parse_args().directory
    data, targets, cases = check(path)
    summarize(data, targets, cases)
    if (path / "replay.csv").exists():
        replay_summary(path, data, cases)
    if (path / "batch.csv").exists():
        batch_summary(path, data)
