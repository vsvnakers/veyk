"""Recompute the supplementary V3 signatures and compare every reduction policy offline."""
import argparse
import csv
import hashlib
from itertools import product
import json
import random
from pathlib import Path
from statistics import geometric_mean, median

import ssa
import feedback
import probes
import projects
from audit import require


def rows(path, filename, fields):
    with (path / filename).open() as f:
        records = list(csv.DictReader(f))
    data = {tuple(r[k] for k in fields.split()): r for r in records}
    require(len(data) == len(records), filename + " duplicate rows")
    return data


def positive(values, count):
    values = list(map(float, values.split()))
    return len(values) == count and all(0 < x < float("inf") for x in values)


def libraries(path, stage):
    data = rows(path, "projects/projects.csv", "project compiler")
    compilers = ["gcc", "clang", "none", "all"] + (["v3"] if stage == "v4" else [])
    require(set(data) == set(product(projects.SOURCES, compilers)), "libraries")
    for name in projects.SOURCES:
        expected = projects.reference(name)
        require(data[name, "none"]["elf_sha256"] == data[name, "clang"]["elf_sha256"], name)
        for cc in compilers:
            r = data[name, cc]
            require(r["signature"] == expected and positive(r["run_ms"], 7), (name, cc))
            clean = sum(float(r[k]) for k in ("library_ms", "client_ms", "link_ms"))
            print(name, cc, "build / rebuild / median process (ms) / .text (B)",
                  round(clean, 2), r["rebuild_ms"], median(map(float, r["run_ms"].split())), r["text_bytes"])


def profiles(path):
    data = rows(path, "feedback/feedback.csv", "compiler pgo thin")
    require(set(data) == set(product(["all", "clang"], "01", "01")), "feedback matrix")
    expected = feedback.reference(7937)
    training = feedback.reference(397, 1 << 18)
    require(training != expected, "training and evaluation must be distinguishable")
    hashes = set()
    for (_, pgo, thin), r in data.items():
        require(r["training_signature"] == training, "training signature")
        require(r["signature"] == expected and positive(r["runtime_ms"], 7), "feedback signature")
        require((int(r["cache_files"]) > 0) == (thin == "1"), "ThinLTO cache")
        if pgo == "1":
            hashes.add(r["profile_sha256"])
        else:
            require(not r["profile_sha256"], "unexpected profile")
    require(len(hashes) == 1 and len(hashes.pop()) == 64, "expected one shared profile")
    print("PGO and ThinLTO verified", len(data), "combinations")


def uart(path, manifest):
    data = rows(path, "probes/isolation.csv", "case variant")
    base = rows(path, "results.csv", "target case variant")
    require(set(data) == set(product(manifest["reference"], ["gcc", "clang", "all"])), "UART matrix")
    for (case, v), r in data.items():
        require(r["signature"] == manifest["reference"][case] and
                r["original"] == base["rv64imc-lp64", case, v]["text_bytes"], (case, v))
        require(0 < int(r["main_bytes"]) + int(r["window_bytes"]) <= int(r["shared_uart"]), (case, v))
    print("RV64 shared UART verified", len(data), "builds")


