"""Report paired CPU ratios, whole-block resampling and repeatability."""
import json
from pathlib import Path
from random import Random
from statistics import median
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "v45"))
from summary import summarize

RUNS = ("primary", "repeat", "confirm")


def evaluate(directory):
    data = summarize(directory, RUNS)
    for project in data.values():
        for name, row in project.items():
            blocks = [v for run in RUNS for v in row[run]["blocks"]]
            rng = Random(46)
            samples = sorted(median(rng.choices(blocks, k=len(blocks))) for _ in range(10000))
            ci = [samples[249], samples[9749]]
            row.update(block_median=median(blocks), interval=ci,
                       consistent=ci[0] > 1 and "base" not in row["identical"] and
                       all(row[r]["median"] > 1 and row[r]["wins"] >= 4 for r in RUNS))
    return data


if __name__ == "__main__":
    print(json.dumps(evaluate(Path(sys.argv[1])), indent=2))
