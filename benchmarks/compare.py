"""V1 baseline. Collect repeated measurements and verify every executable."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import statistics
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
BOARD = ROOT / "examples/rv64"
SOURCE = ROOT / "benchmarks/kernels.c"
TARGET = "--target=riscv64-unknown-elf"
CASES = {"dot": 1, "weighted_diff": 2, "stencil": 3}


def reference(case):
    # An independent scalar model. Cyclic rotations avoid modulo in the inner loop.
    a = [(17 + 37 * i) % 251 for i in range(1024)]
    b = [(17 + 61 * i) % 241 for i in range(1024)]
    if case == "stencil":
        b = [x + 2 * y + z for x, y, z in zip(b[-1:] + b[:-1], b, b[1:] + b[:1])]
    state = 17
    for _ in range(1024):
        offset = state % 1024
        pairs = zip(a, b[offset:] + b[:offset])
        if case == "weighted_diff":
            total = sum(max(x - y, 3 * (y - x)) for x, y in pairs)
        else:
            total = sum(x * y for x, y in pairs)
        state = (state * 33 + total) % (1 << 32)
    return f"{state:08x}"


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def tool(name):
    path = shutil.which(name)
    if not path:
        raise SystemExit(f"missing {name}, see docker/README.md")
    return str(Path(path).absolute())


def run(cmd, cwd, log):
    argv = [str(x) for x in cmd]
    start = time.perf_counter_ns()
    proc = subprocess.run(argv, cwd=cwd, capture_output=True, text=True, timeout=60)
    elapsed = (time.perf_counter_ns() - start) / 1e6
    entry = dict(argv=argv, cwd=str(cwd), ms=elapsed, exit=proc.returncode,
                 stdout=proc.stdout, stderr=proc.stderr)
    log.write(json.dumps(entry) + "\n")
    log.flush()
    if proc.returncode:
        raise RuntimeError(f"{argv} exited {proc.returncode}: {proc.stderr}")
    return entry


def measure(args, out, log):
    tools = {
        "gcc": tool(args.gcc), "clang": tool(args.clang), "veyk": tool(args.veyk),
        "size": tool("size"),
    }
    if args.rv64:
        tools.update(cross_gcc=tool("riscv64-unknown-elf-gcc"), lld=tool(args.lld),
                     cross_size=tool("riscv64-unknown-elf-size"), qemu=tool("qemu-system-riscv64"))
    os.environ.update(LC_ALL="C", VEYK_CC=tools["clang"], VEYK_RV64_CC=tools["clang"])
    files = [SOURCE, Path(__file__).resolve()]
    if args.rv64:
        files += [BOARD / n for n in ("virt.ld", "start.S", "uart.h")]
    manifest = {
        "compile_policy": "C17 -O2, compile to object, common link per target",
        "rv64_startup_sha256": None,
        "platform": platform.platform(), "repetitions": args.repeat, "warmups": 1,
        "inputs": {str(p.relative_to(ROOT)): digest(p) for p in files},
        "tools": {key: dict(path=path, sha256=digest(path),
                            version=run([path, "--version"], out, log)["stdout"].splitlines()[0])
                  for key, path in tools.items()},
        "reference": {case: reference(case) for case in CASES},
    }
    rvflags = ["-march=rv64imc", "-mabi=lp64", "-mcmodel=medany", "-ffreestanding"]
    if args.rv64:
        run([tools["clang"], TARGET, *rvflags, "-c", BOARD / "start.S",
             "-o", "start.o"], out, log)
        manifest["rv64_startup_sha256"] = digest(out / "start.o")
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    rows = []
    for rv in ([False, True] if args.rv64 else [False]):
        target = "rv64imc-lp64" if rv else platform.machine() + "-native"
        for case, index in CASES.items():
            for family in ("gcc", "clang", "veyk"):
                work = out / target / case / family
                work.mkdir(parents=True)
                cc = tools["cross_gcc" if rv and family == "gcc" else family]
                flags = ["-std=c17", "-O2", f"-DCASE={index}"]
                if rv:
                    flags += ["-DBARE", "-I", BOARD]
                    if family == "gcc":
                        flags += rvflags
                    elif family == "clang":
                        flags += [TARGET, "--no-default-config", *rvflags, "-nostdlibinc"]
                    else:
                        flags += [TARGET]
                compile_cmd = [cc, *flags, "-c", SOURCE, "-o", "kernel.o"]
                # Link identically for all frontends on each target.
                link = ([tools["lld"], "-T", BOARD / "virt.ld", out / "start.o",
                         "kernel.o", "-o", "app"] if rv else
                        [tools["clang"], "kernel.o", "-o", "app"])
                execute = ([tools["qemu"], "-machine", "virt", "-smp", "1", "-m", "128M",
                            "-bios", "none", "-display", "none", "-monitor", "none",
                            "-serial", "stdio", "-kernel", "app"] if rv else ["./app"])
                samples = []
                for _ in range(args.repeat + 1):
                    compile_ms = run(compile_cmd, work, log)["ms"]
                    link_ms = run(link, work, log)["ms"]
                    result = run(execute, work, log)
                    expected = manifest["reference"][case]
                    if result["stdout"].strip() != expected:
                        raise RuntimeError(f"{work}: expected {expected}, got {result['stdout']!r}")
                    samples.append((compile_ms, link_ms, result["ms"]))
                medians = [round(statistics.median(col), 4) for col in zip(*samples[1:])]
                size = tools["cross_size" if rv else "size"]
                sections = run([size, "-A", "app"], work, log)["stdout"].splitlines()
                sizes = {cols[0]: int(cols[1]) for line in sections
                         if len(cols := line.split()) >= 2 and cols[0].startswith(".")}
                row = dict(target=target, case=case, compiler=family, signature=expected,
                           text_bytes=sizes[".text"], rodata_bytes=sizes.get(".rodata", 0),
                           compile_ms=medians[0], link_ms=medians[1],
                           native_ms="" if rv else medians[2], qemu_ms=medians[2] if rv else "",
                           object_sha256=digest(work / "kernel.o"), elf_sha256=digest(work / "app"))
                rows.append(row)
                print(target, case, family, expected, "PASS", flush=True)
    with (out / "results.csv").open("w", newline="") as fp:
        writer = csv.DictWriter(fp, fieldnames=rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--veyk", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--repeat", type=int, default=5)
    parser.add_argument("--gcc", default="gcc-13")
    parser.add_argument("--clang", default="clang-18")
    parser.add_argument("--lld", default="ld.lld-18")
    parser.add_argument("--rv64", action="store_true")
    args = parser.parse_args()
    if args.repeat < 1:
        parser.error("--repeat must be positive")
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    with (out / "commands.jsonl").open("w") as log:
        measure(args, out, log)