def worksets(path, manifest):
    records = (path / "probes/decision.jsonl").read_text().splitlines()
    plans = {p["policy"]: p for p in map(json.loads, records)}
    policies = probes.policies(manifest)
    require(len(plans) == len(records) and set(plans) == set(policies), "decisions")
    if "walk" in plans:
        print("walk applied", plans["walk"]["walk"], plans["walk"]["window_bytes"], "bytes")
    choices = ["keep", "late", "pair", "full"]
    for policy in [*choices, "auto"]:
        d = next(r for r in plans[policy]["decisions"] if r["terms"] == 4)
        require(set(d["costs"]) == set(choices) and d["choice"] in choices and
                d["selected"] == (d["choice"] != "keep"), policy)
        if policy != "auto":
            require(d["choice"] == policy, "forced policy " + policy)
        print(policy, "chose", d["choice"], plans[policy]["window_bytes"], "bytes")
    data = rows(path, "probes/worksets.csv", "table_kib distribution round policy")
    sizes = (10, 14, 18, 22)
    steps = range(manifest["repetitions"] + 1)
    require(len(data) == len(sizes) * len(probes.DISTRIBUTIONS) * len(steps) * len(plans), "worksets")
    ratios = []
    print("KiB distribution", *policies, "(median ms) best-forced auto/best")
    for bits, mode in product(sizes, range(len(probes.DISTRIBUTIONS))):
        size = str(1 << (bits - 8))
        dist = probes.DISTRIBUTIONS[mode]
        signature = probes.reference(bits, mode)
        samples = {p: [] for p in plans}
        for step in steps:
            positions = set()
            for p in plans:
                r = data[size, dist, str(step), p]
                positions.add(int(r["position"]))
                require(r["signature"] == signature and int(r["kernel_ns"]) > 0, (size, dist, p))
                if step:
                    samples[p].append(int(r["kernel_ns"]))
            require(positions == set(range(len(plans))), "positions")
        times = {p: median(x) for p, x in samples.items()}
        best = min(choices, key=times.get)
        ratios.append(times["auto"] / times[best])
        print(size, dist, *(round(times[p] / 1e6, 3) for p in policies), best, round(ratios[-1], 3))
    print(len(data), "runs with warmup. Geometric mean of auto/best", round(geometric_mean(ratios), 3))


def paired_intervals(path):
    # Resample whole paired rounds, keeping all calls within a batch together.
    data = rows(path, "batch.csv", "case variant round")
    rng = random.Random(390)
    for case in ("weighted_diff", "gather"):
        for cc in ("gcc", "clang", "none"):
            ratios = [int(data[case, "all", str(i)]["batch_wall_ns"]) /
                      int(data[case, cc, str(i)]["batch_wall_ns"]) for i in range(1, 22)]
            bootstrap = sorted(median(rng.choices(ratios, k=len(ratios))) for _ in range(10000))
            print(case, "all /", cc, "paired median and 95% interval",
                  *(round(x, 4) for x in (median(ratios), bootstrap[249], bootstrap[9749])))


def check_ssa(path, filename):
    data = rows(path, filename, "slots depth round compiler")
    require(len(data) == 160, "SSA matrix")
    for slots, depth in product((1, 8, 32, 64, 65), (1, 8)):
        source = hashlib.sha256(ssa.source(slots, depth).encode()).hexdigest()
        objects = set()
        times = {}
        for compiler in ("v2", "v3"):
            times[compiler] = []
            live = slots if compiler == "v2" else (slots + 1) // 2
            phis = 0 if slots > 64 else ssa.COPIES * depth * live
            for step in range(8):
                row = data[str(slots), str(depth), str(step), compiler]
                require(row["source_sha256"] == source and int(row["functions"]) == ssa.COPIES, "SSA input")
                require(int(row["phis"]) == phis, "unexpected PHI count")
                objects.add(row["object_sha256"])
                if step:
                    times[compiler].append(float(row["pass_wall_ms"]))
        require(len(objects) == 1, "V2 and V3 produced different SSA objects")
        print(filename, slots, depth, "slots/depth, V2 / V3 ms", *(median(t) for t in times.values()))


def compare_repeat(path):
    for filename, fields, metrics in [
        ("results.csv", "target case variant", "object_sha256 elf_sha256 signature text_bytes"),
        ("projects/projects.csv", "project compiler", "elf_sha256 signature text_bytes"),
    ]:
        first = rows(path, filename, fields)
        second = rows(path / "repeat", filename, fields)
        require(first.keys() == second.keys(), filename + " repeat coverage")
        for k in first:
            for field in metrics.split():
                require(first[k][field] == second[k][field], (filename, k, field))
        print(filename, len(first), "identical sets of signatures, sizes and hashes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    root = parser.parse_args().directory
    metadata = json.loads((root / "manifest.json").read_text())
    libraries(root, metadata.get("stage"))
    profiles(root)
    uart(root, metadata)
    worksets(root, metadata)
    if (root / "batch.csv").exists():
        paired_intervals(root)
    for filename in ("ssa.csv", "ssa-concurrent.csv"):
        if (root / filename).exists():
            check_ssa(root, filename)
    if (root / "repeat").is_dir():
        compare_repeat(root)
