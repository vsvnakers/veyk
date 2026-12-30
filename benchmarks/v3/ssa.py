"""Compare the V2 and V3 SSA passes in opt-18 on identical, generated bitcode."""
import argparse
import csv
import hashlib
import os
from pathlib import Path
import random
import re
from statistics import median
import subprocess
import tempfile

COPIES = 48


def source(slots, depth):
    lines = ["entry:"]
    for j in range(slots):
        lines.extend((f"%p{j} = alloca i32", f"store i32 {j}, ptr %p{j}"))
    for i in range(depth):
        lines.extend((f"%c{i} = icmp ult i32 %x, {i + 1}",
                      f"br i1 %c{i}, label %a{i}, label %b{i}", f"a{i}:"))
        lines.extend(f"store i32 %x, ptr %p{j}" for j in range(slots))
        lines.extend((f"br label %b{i}", f"b{i}:"))
        # Kill half of the live-in values before the first use.
        lines.extend(f"store i32 {i}, ptr %p{j}" for j in range(1, slots, 2))
    total = "0"
    for j in range(slots):
        lines.extend((f"%v{j} = load i32, ptr %p{j}", f"%s{j} = add i32 {total}, %v{j}"))
        total = f"%s{j}"
    lines.extend((f"ret i32 {total}", "}", ""))
    return "".join(f"define i32 @f{n}(i32 %x) {{\n" + "\n".join(lines) for n in range(COPIES))


def run(cwd, *args, text=None):
    return subprocess.run(args, cwd=cwd, input=text, text=True, capture_output=True, check=True,
                          env={**os.environ, "VEYK_REPORT": "0", "VEYK_PIPELINE": "", "LC_ALL": "C"},
                          timeout=60)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def measure(work, writer, plugins):
    rng = random.Random(301)
    writer.writerow(["slots", "depth", "functions", "round", "compiler", "pass_wall_ms", "phis",
                     "source_sha256", "plugin_sha256", "object_sha256"])
    for depth in (1, 8):
        for slots in (1, 8, 32, 64, 65):
            ir = source(slots, depth)
            run(work, "llvm-as-18", "-o", "in.bc", text=ir)
            times = {v: [] for v in plugins}
            details = {}
            for step in range(8):
                order = list(plugins)
                rng.shuffle(order)
                for v in order:
                    cmd = ["opt-18", "-load-pass-plugin", plugins[v], "-passes=veyk-ssa", "in.bc"]
                    if not step:
                        result = run(work, *cmd, "-verify-each", "-S", "-o", "-")
                        if result.stdout.count("alloca i32") != (slots * COPIES if slots > 64 else 0):
                            raise ValueError("unexpected slot promotion")
                        run(work, "clang-18", "-w", "-O2", "-x", "ir", "-c", "-", "-o", "out.o",
                            text=result.stdout)
                        details[v] = [result.stdout.count("phi i32"), hashlib.sha256(ir.encode()).hexdigest(),
                                      sha(plugins[v]), sha(work / "out.o")]
                    timed = run(work, *cmd, "-time-passes", "-disable-output")
                    line, = [s for s in timed.stderr.splitlines() if s.endswith(("::VeykPass", "::FunctionTransform"))]
                    wall = round(1000 * float(re.findall(r"([0-9.]+)\s+\(", line)[-1]), 3)
                    writer.writerow([slots, depth, COPIES, step, v, wall, *details[v]])
                    if step:
                        times[v].append(wall)
            if details["v2"][-1] != details["v3"][-1]:
                raise ValueError("different optimized object")
            print(slots, depth, "V2 / V3 median pass ms", *(median(t) for t in times.values()),
                  "PHIs", *(details[v][0] for v in plugins), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("v2", "v3", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp, args.output.open("w", newline="") as f:
        measure(Path(tmp), csv.writer(f, lineterminator="\n"),
                {"v2": args.v2.resolve(), "v3": args.v3.resolve()})
