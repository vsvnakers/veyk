"""Independent byte reference and differential tests through the hardware flow."""
from hashlib import sha256
import json
from pathlib import Path
import random
import subprocess
import sys

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parents[1] / "examples/hls/dot8.cpp"
MASK = 2**64 - 1


def vectors():
    edges = [0, 1, MASK, 0x0123456789abcdef, 0xfedcba9876543210, 0xaaaaaaaaaaaaaaaa, 0x5555555555555555]
    edges += [255 << (8*i) for i in range(8)]
    yield from ((a, b) for a in edges for b in edges)
    rng = random.Random(4300)
    for _ in range(10000):
        yield rng.getrandbits(64), rng.getrandbits(64)


def run(*cmd, data=None):
    return subprocess.run(cmd, input=data, check=True, text=True, stdout=subprocess.PIPE, timeout=100).stdout


def verify(lines, expected, stage):
    values = [int(s, 16) for s in lines.splitlines()]
    if values != expected:
        raise ValueError(f"{stage} mismatch")
    print(stage, len(values), "matched")


def check(directory, model=None):
    cases = list(vectors())
    data = "".join(f"{a:016x} {b:016x}\n" for a, b in cases)
    expected = [sum(x*y for x, y in zip(a.to_bytes(8, "little"), b.to_bytes(8, "little"))) for a, b in cases]
    if model:
        (directory / "vectors.txt").write_text(data)
        run("clang++-18", "-std=c++20", "-O2", SOURCE, HERE / "dot-ref.cpp", "-o", "/tmp/reference")
        verify(run("/tmp/reference", data=data), expected, "C++")
        verify(run(model, "cpp", SOURCE, "dot8", "eval", data=data), expected, "Kernel IR")
        return
    if (directory / "vectors.txt").read_text() != data:
        raise ValueError("input set changed")
    for stage in ["raw", "opt"]:
        verify((directory / (stage + ".txt")).read_text(), expected, "XLS " + stage)
    run("iverilog", "-g2005-sv", "-s", "tb", "-o", "/tmp/tb", HERE / "dot-tb.v", "kernel.v")
    output = run("vvp", "/tmp/tb")
    verify(output, expected, "Verilog")
    outputs = sha256(output.encode()).hexdigest()
    result = dict(inputs=sha256(data.encode()).hexdigest(), outputs=outputs, count=len(cases),
                  stages=["C++", "Kernel IR", "XLS IR", "optimized XLS IR", "Verilog"],
                  status="TESTED", seed=4300)
    (directory / "simulation.json").write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    check(Path.cwd(), *sys.argv[1:])
