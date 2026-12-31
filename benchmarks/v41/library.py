"""Use an independent training workload for each upstream library."""
import csv
import json
from pathlib import Path
import re
import sys
import zipfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "v3"))
import projects
from compare import digest, run

OLD_PGO = ["clang-pgo", "cold-pgo", "all-pgo", "without-cold-pgo"]

IR_PGO = ["clang-ir", "layout-ir"]
PGO = [*OLD_PGO, "v41-pgo", "without-inline-pgo", "without-layout-pgo", *IR_PGO]


def train_reference(name):
    if name == "fmt":
        code = 17
        for i in range(25000):
            for c in f"{i}:{i * 2246822519 % 2**32:08x}\n".encode():
                code = (code * 33 + c) % 2**32
    else:
        code = 0
        for n in range(64):
            start = 503 * n
            value = sum(k for k in range(1, 4097) if start <= k * 7919 % 65521 <= start + 1024)
            code = (code * 33 + value) % 2**32
    return f"{code:08x}"


def build(driver, root, name, log, results, cold, hot):
    directory, source, client, pin = projects.SOURCES[name]
    pkg = Path("/opt/veyk") / (name + ".zip")
    if digest(pkg) != pin:
        raise ValueError(name)
    out = root / name
    out.mkdir()
    with zipfile.ZipFile(pkg) as archive:
        for entry in archive.namelist():
            if entry == directory + "/" + source or entry.startswith(directory + "/include/") or entry.endswith("/sqlite3.h"):
                archive.extract(entry, out)
    lib = out / directory
    cpp = name == "fmt"
    flags = ["-O2", "-I", lib / "include", "-std=c++20"] if cpp else [
        "-O2", "-I", lib, "-std=c17", "-DSQLITE_THREADSAFE=0", "-DSQLITE_OMIT_LOAD_EXTENSION"]
    clang = "clang++-18" if cpp else "clang-18"
    veyk = driver.with_name("veyk++") if cpp else driver
    # Compile the training consumer separately. Only the upstream library
    # contributes counters. Evaluation links a fixed uninstrumented client.
    training = (projects.HERE / client).read_text()
    if cpp:
        training = training.replace("100000", "25000").replace("2654435761u", "2246822519u")
    else:
        training = (training.replace("x<10000", "x<4096").replace("n < 256", "n < 64")
                    .replace("n * 211", "n * 503").replace("start + 4096", "start + 1024"))
    (out / client).write_text(training)
    run([clang, *flags, "-c", client, "-o", "training.o"], out, log)
    run([clang, *flags, "-fprofile-instr-generate", lib / source, "training.o", "-lm", "-o", "train"], out, log)
    sig = run(["env", "LLVM_PROFILE_FILE=train.raw", "./train"], out, log)["stdout"].strip()
    if sig != train_reference(name) or sig == projects.reference(name):
        raise ValueError((name, "unexpected training signature", sig))
    run(["llvm-profdata-18", "merge", "train.raw", "-o", "train.profdata"], out, log)
    profile = out / "train.profdata"
    info = run(["llvm-profdata-18", "show", "--all-functions", profile], out, log)["stdout"]
    counts = sorted(((int(n), f) for f, n in re.findall(
        r"^  (.+):\n    Hash: .*\n    Counters: .*\n    Function count: (\d+)", info, re.M)), reverse=True)
    if not counts or not counts[0][0]:
        raise ValueError("no function counts")
    with (root / (name + "-entries.csv")).open("w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["function", "entries"])
        w.writerows((fn, n) for n, fn in counts)
    # Train the IR pipeline separately. Never reuse front-end counters as
    # edge counts. The library source path and optimization level must match.
    run([veyk, *flags, "-fprofile-generate", lib / source, "training.o", "-lm", "-o", "ir-train"], out, log)
    if run(["env", "LLVM_PROFILE_FILE=ir.raw", "./ir-train"], out, log)["stdout"].strip() != sig:
        raise ValueError("IR training mismatch")
    ir = out / "ir.profdata"
    run(["llvm-profdata-18", "merge", "ir.raw", "-o", ir], out, log)
    opts = {
        "clang-pgo": [clang],
        "cold-pgo": [veyk, "--passes=coldsize", "--opt-report"],
        "all-pgo": [veyk, "--passes=all", "--opt-report"],
        "without-cold-pgo": [veyk, "--passes=all", "--disable=coldsize"],
        "v41-pgo": [veyk, "--passes=v4.1"],
        "without-inline-pgo": [veyk, "--passes=all", "--disable=hotinline"],
        "without-layout-pgo": [veyk, "--passes=all", "--disable=hotlayout"],
        "clang-ir": [clang],
        "layout-ir": [veyk, "--passes=hotlayout", "--opt-report"],
    }
    for variant in PGO:
        cc = opts[variant]
        used = ir if variant in IR_PGO else profile
        work = out / variant
        work.mkdir()
        rec = run([*cc, *flags, "-fprofile-instr-use=" + str(used), "-c", lib / source, "-o", "lib.o"], work, log)
        if "warning:" in rec["stderr"]:
            raise ValueError(rec["stderr"][-500:])
        if "--opt-report" in cc:
            changes = [json.loads(x[9:]) for x in rec["stderr"].splitlines() if x.startswith("veyk-opt ")]
            for r in changes:
                if r["pass"] in ("hotinline", "hotlayout") and r["changed"]:
                    hot.writerow([name, variant, r["pass"], r["function"], r["changed"], r["budget_used"]])
        if variant == "cold-pgo":
            selected = [r["function"] for r in changes if r["pass"] == "coldsize" and r["changed"]]
            if not selected:
                raise ValueError("no cold functions selected")
            cold.writerows([name, fn] for fn in selected)
        results.writerow([name, variant, sig, digest(used), digest(work / "lib.o"), round(rec["ms"], 4)])
        print(name, variant, "built", flush=True)
    import shutil
    shutil.rmtree(lib)


def measure(driver, root):
    root.mkdir()
    with (root / "commands.jsonl").open("w") as log, (root / "profile.csv").open("w", newline="") as f, \
         (root / "cold.csv").open("w", newline="") as names, \
         (root / "hot.csv").open("w", newline="") as applied:
        hot = csv.writer(applied, lineterminator="\n")
        hot.writerow(["project", "variant", "pass", "function", "changes", "budget_used"])
        results = csv.writer(f, lineterminator="\n")
        results.writerow(["project", "variant", "training_signature", "profile_sha256", "library_sha256", "compile_ms"])
        cold = csv.writer(names, lineterminator="\n")
        cold.writerow(["project", "function"])
        for name in projects.SOURCES:
            build(driver, root, name, log, results, cold, hot)


if __name__ == "__main__":
    measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve())
