"""Time the three separately compiled kernels in one process on the same arrays."""
import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
from statistics import geometric_mean, median
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "v3"))
import probes  # noqa: E402

VARIANTS = ("gcc", "clang", "v42")
BITS = (10, 14, 18, 22)
ROUNDS = 21


def harness():
    # Keep the original allocation and data generation identical to the
    # per-process study. Every measured block still visits 2**22 elements.
    original = (probes.HERE / "worksets.c").read_text()
    before, marker, _ = original.partition("  unsigned acc = 7;")
    if not marker:
        raise ValueError("workset template changed")
    return before + r"""
  typedef unsigned kernel(const unsigned *, const unsigned *, unsigned);
  extern kernel window_gcc, window_clang, window_v42;
  kernel *functions[] = {window_gcc, window_clang, window_v42};
  for (int r = 0; r <= ROUNDS; ++r) {
    for (int p = 0; p < 3; ++p) {
      int v = (r + p) % 3;
      unsigned acc = 7;
      uint64_t start = clock_ns();
      for (unsigned i = 0; i < (1u << 22); i += 1024)
        acc = functions[v](idx + (i & mask), table, acc);
      uint64_t elapsed = clock_ns() - start;
      printf("%d %d %d %08x %llu\n", r, p, v, acc, (unsigned long long)elapsed);
    }
  }
  free(idx);
  free(table);
  return 0;
}
"""


def measure(base, output, work):
    def run(*cmd):
        return subprocess.run(cmd, cwd=work, timeout=90, capture_output=True, text=True, check=True).stdout

    objects = []
    hashes = {}
    decisions = {r["policy"]: r for r in map(json.loads, (base / "probes/decision.jsonl").read_text().splitlines())}
    for v in VARIANTS:
        directory = base / "probes" / v
        if probes.digest(directory / "app") != decisions[v]["elf_sha256"]:
            raise ValueError(v + " executable changed")
        obj = directory / "kernel.o"
        renamed = v + ".o"
        run("objcopy", "--redefine-sym", "window=window_" + v, obj, renamed)
        # The same machine code must reach the linker after symbol renaming.
        for item, dest in [(obj, "before"), (renamed, "after")]:
            run("objcopy", "-O", "binary", "-j", ".text", item, dest)
        hashes[v] = probes.digest(work / "before")
        if not (work / "before").stat().st_size or hashes[v] != probes.digest(work / "after"):
            raise ValueError(v + " code changed")
        objects.append(renamed)
    (work / "harness.c").write_text(harness())
    run("clang-18", "-std=c17", "-O2", f"-DROUNDS={ROUNDS}", "harness.c", *objects, "-o", "app")
    source = probes.digest(work / "harness.c")
    elf = probes.digest(work / "app")
    with output.open("w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow("bits,distribution,variant,round,position,signature,kernel_ns,harness_sha256,text_sha256,elf_sha256".split(","))
        for bits in BITS:
            for mode, dist in enumerate(probes.DISTRIBUTIONS):
                for line in run("./app", str(bits), str(mode)).splitlines():
                    r, p, v, sig, ns = line.split()
                    name = VARIANTS[int(v)]
                    w.writerow([bits, dist, name, r, p, sig, ns, source, hashes[name], elf])


def verify(path):
    with path.open() as f:
        rows = list(csv.DictReader(f))
    data = {(int(r["bits"]), r["distribution"], r["variant"], int(r["round"])): r for r in rows}
    source = sha256(harness().encode()).hexdigest()
    if len(data) != len(rows) or len(rows) != len(BITS)*len(probes.DISTRIBUTIONS)*len(VARIANTS)*(ROUNDS+1):
        raise ValueError("window matrix")
    if len({r["elf_sha256"] for r in rows}) != 1:
        raise ValueError("different programs")
    ratios = []
    for bits in BITS:
        for mode, dist in enumerate(probes.DISTRIBUTIONS):
            sig = probes.reference(bits, mode)
            times = {v: [] for v in VARIANTS}
            for i in range(ROUNDS + 1):
                for j, v in enumerate(VARIANTS):
                    r = data[bits, dist, v, i]
                    if (r["signature"] != sig or r["harness_sha256"] != source or int(r["kernel_ns"]) <= 0 or
                            int(r["position"]) != (j-i) % 3 or len(r["text_sha256"]) != 64 or
                            r["text_sha256"] != data[BITS[0], probes.DISTRIBUTIONS[0], v, 0]["text_sha256"]):
                        raise ValueError(r)
                    if i:
                        times[v].append(int(r["kernel_ns"]))
            ratio = [a / b for a, b in zip(times["gcc"], times["v42"])]
            ratios.append(median(ratio))
            print(1 << (bits-8), "KiB", dist, "vs gcc", round(ratios[-1], 4), "wins", sum(x > 1 for x in ratio))
    print(len(rows), "samples, geometric mean vs gcc", round(geometric_mean(ratios), 4),
          "worksets ahead", sum(x > 1 for x in ratios))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("--measure", action="store_true")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    output = args.output or args.base / "probes/windows.csv"
    if args.measure:
        with tempfile.TemporaryDirectory() as tmp:
            measure(args.base.resolve(), output, Path(tmp))
    verify(output)
