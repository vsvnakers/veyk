"""Link uninstrumented kernel/library objects to a shared batch harness."""
import csv
import json
from pathlib import Path
import platform
import random
import subprocess
import sys

from library import OLD_PGO, PGO, projects, digest

ROOT = Path(__file__).resolve().parents[1]
OLD_VARIANTS = {
    "stencil": ["gcc", "clang", "v4", "all", "stencil"],
    "gather": ["gcc", "clang", "v4", "all", "gather", "compact", "v4compact"],
    **{name: ["gcc", "clang", "all", *OLD_PGO] for name in projects.SOURCES},
}
VARIANTS = {
    **OLD_VARIANTS,
    "gather": [*OLD_VARIANTS["gather"], "v41", "prefix", "without-prefix"],
    **{name: ["gcc", "clang", "all", *PGO] for name in projects.SOURCES},
}
BATCH = {"stencil": 128, "gather": 16, "sqlite": 6, "fmt": 12}
ROUNDS = 21


def run(*cmd):
    return subprocess.run(cmd, timeout=60, capture_output=True, text=True, check=True)


def sample(w, paths, name, expected, rng):
    variants = VARIANTS[name]
    for r in range(ROUNDS + 1):
        order = list(variants)
        rng.shuffle(order)
        for pos, v in enumerate(order):
            p = run(paths[v])
            if p.stdout.splitlines() != [expected] * BATCH[name]:
                raise ValueError((name, v, r, p.stdout[:120]))
            wall, cpu = map(int, p.stderr.split())
            w.writerow([name, r, pos, v, BATCH[name], expected, wall, cpu])


def measure(driver, base):
    rng = random.Random(410)
    refs = json.loads((base / "manifest.json").read_text())["reference"]
    out = base / "v41"
    native = base / (platform.machine() + "-native")
    with (out / "paired.csv").open("w", newline="") as log, (out / "sizes.csv").open("w", newline="") as sizes, \
         (out / "gather-size.csv").open("w", newline="") as extra:
        gw = csv.writer(extra, lineterminator="\n")
        gw.writerow(["variant", "main_bytes", "window_bytes", "text_bytes"])
        w = csv.writer(log, lineterminator="\n")
        sw = csv.writer(sizes, lineterminator="\n")
        w.writerow("case,round,position,variant,calls,signature,wall_ns,cpu_ns".split(","))
        sw.writerow("case,variant,symbol,bytes,object_sha256,elf_sha256".split(","))
        for name, variants in VARIANTS.items():
            work = out / name
            work.mkdir(exist_ok=True)
            project = name in projects.SOURCES
            expected = projects.reference(name) if project else refs[name]
            harness = work / "batch.o"
            run("clang-18", "-std=c17", "-O2", "-DBATCH=" + str(BATCH[name]), "-c", ROOT / "batch.c", "-o", harness)
            paths = {}
            for v in variants:
                app = work / (v + ".elf")
                paths[v] = app
                if project:
                    library = base / "projects" / name
                    obj = (work if v in PGO else library) / v / "lib.o"
                    client = library / "clang/user.o"
                    run("clang++-18" if name == "fmt" else "clang-18", obj, client, "-lm",
                        harness, "-Wl,--wrap=main", "-o", app)
                    symbol = ".text"
                    size = int(next(s.split()[1] for s in run("size", "-A", app).stdout.splitlines()
                                    if s.startswith(".text ")))
                else:
                    obj = native / name / v / "kernel.o"
                    if v in ("v4", "v41", "v4compact", "compact"):
                        obj = work / (v + ".o")
                        args = ["--passes=v4" if v.startswith("v4") else "--passes=all"]
                        if v == "v41":
                            args = ["--passes=v4.1"]
                        if v.endswith("compact"):
                            args.append("--reduction=compact")
                        src = ["-DGATHER", ROOT / "reduction.c"] if name == "gather" else ["-DCASE=3", ROOT / "kernels.c"]
                        run(driver, "-O2", "-std=c17", *args, "-c", *src, "-o", obj)
                    run("clang-18", obj, harness, "-Wl,--wrap=main", "-o", app)
                    symbol = "window" if name == "gather" else "main"
                    size = int(next(s.split()[1] for s in run("nm", "-S", obj).stdout.splitlines()
                                    if s.endswith(" " + symbol)), 16)
                    (work / (v + ".asm")).write_text(run("objdump", "-d", "--disassemble=" + symbol, app).stdout)
                    if name == "gather":
                        main = int(next(s.split()[1] for s in run("nm", "-S", obj).stdout.splitlines()
                                        if s.endswith(" main")), 16)
                        text = int(next(s.split()[1] for s in run("size", "-A", app).stdout.splitlines()
                                        if s.startswith(".text ")))
                        gw.writerow([v, main, size, text])
                        (work / (v + "-main.asm")).write_text(run("objdump", "-d", "--disassemble=main", app).stdout)
                sw.writerow([name, v, symbol, size, digest(obj), digest(app)])
            sample(w, paths, name, expected, rng)
            print(name, "V4.2 batches passed", flush=True)


if __name__ == "__main__":
    measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
