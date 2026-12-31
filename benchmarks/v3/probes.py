"""Common-UART size isolation and out-of-sample reduction policy probes."""
import csv
import json
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from v2 import BOARD, RVFLAGS, TARGET, commands, digest, run  # noqa: E402

HERE = Path(__file__).resolve().parent
POLICIES = ["gcc", "clang", "keep", "late", "pair", "full", "auto"]
DISTRIBUTIONS = ["linear", "permuted", "random", "hot"]


def symbols(tool, path, log):
    lines = run([tool, "-S", "app"], path, log)["stdout"].splitlines()
    return {s[-1]: int(s[1], 16) for line in lines if len(s := line.split()) == 4}


def isolate(bench, out, tools, manifest, log):
    # Transform the header in a private build directory. Preserve V2 inputs.
    (out / "uart.h").write_text("void print_signature(unsigned);\n")
    uart = (BOARD / "uart.h").read_text().replace("#pragma once", "")
    (out / "uart.c").write_text(uart.replace("static inline void print_signature", "void print_signature"))
    run([tools["clang"], TARGET, *RVFLAGS, "-std=c17", "-O2", "-nostdlibinc", "-c",
         "uart.c", "-o", "uart.o"], out, log)
    with (bench / "results.csv").open() as f:
        original = {(r["case"], r["variant"]): r for r in csv.DictReader(f) if r["target"] == "rv64imc-lp64"}
    with (out / "isolation.csv").open("w", newline="") as fp:
        wr = csv.writer(fp, lineterminator="\n")
        wr.writerow(["case", "variant", "original", "shared_uart", "window_bytes", "main_bytes", "signature"])
        for case, expected in manifest["reference"].items():
            for variant in ["gcc", "clang", "all"]:
                work = out / case / variant
                work.mkdir(parents=True)
                compile_cmd, link, execute = commands(tools, bench, True, case, variant)
                if variant == "all" and manifest.get("stage") == "v3":
                    compile_cmd[compile_cmd.index("--passes=all")] = "--passes=v3"
                compile_cmd[compile_cmd.index(BOARD)] = out
                link.insert(link.index("-o"), out / "uart.o")
                run(compile_cmd, work, log)
                run(link, work, log)
                signature = run(execute, work, log)["stdout"].strip()
                if signature != expected:
                    raise ValueError(f"{case}/{variant}: UART mismatch")
                sections = run([tools["cross_size"], "-A", "app"], work, log)["stdout"].splitlines()
                size = next(int(l.split()[1]) for l in sections if l.startswith(".text "))
                syms = symbols("riscv64-unknown-elf-nm", work, log)
                wr.writerow([case, variant, original[case, variant]["text_bytes"], size, syms.get("window", 0),
                             syms["main"], signature])


def reference(bits, mode):
    # Modular sum of complete table traversals, independent of chain grouping.
    n = 1 << bits
    x = 5053
    total = 0
    for i in range(n):
        if mode < 2:
            j = i  # odd affine permutation covers every entry once
        else:
            x = (x * 1664525 + 1013904223) % 2**32
            j = x >> (32 - bits)
            if mode == 3 and i % 16:
                j %= 256
        total += (j * 2654435761) ^ (j >> 3)
    return f"{(7 + total * (2**22 // n)) % 2**32:08x}"


def policies(manifest):
    variants = manifest["variants"]
    return POLICIES + (["walk"] if "gather" in variants else []) + (["v42"] if "prefix" in variants else [])


def experiment(out, tools, rounds, log, choices):
    rng = random.Random(3309)
    paths = {}
    run([tools["clang"], "-std=c17", "-O2", "-c", HERE / "worksets.c", "-o", "harness.o"], out, log)
    with (out / "decision.jsonl").open("w") as plans:
        for policy in choices:
            work = out / policy
            paths[policy] = work
            work.mkdir()
            stock = policy in ("gcc", "clang")
            if stock:
                cc = [tools[policy]]
            elif policy == "v42":
                cc = [tools["veyk"], "--passes=all", "--opt-report"]
            elif policy == "walk":
                cc = [tools["veyk"], "--passes=reduce,gather", "--opt-report"]
            else:
                cc = [tools["veyk"], "--passes=reduce", "--reduction=" + policy, "--opt-report"]
            result = run([*cc, "-O2", "-std=c17", "-c", HERE / "window.c", "-o", "kernel.o"], work, log)
            run([tools["clang"], "kernel.o", out / "harness.o", "-o", "app"], work, log)
            syms = symbols("nm", work, log)
            decisions = [json.loads(l[10:]) for l in result["stderr"].splitlines() if l.startswith("veyk-plan ")]
            if not stock and not any(r["terms"] == 4 for r in decisions):
                raise ValueError(f"{policy}: did not recognize gather loop")
            if policy in ("pair", "late", "full") and not any(r["selected"] and r["choice"] == policy
                                                              for r in decisions):
                raise ValueError(f"{policy}: did not apply requested policy")
            walked = [json.loads(l[9:]) for l in result["stderr"].splitlines() if l.startswith("veyk-opt ")]
            hit = any(r["pass"] == "gather" and r["changed"] for r in walked)
            plans.write(json.dumps(dict(policy=policy, decisions=decisions, walk=hit, window_bytes=syms["window"],
                                        elf_sha256=digest(work / "app"))) + "\n")
            (work / "app.asm").write_text(run(["objdump", "-d", "app"], work, log)["stdout"])
    with (out / "worksets.csv").open("w", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["table_kib", "distribution", "round", "position", "policy", "signature", "kernel_ns"])
        for bits in (10, 14, 18, 22):
            for mode, name in enumerate(DISTRIBUTIONS):
                expected = reference(bits, mode)
                for step in range(rounds + 1):
                    order = choices.copy()
                    rng.shuffle(order)
                    for pos, policy in enumerate(order):
                        result = run(["./app", bits, mode], paths[policy], log)
                        signature, duration = result["stdout"].split()
                        if signature != expected:
                            raise ValueError(f"{name}/{bits}/{policy} mismatch: {signature} vs {expected}")
                        writer.writerow([1 << (bits - 8), name, step, pos, policy, signature, int(duration)])
            print("worksets", 1 << (bits - 8), "KiB PASS", flush=True)


if __name__ == "__main__":
    bench = Path(sys.argv[1]).resolve()
    out = bench / "probes"
    out.mkdir()
    manifest = json.loads((bench / "manifest.json").read_text())
    tools = {k: v["path"] for k, v in manifest["tools"].items()}
    with (out / "commands.jsonl").open("w") as log:
        isolate(bench, out, tools, manifest, log)
        experiment(out, tools, manifest["repetitions"], log, policies(manifest))
