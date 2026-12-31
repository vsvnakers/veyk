"""Repeat paired batches with a new shuffle and hash-checked, unchanged ELFs."""
import csv
import json
from pathlib import Path
import random
import shutil
import sys
import tempfile

from paired import VARIANTS, projects, digest, sample


def replay(base, output, tmp):
    refs = json.loads((base / "manifest.json").read_text())["reference"]
    with (base / "v41/sizes.csv").open() as f:
        hashes = {(r["case"], r["variant"]): r["elf_sha256"] for r in csv.DictReader(f)}
    rng = random.Random(4111)
    with output.open("x", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow("case,round,position,variant,calls,signature,wall_ns,cpu_ns".split(","))
        for name, variants in VARIANTS.items():
            expected = projects.reference(name) if name in projects.SOURCES else refs[name]
            paths = {}
            for v in variants:
                app = tmp / (name + "-" + v)
                shutil.copyfile(base / "v41" / name / (v + ".elf"), app)
                if digest(app) != hashes[name, v]:
                    raise ValueError("ELF hash mismatch")
                app.chmod(0o700)
                paths[v] = app
            sample(w, paths, name, expected, rng)
            print(name, "replayed", flush=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        replay(Path(sys.argv[1]), Path(sys.argv[2]), Path(tmp))
