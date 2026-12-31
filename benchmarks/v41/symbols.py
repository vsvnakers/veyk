"""Map training entries onto defined functions in the measured library objects."""
import csv
from pathlib import Path
import subprocess
import sys

from paired import VARIANTS, projects
from library import PGO, digest


def collect(base):
    out = base / "v41"
    with (out / "sizes.csv").open() as f:
        objects = {(r["case"], r["variant"]): r["object_sha256"] for r in csv.DictReader(f)}
    for name in projects.SOURCES:
        with (out / (name + "-entries.csv")).open() as f:
            counts = {r["function"].rsplit(":", 1)[-1]: int(r["entries"]) for r in csv.DictReader(f)}
        names = set(counts)
        sizes = {}
        for v in VARIANTS[name]:
            obj = (out if v in PGO else base / "projects") / name / v / "lib.o"
            if digest(obj) != objects[name, v]:
                raise ValueError("object changed")
            listing = subprocess.check_output(["llvm-nm-18", "-S", "--defined-only", obj], text=True)
            for line in listing.splitlines():
                fields = line.split(maxsplit=3)
                if len(fields) != 4 or fields[2] not in ("t", "T", "W") or fields[3].startswith("$"):
                    continue
                fn = fields[3]
                names.add(fn)
                sizes[fn, v] = int(fields[1], 16)
        with (out / (name + "-symbols.csv")).open("w", newline="") as f:
            writer = csv.writer(f, lineterminator="\n")
            writer.writerow(["function", "training_entries", *VARIANTS[name]])
            for fn in sorted(names, key=lambda f: (-counts.get(f, -1), f)):
                writer.writerow([fn, counts.get(fn, ""), *(sizes.get((fn, v), "") for v in VARIANTS[name])])
        print(name, len(names), "symbol and profile names")


if __name__ == "__main__":
    collect(Path(sys.argv[1]).resolve())
