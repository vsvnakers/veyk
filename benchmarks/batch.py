"""Repeat native main inside one process, using the measured objects and one linker."""
import csv
import json
from pathlib import Path
import platform
import random
import subprocess
import sys
import tempfile

from compare import digest

BATCH = 32
ROUNDS = 21
VARIANTS = ["gcc", "clang", "none", "all"]
CASES = ["weighted_diff", "gather"]


def measure(bench, output):
    manifest = json.loads((bench / "manifest.json").read_text())
    target = platform.machine() + "-native"
    with (bench / "results.csv").open() as f:
        hashes = {(r["case"], r["variant"]): r["object_sha256"]
                  for r in csv.DictReader(f) if r["target"] == target}
    cc = manifest["tools"]["clang"]["path"]
    if digest(cc) != manifest["tools"]["clang"]["sha256"]:
        raise ValueError("Clang changed since collection")
    rng = random.Random(25032)
    with tempfile.TemporaryDirectory() as temp, output.open("x", newline="") as log:
        work = Path(temp)
        harness = Path(__file__).resolve().with_suffix(".c")
        subprocess.run([cc, "-std=c17", "-O2", f"-DBATCH={BATCH}", "-c", harness,
                        "-o", "batch.o"], cwd=work, check=True)
        writer = csv.writer(log, lineterminator="\n")
        writer.writerow(["target", "case", "variant", "round", "position", "calls",
                         "batch_wall_ns", "batch_cpu_ns", "signature"])
        for case in CASES:
            expected = manifest["reference"][case]
            for variant in VARIANTS:
                kernel = bench / target / case / variant / "kernel.o"
                if digest(kernel) != hashes[case, variant]:
                    raise ValueError(f"{case} {variant} object changed")
                subprocess.run([cc, kernel, "batch.o", "-Wl,--wrap=main", "-o", variant],
                               cwd=work, check=True)
            for step in range(ROUNDS + 1):
                order = VARIANTS.copy()
                rng.shuffle(order)
                for position, variant in enumerate(order):
                    p = subprocess.run(["./" + variant], cwd=work, check=True, timeout=30,
                                       capture_output=True, text=True)
                    if p.stdout.splitlines() != [expected] * BATCH:
                        raise ValueError(f"{case} {variant} output mismatch")
                    wall, cpu = map(int, p.stderr.split())
                    writer.writerow([target, case, variant, step, position, BATCH, wall, cpu, expected])
            print(case, "batch PASS", flush=True)


if __name__ == "__main__":
    measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]))
