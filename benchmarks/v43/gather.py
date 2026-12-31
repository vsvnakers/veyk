"""AArch64 paired walk experiment. Reuse V4.2 arrays and timing boundaries."""
import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
import platform
import random
from statistics import geometric_mean, median
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "v42"))
import windows  # noqa: E402
from windows import BITS, probes  # noqa: E402

NAMES = ["gcc", "clang", "walk", "wide"]
ROUNDS = 24


def harness():
    return (windows.harness().replace("window_v42", "window_walk, window_wide")
            .replace("p < 3", "p < 4").replace("% 3;", "% 4;"))


def measure(driver, out, work):
    def run(*cmd):
        return subprocess.run(cmd, cwd=work, timeout=90, capture_output=True, text=True, check=True)

    if platform.machine() != "aarch64":
        raise ValueError("requires native AArch64")
    out.mkdir()
    info = {}
    for name in NAMES:
        obj = name + ".o"
        cmd = {"gcc": ["gcc-13"], "clang": ["clang-18"]}.get(
            name, [driver, "--passes=all", "--opt-report", "--gather=" + name])
        compilation = run(*cmd, "-O2", "-std=c17", "-c", probes.HERE / "window.c", "-o", obj)
        opts = [json.loads(s[9:]) for s in compilation.stderr.splitlines() if s.startswith("veyk-opt ")]
        if name in ("walk", "wide") and not any(
                r["pass"] == "gather" and r["changed"] and r["factor"] == (8 if name == "wide" else 4)
                for r in opts):
            raise ValueError("requested walk did not fire")
        (out / (name + ".asm")).write_text(run("objdump", "-d", obj).stdout)
        size = int(next(s.split()[1] for s in run("nm", "-S", obj).stdout.splitlines()
                        if s.endswith(" window")), 16)
        info[name] = dict(size=size, sha256=probes.digest(work / obj))
        run("objcopy", "--redefine-sym", "window=window_" + name, obj)
    (work / "harness.c").write_text(harness())
    run("clang-18", "-O2", f"-DROUNDS={ROUNDS}", "harness.c", *[v + ".o" for v in NAMES], "-o", "app")
    info["harness"] = probes.digest(work / "harness.c")
    info["source"] = probes.digest(probes.HERE / "window.c")
    info["elf"] = probes.digest(work / "app")
    (out / "objects.json").write_text(json.dumps(info, indent=2) + "\n")
    for tag in ("primary", "replay"):
        if probes.digest(work / "app") != info["elf"]:
            raise ValueError("ELF changed")
        with (out / (tag + ".csv")).open("w", newline="") as f:
            w = csv.writer(f, lineterminator="\n")
            w.writerow("bits,distribution,variant,round,position,signature,kernel_ns".split(","))
            cases = [(b, m, d) for b in BITS for m, d in enumerate(probes.DISTRIBUTIONS)]
            if tag == "replay":
                random.Random(4300).shuffle(cases)
            for bits, mode, dist in cases:
                for line in run("./app", str(bits), str(mode)).stdout.splitlines():
                    i, pos, v, sig, ns = line.split()
                    w.writerow([bits, dist, NAMES[int(v)], i, pos, sig, ns])


def verify(out):
    info = json.loads((out / "objects.json").read_text())
    if (info["source"] != probes.digest(probes.HERE / "window.c") or
            info["harness"] != sha256(harness().encode()).hexdigest()):
        raise ValueError("input hashes changed")
    print("Bytes", {v: info[v]["size"] for v in NAMES})
    refs = {(bits, dist): probes.reference(bits, mode)
            for bits in BITS for mode, dist in enumerate(probes.DISTRIBUTIONS)}
    for tag in ("primary", "replay"):
        with (out / (tag + ".csv")).open() as f:
            rows = list(csv.DictReader(f))
        data = {(int(r["bits"]), r["distribution"], r["variant"], int(r["round"])): r for r in rows}
        if len(rows) != len(data) or len(data) != len(refs) * len(NAMES) * (ROUNDS+1):
            raise ValueError("coverage")
        speedups = {v: [] for v in NAMES[:-1]}
        for (bits, dist), expected in refs.items():
            for i in range(ROUNDS+1):
                for j, v in enumerate(NAMES):
                    r = data[bits, dist, v, i]
                    if (r["signature"] != expected or int(r["position"]) != (j-i) % 4 or
                            int(r["kernel_ns"]) <= 0):
                        raise ValueError(r)
            for v in speedups:
                ratios = [int(data[bits, dist, v, i]["kernel_ns"]) / int(data[bits, dist, "wide", i]["kernel_ns"])
                          for i in range(1, ROUNDS+1)]
                speedups[v].append(median(ratios))
            print(tag, 1 << (bits-8), dist, *(round(speedups[v][-1], 4) for v in speedups))
        for v, ratios in speedups.items():
            print(tag, len(rows), "wide vs", v, round(geometric_mean(ratios), 4), "wins", sum(x > 1 for x in ratios))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--veyk", type=Path)
    args = parser.parse_args()
    if args.veyk:
        with tempfile.TemporaryDirectory() as tmp:
            measure(args.veyk.resolve(), args.directory, Path(tmp))
    verify(args.directory)
