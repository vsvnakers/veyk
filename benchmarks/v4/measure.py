"""Paired measurements of unchanged sources and separately compiled control builds."""
import csv
import json
from pathlib import Path
import platform
import random
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from compare import digest  # noqa: E402

CASES = ["dot", "weighted_diff", "stencil", "gather"]
BATCH = 32
ROUNDS = 21


def run(*args):
    return subprocess.run(args, check=True, capture_output=True, text=True, timeout=60).stdout


def measure(driver, bench):
    manifest = json.loads((bench / "manifest.json").read_text())
    tools = {k: x["path"] for k, x in manifest["tools"].items()}
    clang = tools["clang"]
    target = platform.machine() + "-native"
    out = bench / "v4"
    out.mkdir()
    with (bench / "results.csv").open() as f:
        matrix = {(r["case"], r["variant"]): r for r in csv.DictReader(f) if r["target"] == target}
    rng = random.Random(404)
    harness = out / "batch.o"
    run(clang, "-O2", "-std=c17", f"-DBATCH={BATCH}", "-c", ROOT / "batch.c", "-o", harness)
    with (out / "paired.csv").open("w", newline="") as data, \
         (out / "sizes.csv").open("w", newline="") as sizes, \
         (out / "functions.asm").open("w") as asm:
        rows = csv.writer(data, lineterminator="\n")
        sizes = csv.writer(sizes, lineterminator="\n")
        rows.writerow("case,round,position,variant,calls,signature,wall_ns,cpu_ns".split(","))
        sizes.writerow("case,variant,function,bytes,object_sha256".split(","))
        for i, case in enumerate(CASES, 1):
            gather = case == "gather"
            symbol = "window" if gather else "main"
            extra = "compact" if gather else ("stencil" if i == 3 else "ring")
            order = ["gcc", "clang", "none", "v3", "all", extra, "gcc3", "clang3"]
            work = out / case
            work.mkdir()
            for v in order:
                obj = work / (v + ".o")
                if (case, v) in matrix:
                    obj = bench / target / case / v / "kernel.o"
                    if digest(obj) != matrix[case, v]["object_sha256"]:
                        raise ValueError("unexpected kernel object")
                else:
                    args = {"gcc3": [tools["gcc"], "-O3"], "clang3": [clang, "-O3"],
                            "v3": [driver, "-O2", "--passes=v3"],
                            "compact": [driver, "-O2", "--passes=all", "--reduction=compact"]}[v]
                    flags = ["-DGATHER", "-c", ROOT / "reduction.c"] if gather else [
                        f"-DCASE={i}", "-c", ROOT / "kernels.c"]
                    run(*args, "-std=c17", *flags, "-o", obj)
                run(clang, obj, harness, "-Wl,--wrap=main", "-o", work / v)
                line = next(s for s in run("nm", "-S", obj).splitlines() if s.endswith(" " + symbol))
                sizes.writerow([case, v, symbol, int(line.split()[1], 16), digest(obj)])
                asm.write(f"// {case} {v}\n")
                asm.write(run("objdump", "-d", "--disassemble=" + symbol, work / v))
            for step in range(ROUNDS + 1):
                rng.shuffle(order)
                for pos, v in enumerate(order):
                    p = subprocess.run([work / v], check=True, capture_output=True, text=True, timeout=30)
                    sig = manifest["reference"][case]
                    if p.stdout.splitlines() != [sig] * BATCH:
                        raise ValueError((case, v, step, "incorrect output"))
                    wall, cpu = map(int, p.stderr.split())
                    rows.writerow([case, step, pos, v, BATCH, sig, wall, cpu])
            print(case, "paired PASS", flush=True)
    paths = [Path(__file__), ROOT / "batch.c"]
    (out / "inputs.json").write_text(json.dumps({p.name: digest(p) for p in paths}, indent=2) + "\n")


if __name__ == "__main__":
    measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
