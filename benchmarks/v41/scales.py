"""Check stencil and repeated gather beyond the original window length."""
import argparse
import csv
from hashlib import sha256
from pathlib import Path
import random
from statistics import median
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LENGTHS = [256, 512, 2048, 4096, 16384]
VARIANTS = ["gcc", "clang", "v4", "all"]
BATCH = 32
ROUNDS = 11


def source(n, gather):
    if gather:
        template = (ROOT / "reduction.c").read_text()
        return (template.replace("i < 1024; i += 4", f"i < {n}; i += 4")
                .replace("32768", "8192").replace("seed = 17", f"seed = {n+13}"))
    template = (ROOT / "kernels.c").read_text()
    return (template.replace("round < 1024", f"round < {2**20 // n}")
            .replace("1023", str(n - 1)).replace("1024", str(n)))


def expected(n, gather):
    if gather:
        state = n + 13
        data = [(state + i) * 2654435761 % 1024 for i in range(2048)]
        values = [x*x ^ (state * 4567) for x in data]
        for _ in range(8192):
            k = state % 1024
            state = (state * 33 + sum(values[k:k+n])) % 2**32
        return f"{state:08x}"
    a = [(17 + 37 * i) % 251 for i in range(n)]
    b = [(17 + 61 * i) % 241 for i in range(n)]
    t = [x + 2 * y + z for x, y, z in zip(b[-1:] + b[:-1], b, b[1:] + b[:1])]
    state = 17
    for _ in range(2**20 // n):
        k = state % n
        state = (state * 33 + sum(x * y for x, y in zip(a, t[k:] + t[:k]))) % 2**32
    return f"{state:08x}"


def measure(driver, path, work, gather):
    def run(*cmd):
        return subprocess.run(cmd, check=True, cwd=work, capture_output=True, text=True, timeout=60)

    rng = random.Random(411)
    run("clang-18", "-O2", f"-DBATCH={BATCH}", "-c", ROOT / "batch.c", "-o", "harness.o")
    with path.open("w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow("n,variant,round,position,main_bytes,source_sha256,signature,calls,wall_ns,cpu_ns".split(","))
        for n in LENGTHS:
            src = source(n, gather)
            (work / "kernel.c").write_text(src)
            sizes = {}
            for v in VARIANTS:
                cc = {"gcc": ["gcc-13"], "clang": ["clang-18"]}.get(v, [driver, "--passes=" + v])
                run(*cc, "-O2", "-std=c17", "-DGATHER" if gather else "-DCASE=3", "-c", "kernel.c", "-o", "kernel.o")
                sizes[v] = int(next(s.split()[1] for s in run("nm", "-S", "kernel.o").stdout.splitlines()
                                    if s.endswith(" main")), 16)
                run("clang-18", "kernel.o", "harness.o", "-Wl,--wrap=main", "-o", v)
            for i in range(ROUNDS + 1):
                order = VARIANTS.copy()
                rng.shuffle(order)
                for pos, v in enumerate(order):
                    p = run("./" + v)
                    sig = p.stdout.splitlines()[0]
                    if p.stdout.splitlines() != [sig] * BATCH:
                        raise ValueError("inconsistent outputs")
                    wall, cpu = map(int, p.stderr.split())
                    w.writerow([n, v, i, pos, sizes[v], sha256(src.encode()).hexdigest(), sig, BATCH, wall, cpu])


def verify(path, gather):
    with path.open() as f:
        rows = list(csv.DictReader(f))
    data = {(int(r["n"]), r["variant"], int(r["round"])): r for r in rows}
    if len(data) != len(rows) or len(data) != len(LENGTHS)*len(VARIANTS)*(ROUNDS+1):
        raise ValueError("scale matrix")
    for n in LENGTHS:
        signature = expected(n, gather)
        digest = sha256(source(n, gather).encode()).hexdigest()
        sizes = {v: int(data[n, v, 0]["main_bytes"]) for v in VARIANTS}
        baseline = "gcc" if gather else "v4"
        ratios = []
        for i in range(ROUNDS + 1):
            group = {v: data[n, v, i] for v in VARIANTS}
            if {int(r["position"]) for r in group.values()} != set(range(len(VARIANTS))):
                raise ValueError("positions")
            for v, r in group.items():
                if (r["signature"] != signature or r["source_sha256"] != digest or int(r["calls"]) != BATCH
                        or min(int(r["wall_ns"]), int(r["cpu_ns"]), sizes[v]) <= 0 or int(r["main_bytes"]) != sizes[v]):
                    raise ValueError(r)
            if i:
                ratios.append(int(group[baseline]["wall_ns"]) / int(group["all"]["wall_ns"]))
        print(n, "gather" if gather else "stencil", "main bytes", sizes[baseline], "->", sizes["all"],
              "speedup vs", baseline, round(median(ratios), 4), "wins", sum(x > 1 for x in ratios))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("--veyk", type=Path, help="measure before verifying")
    parser.add_argument("--gather", action="store_true")
    args = parser.parse_args()
    output = args.base / "v41/scales.csv"
    if args.gather:
        LENGTHS = [64, 256, 512]
        VARIANTS = ["gcc", "clang", "v4.1", "all"]
        output = args.base / "v41/gather-scales.csv"
    if args.veyk:
        with tempfile.TemporaryDirectory() as tmp:
            measure(args.veyk.resolve(), output, Path(tmp), args.gather)
    verify(output, args.gather)
