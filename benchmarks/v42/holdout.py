"""Relink the measured libraries with consumers unseen at profile collection."""
import argparse
import csv
from pathlib import Path
import random
from statistics import median
import sys
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "v41"))
from paired import ROOT, PGO, digest, projects, run  # noqa: E402

CLIENTS = {"sqlite": "group.c", "fmt": "align.cpp"}
VARIANTS = ["gcc", "clang", "all", "v41-pgo", "all-pgo", "clang-ir", "layout-ir"]
BATCH = 4
ROUNDS = 21


def reference(name):
    h = 43
    if name == "fmt":
        for i in range(-30000, 30000):
            label = "debit" if i < 0 else "credit"
            for c in f"{label:>7} {i * 137:+010d} {i + 30000:06o}\n".encode():
                h = (h * 33 + c) % 2**32
    else:
        for i in range(8):
            groups = {}
            for k in range(1, 8193):
                v = k * 971 % 16381
                if v >= 947 * i:
                    groups.setdefault(v % 37, []).append(k)
            for key, values in sorted(groups.items()):
                for x in [key, len(values), sum(values)]:
                    h = (h * 33 + x) % 2**32
    return f"{h:08x}"


def measure(base, output, work):
    rng = random.Random(4202)
    harness = work / "batch.o"
    run("clang-18", "-O2", f"-DBATCH={BATCH}", "-c", ROOT / "batch.c", "-o", harness)
    with output.open("w", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow("project,variant,round,position,source_sha256,library_sha256,elf_sha256,"
                        "calls,signature,wall_ns,cpu_ns".split(","))
        for name, filename in CLIENTS.items():
            directory, _, _, pin = projects.SOURCES[name]
            pkg = Path("/opt/veyk") / (name + ".zip")
            if digest(pkg) != pin:
                raise ValueError(name)
            with zipfile.ZipFile(pkg) as archive:
                for entry in archive.namelist():
                    if entry.startswith(directory + "/include/") or entry == directory + "/sqlite3.h":
                        archive.extract(entry, work)
            cc = "clang++-18" if name == "fmt" else "clang-18"
            flags = ["-std=c++20", "-I", work / directory / "include"] if name == "fmt" else [
                "-std=c17", "-I", work / directory, "-DSQLITE_THREADSAFE=0", "-DSQLITE_OMIT_LOAD_EXTENSION"]
            client = work / "client.o"
            run(cc, "-O2", *flags, "-c", HERE / filename, "-o", client)
            hashes = {}
            for v in VARIANTS:
                obj = base / ("v41" if v in PGO else "projects") / name / v / "lib.o"
                app = work / v
                run(cc, obj, client, "-lm", harness, "-Wl,--wrap=main", "-o", app)
                hashes[v] = [digest(HERE / filename), digest(obj), digest(app)]
            for i in range(ROUNDS + 1):
                order = VARIANTS.copy()
                rng.shuffle(order)
                for pos, v in enumerate(order):
                    p = run(work / v)
                    sig = p.stdout.splitlines()[0]
                    if p.stdout.splitlines() != [sig] * BATCH:
                        raise ValueError(name)
                    wall, cpu = map(int, p.stderr.split())
                    writer.writerow([name, v, i, pos, *hashes[v], BATCH, sig, wall, cpu])


def verify(base, path):
    with (base / "v41/sizes.csv").open() as f:
        hashes = {(r["case"], r["variant"]): r["object_sha256"] for r in csv.DictReader(f)}
    with path.open() as f:
        raw = list(csv.DictReader(f))
    data = {(r["project"], r["variant"], int(r["round"])): r for r in raw}
    if len(data) != len(raw) or len(raw) != len(CLIENTS) * len(VARIANTS) * (ROUNDS + 1):
        raise ValueError("holdout matrix")
    for name, filename in CLIENTS.items():
        sig = reference(name)
        source = digest(HERE / filename)
        for i in range(ROUNDS + 1):
            group = [data[name, v, i] for v in VARIANTS]
            if {int(r["position"]) for r in group} != set(range(len(group))):
                raise ValueError("positions")
            for v, r in zip(VARIANTS, group):
                if (r["signature"] != sig or r["source_sha256"] != source or
                        r["library_sha256"] != hashes[name, v] or len(r["elf_sha256"]) != 64 or
                        r["elf_sha256"] != data[name, v, 0]["elf_sha256"] or int(r["calls"]) != BATCH or
                        min(int(r["wall_ns"]), int(r["cpu_ns"])) <= 0):
                    raise ValueError(r)
        for new in ("layout-ir", "all-pgo"):
            for old in ("all", "v41-pgo", "clang-ir", "gcc"):
                ratios = [int(data[name, old, i]["wall_ns"]) / int(data[name, new, i]["wall_ns"])
                          for i in range(1, ROUNDS + 1)]
                print(filename, new, "vs", old, round(median(ratios), 4), "wins", sum(x > 1 for x in ratios))
    print("Verified", len(raw), "holdout batches including warmups")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("--measure", action="store_true")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    output = args.output or args.base / "v41/holdout.csv"
    if args.measure:
        with tempfile.TemporaryDirectory() as tmp:
            measure(args.base, output, Path(tmp))
    verify(args.base, output)
