"""Count scalar and vector elements in a separate copy of optimized LLVM IR."""
import csv
import json
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent


def measure(driver, bench, tmp):
    expected = json.loads((bench / "manifest.json").read_text())["reference"]

    def run(*args):
        return subprocess.run(args, cwd=tmp, text=True, capture_output=True, timeout=60, check=True)

    config = shlex.split(run("llvm-config-18", "--cxxflags", "--ldflags", "--libs").stdout)
    run("clang++-18", HERE / "coverage.cpp", *config, "-std=c++20", "-o", "instrument")
    with (bench / "v4/coverage.csv").open("w", newline="") as log:
        writer = csv.writer(log, lineterminator="\n")
        writer.writerow(["case", "variant", "scalar_elements", "vector_elements", "signature"])
        for i, name in enumerate(["dot", "weighted_diff", "stencil"], 1):
            for variant in ["clang", "v3", "all"]:
                cc = ["clang-18"] if variant == "clang" else [driver, "--passes=" + variant]
                run(*cc, "-O2", "-std=c17", f"-DCASE={i}", HERE.parent / "kernels.c",
                    "-S", "-emit-llvm", "-o", "input.ll")
                (tmp / "probe.ll").write_text(run("./instrument", "input.ll").stdout)
                run("clang-18", "-O0", "probe.ll", HERE / "counter.c", "-o", "app")
                p = run("./app")
                scalar, vector = map(int, p.stderr.split())
                if scalar + vector != 1024**2 or p.stdout.strip() != expected[name]:
                    raise ValueError((name, variant, scalar, vector, p.stdout))
                writer.writerow([name, variant, scalar, vector, expected[name]])


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temp:
        measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), Path(temp))
