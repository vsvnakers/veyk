"""Randomized paired V2 comparisons. All variants share a linker per target."""
import argparse
import csv
import json
import os
from pathlib import Path
import platform
import random
import statistics

from compare import BOARD, CASES, ROOT, SOURCE, TARGET, digest, reference, run, tool

PASSES = "ssa fold algebra cfg cse load dce licm reduce".split()
VARIANTS = {"gcc": [], "clang": [], "none": ["--passes=none"],
            "observe": ["--passes=observe"], "all": ["--passes=all"]}
for name in PASSES:
    VARIANTS[name] = ["--passes=" + name]
    VARIANTS["without-" + name] = ["--passes=all", "--disable=" + name]
WINDOW = ROOT / "benchmarks/reduction.c"
BRANCHES = ROOT / "benchmarks/branches.c"
SEED = 201825


def branches_reference():
    state = 17
    for i in range(1 << 20):
        x = (18 * (state ^ i) ^ 260) % (1 << 32)
        state = (x // 8 + (x % 8) * (1 << 29) + (160 if x & 8 else 0)) % (1 << 32)
    return f"{state:08x}"


def window_reference(gather):
    prefix = [0]
    for i in range(2048):
        value = (17 + i) * 2654435761
        if gather:
            value = (value % 1024) ** 2 ^ (17 * 4567)
        prefix.append(prefix[-1] + value)
    state = 17
    for _ in range(32768):
        k = state % 1024
        state = (state * 33 + prefix[k + 1024] - prefix[k]) % (1 << 32)
    return f"{state:08x}"


def commands(tools, out, rv, case, variant):
    gcc = variant == "gcc"
    cc = tools["cross_gcc" if rv and gcc else variant if variant in ("gcc", "clang") else "veyk"]
    flags = ["-std=c17", "-O2", *VARIANTS[variant]]
    if case == "gather":
        flags.append("-DGATHER")
    if case in CASES:
        flags.append(f"-DCASE={CASES[case]}")
    if rv:
        flags += ["-DBARE", "-I", BOARD]
        if gcc:
            flags += RVFLAGS
        elif variant == "clang":
            flags += [TARGET, "--no-default-config", *RVFLAGS, "-nostdlibinc"]
        else:
            flags += [TARGET]
    source = SOURCE if case in CASES else BRANCHES if case == "branches" else WINDOW
    compile_cmd = [cc, *flags, "-c", source, "-o", "kernel.o"]
    if rv:
        link = [tools["lld"], "-T", BOARD / "virt.ld", out / "start.o", "kernel.o", "-o", "app"]
        execute = [tools["qemu"], "-machine", "virt", "-smp", "1", "-m", "128M",
                   "-bios", "none", "-display", "none", "-monitor", "none",
                   "-serial", "stdio", "-kernel", "app"]
    else:
        link = [tools["clang"], "kernel.o", "-o", "app"]
        execute = ["./app"]
    return compile_cmd, link, execute


RVFLAGS = ["-march=rv64imc", "-mabi=lp64", "-mcmodel=medany", "-ffreestanding"]


def measure(out, repeat, driver, log, reports, samples, summary):
    tools = {key: tool(name) for key, name in {
        "clang": "clang-18", "gcc": "gcc-13", "veyk": driver, "lld": "ld.lld-18",
        "qemu": "qemu-system-riscv64", "cross_gcc": "riscv64-unknown-elf-gcc",
        "size": "size", "cross_size": "riscv64-unknown-elf-size",
        "objdump": "objdump", "cross_objdump": "riscv64-unknown-elf-objdump",
    }.items()}
    os.environ.update(LC_ALL="C", VEYK_CC=tools["clang"], VEYK_RV64_CC=tools["clang"])
    plugin = Path(driver).resolve().parent / "VeykPasses.so"
    files = [SOURCE, WINDOW, BRANCHES, Path(__file__).resolve(), ROOT / "benchmarks/compare.py",
             BOARD / "virt.ld", BOARD / "start.S", BOARD / "uart.h"]
    run([tools["clang"], TARGET, *RVFLAGS, "-c", BOARD / "start.S", "-o", "start.o"], out, log)
    expected = {case: reference(case) for case in CASES}
    expected["window"] = window_reference(False)
    expected["gather"] = window_reference(True)
    expected["branches"] = branches_reference()
    manifest = dict(platform=platform.platform(), repetitions=repeat, warmups=1, seed=SEED,
                    policy="C17 -O2, shuffled per round, common linker per target, process wall ms",
                    variants=VARIANTS, reference=expected, plugin_sha256=digest(plugin),
                    startup_sha256=digest(out / "start.o"),
                    inputs={str(p.relative_to(ROOT)): digest(p) for p in files},
                    tools={k: dict(path=v, sha256=digest(v),
                                   version=run([v, "--version"], out, log)["stdout"].splitlines()[0])
                           for k, v in tools.items()})
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    samples.writerow(["target", "case", "variant", "round", "position", "compile_ms",
                      "link_ms", "native_ms", "qemu_ms", "signature"])
    summary.writerow(["target", "case", "variant", "signature", "text_bytes", "rodata_bytes",
                      "compile_ms", "link_ms", "native_ms", "qemu_ms", "changes",
                      "object_sha256", "elf_sha256"])
    rng = random.Random(SEED)
    for rv in (False, True):
        target = "rv64imc-lp64" if rv else platform.machine() + "-native"
        for case, signature in expected.items():
            base = out / target / case
            times = {name: [] for name in VARIANTS}
            for step in range(repeat + 1):
                order = list(VARIANTS)
                rng.shuffle(order)
                for position, variant in enumerate(order):
                    work = base / variant
                    work.mkdir(parents=True, exist_ok=True)
                    cmds = commands(tools, out, rv, case, variant)
                    build, link, result = [run(cmd, work, log) for cmd in cmds]
                    actual = result["stdout"].strip()
                    if actual != signature:
                        raise RuntimeError(f"{work}: expected {signature}, got {actual!r}")
                    elapsed = [round(x["ms"], 5) for x in (build, link, result)]
                    samples.writerow([target, case, variant, step, position, *elapsed[:2],
                                      "" if rv else elapsed[2], elapsed[2] if rv else "", actual])
                    if step:
                        times[variant].append(elapsed)

            for variant, data in times.items():
                work = base / variant
                if variant in ("none", "observe") and digest(work / "app") != digest(base / "clang/app"):
                    raise RuntimeError(f"{work}: baseline mismatch")
                changes = 0
                if variant not in ("gcc", "clang", "none", "observe"):
                    # Reporting and disassembly never enter a timed sample.
                    cmd = commands(tools, out, rv, case, variant)[0]
                    report = run([*cmd[:-1], "report.o", "--opt-report"], work, log)
                    if digest(work / "report.o") != digest(work / "kernel.o"):
                        raise RuntimeError(f"{work}: reporting changed code generation")
                    seen = set()
                    for line in report["stderr"].splitlines():
                        if line.startswith("veyk-opt "):
                            entry = json.loads(line[9:])
                            seen.add(entry["pass"])
                            changes += entry["changed"]
                            reports.write(json.dumps(dict(target=target, case=case, variant=variant,
                                                          **entry), separators=(",", ":")) + "\n")
                    wanted = set(PASSES) if variant == "all" else {variant}
                    if variant.startswith("without-"):
                        wanted = set(PASSES) - {variant[8:]}
                    if seen != wanted:
                        raise RuntimeError(f"{work}: saw {seen}, expected {wanted}")
                size = tools["cross_size" if rv else "size"]
                sections = run([size, "-A", "app"], work, log)["stdout"].splitlines()
                sizes = {cols[0]: int(cols[1]) for line in sections
                         if len(cols := line.split()) >= 2 and cols[0].startswith(".")}
                objdump = tools["cross_objdump" if rv else "objdump"]
                (work / "app.asm").write_text(run([objdump, "-d", "app"], work, log)["stdout"])
                compile_ms, link_ms, runtime = [round(statistics.median(c), 5) for c in zip(*data)]
                summary.writerow([target, case, variant, signature, sizes[".text"], sizes.get(".rodata", 0),
                                  compile_ms, link_ms, "" if rv else runtime, runtime if rv else "",
                                  changes, digest(work / "kernel.o"), digest(work / "app")])
            print(target, case, signature, len(VARIANTS), "variants PASS", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--veyk", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--repeat", type=int, default=5)
    args = parser.parse_args()
    if args.repeat < 1:
        parser.error("--repeat must be positive")
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=False)
    with ((out / "commands.jsonl").open("w") as log,
          (out / "reports.jsonl").open("w") as reports,
          (out / "samples.csv").open("w", newline="") as samples,
          (out / "results.csv").open("w", newline="") as summary):
        measure(out, args.repeat, args.veyk, log, reports,
                csv.writer(samples, lineterminator="\n"), csv.writer(summary, lineterminator="\n"))
