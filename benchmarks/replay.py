"""Time the already validated native executables, without interspersed compilations."""
import csv
import json
from pathlib import Path
import platform
import random
import shutil
import subprocess
import sys
import tempfile
import time

from compare import digest

VARIANTS = ["gcc", "clang", "none", "all", "without-ssa", "without-reduce"]
ROUNDS = 51
SEED = 2518


def replay(bench, output):
    manifest = json.loads((bench / "manifest.json").read_text())
    target = platform.machine() + "-native"
    with (bench / "results.csv").open() as f:
        actual = {(r["case"], r["variant"]): r["elf_sha256"]
                  for r in csv.DictReader(f) if r["target"] == target}
    rng = random.Random(SEED)
    with tempfile.TemporaryDirectory() as temp, output.open("x", newline="") as log:
        writer = csv.writer(log, lineterminator="\n")
        writer.writerow(["target", "case", "variant", "round", "position", "native_ms", "signature"])
        for case, signature in manifest["reference"].items():
            work = Path(temp) / case
            work.mkdir()
            for variant in VARIANTS:
                app = work / variant
                shutil.copyfile(bench / target / case / variant / "app", app)
                if digest(app) != actual[case, variant]:
                    raise ValueError(f"{case} {variant} binary differs from measured ELF")
                app.chmod(0o700)
            for step in range(ROUNDS + 1):
                order = VARIANTS.copy()
                rng.shuffle(order)
                for position, variant in enumerate(order):
                    start = time.perf_counter_ns()
                    result = subprocess.run(["./" + variant], cwd=work, capture_output=True,
                                            text=True, check=True, timeout=30)
                    elapsed = (time.perf_counter_ns() - start) / 1e6
                    if result.stdout.strip() != signature:
                        raise ValueError(f"{case} {variant} output mismatch")
                    writer.writerow([target, case, variant, step, position, round(elapsed, 6), signature])
            print(case, "PASS", flush=True)


if __name__ == "__main__":
    replay(Path(sys.argv[1]), Path(sys.argv[2]))
