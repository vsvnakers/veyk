"""Alternate ABBA and BAAB against a same-binary control."""
import csv
import json
from pathlib import Path
from random import Random
from statistics import median
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "v41"))
from paired import BATCH, run
from library import projects, digest

PROJECTS = ("sqlite", "fmt")
POLICIES = ("base", "dispatch", "scratch", "both")


def orders(policies=POLICIES, seed=4820):
    rng = Random(seed)
    for block in range(48):
        for name in PROJECTS:
            for v in rng.sample(policies, len(policies)):
                yield block, name, v, ("ABBA" if block % 2 == 0 else "BAAB")


def variants(d):
    if "context_sites" in (d / "sizes.csv").read_text().splitlines()[0]:
        return ("base", "specialize", "nested", "both")
    if "edge_sites" in (d / "sizes.csv").read_text().splitlines()[0]:
        return ("base", "edges", "layout", "both")
    return POLICIES


def measure(d, reference=projects.reference, seed=4820):
    expected = {n: [reference(n)] * BATCH[n] for n in PROJECTS}
    with (d / "sizes.csv").open() as f:
        for r in csv.DictReader(f):
            app = d / "bin" / r["case"] / r["variant"]
            if digest(app) != r["elf_sha256"]:
                raise ValueError("changed binary")
            run(app)
    with (d / "pairs.csv").open("x") as stream:
        log = csv.writer(stream, lineterminator="\n")
        log.writerow("block,project,policy,order,cpu0,cpu1,cpu2,cpu3".split(","))
        for block, name, v, order in orders(variants(d), seed):
            times = []
            for label in order:
                p = run(d / "bin" / name / ("base" if label == "A" else v))
                if p.stdout.splitlines() != expected[name]:
                    raise ValueError("wrong result")
                times.append(int(p.stderr.split()[1]))
            log.writerow([block, name, v, order, *times])


def evaluate_pairs(d, seed=4820):
    policies = variants(d)
    ratios = {n: {v: [] for v in policies} for n in PROJECTS}
    with (d / "pairs.csv").open() as f:
        data = list(csv.reader(f))[1:]
    assert len(data) == 48 * len(policies) * len(PROJECTS)
    for row, (i, n, v, order) in zip(data, orders(policies, seed)):
        assert row[:4] == [str(i), n, v, order] and len(row) == 8
        a, b, c, e = map(int, row[4:])
        assert min(a, b, c, e) > 0
        x, y = a + e, b + c
        ratios[n][v].append(x / y if order == "ABBA" else y / x)
    for group in ratios.values():
        for v, values in group.items():
            rng = Random(48)
            samples = sorted(median(rng.choices(values, k=len(values))) for _ in range(10000))
            group[v] = dict(median=median(values), wins=sum(x > 1 for x in values),
                            interval=[samples[249], samples[9749]])
    return ratios


if __name__ == "__main__":
    root = Path(sys.argv[1])
    measure(root)
    print(json.dumps(evaluate_pairs(root), indent=2))
