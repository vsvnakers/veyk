"""Summarize paired results in balanced blocks and flag identical code."""
import csv
import json
from pathlib import Path
import statistics
import sys


def rows(path):
    with path.open() as stream:
        return list(csv.DictReader(stream))


def summarize(directory, runs=("primary", "repeat")):
    builds = rows(directory / "sizes.csv")
    summary = {}
    for project in ("sqlite", "fmt"):
        hashes = {r["variant"]: r["elf_sha256"] for r in builds if r["case"] == project}
        extra = {"revisit", "peel"} if "revisited" in builds[0] else {"affinity", "chain"}
        if "loop_cases" in builds[0]:
            extra = {"loop", "cases"}
        if "dispatch_sites" in builds[0]:
            extra = {"dispatch", "scratch"}
        if "context_sites" in builds[0]:
            extra = {"specialize", "nested"}
        if "edge_sites" in builds[0]:
            extra = {"edges", "layout"}
        control = "separate" if "cross_sha256" in builds[0] else "clang"
        if set(hashes) != {control, "base", "both", *extra}:
            raise ValueError("missing build")
        results = summary[project] = {}
        signatures = set()
        for run in runs:
            samples = [s for s in rows(directory / (run + ".csv")) if s["case"] == project]
            signatures.update(s["signature"] for s in samples)
            times = {(s["variant"], int(s["round"])): int(s["cpu_ns"]) for s in samples}
            if len(times) != 155 or len(samples) != 155 or len(signatures) != 1:
                raise ValueError("incomplete or mismatched measurements")
            for v in hashes:
                if any(sum(s["round"] != "0" and s["variant"] == v and int(s["position"]) == i
                           for s in samples) != 6 for i in range(5)):
                    raise ValueError("unbalanced sample order")
                record = results.setdefault(v, dict(identical=sorted(k for k in hashes
                                                                     if v != k and hashes[v] == hashes[k])))
                # A block is a complete Latin square, balanced by position.
                blocks = [sum(times["base", i] for i in range(j, j + 5)) /
                          sum(times[v, i] for i in range(j, j + 5)) for j in range(1, 31, 5)]
                record[run] = dict(median=round(statistics.median(
                    times["base", i] / times[v, i] for i in range(1, 31)), 5),
                    blocks=[round(x, 5) for x in blocks], wins=sum(x > 1 for x in blocks))
    return summary


if __name__ == "__main__":
    print(json.dumps(summarize(Path(sys.argv[1])), indent=2))
