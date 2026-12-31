"""Use the frozen V2 runner with a versioned set of switches."""
import argparse
import csv
import json
from pathlib import Path

import v2
from compare import digest

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--stage", choices=["v2", "v3", "v4"], required=True)
parser.add_argument("--veyk", required=True)
parser.add_argument("--out", type=Path, required=True)
parser.add_argument("--repeat", type=int, default=5)
args = parser.parse_args()
if args.repeat < 1:
    parser.error("repeat must be positive")
if args.stage == "v2":
    v2.VARIANTS["all"] = ["--passes=v2"]
    for name in v2.PASSES:
        v2.VARIANTS["without-" + name][0] = "--passes=v2"
    v2.VARIANTS["reduce"].append("--reduction=legacy")
else:
    extra = "mem loadlicm unroll fuse interchange tile inline specialize".split()
    if args.stage == "v4":
        extra += ["ring", "stencil", "gather", "coldsize", "prefix", "hotinline", "hotlayout"]
    for name in extra:
        v2.PASSES.append(name)
        v2.VARIANTS[name] = ["--passes=" + name]
        v2.VARIANTS["without-" + name] = ["--passes=all", "--disable=" + name]

    if args.stage == "v3":
        for flags in v2.VARIANTS.values():
            if flags and flags[0] == "--passes=all":
                flags[0] = "--passes=v3"

out = args.out.resolve()
out.mkdir(parents=True)
with (out / "commands.jsonl").open("w") as log, (out / "reports.jsonl").open("w") as reports, \
     (out / "samples.csv").open("w", newline="") as samples, (out / "results.csv").open("w", newline="") as summary:
    v2.measure(out, args.repeat, args.veyk, log, reports, csv.writer(samples, lineterminator="\n"),
               csv.writer(summary, lineterminator="\n"))
path = out / "manifest.json"
manifest = json.loads(path.read_text())
manifest["stage"] = args.stage
manifest["inputs"]["benchmarks/matrix.py"] = digest(__file__)
path.write_text(json.dumps(manifest, indent=2) + "\n")
