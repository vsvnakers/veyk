"""Build the same client and library bitcode once for all V5 comparisons."""
import csv
import json
import os
import shutil
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "v41"))
from paired import BATCH
from library import projects, digest, train_reference
sys.path.insert(0, str(ROOT / "v49"))
from train import train_edges

driver, output = map(Path, sys.argv[1:3])
output.mkdir()
rows = []
alternate = "--alternate" in sys.argv
context = "--v51" in sys.argv
rules = ("context-specialize", "context-inline") if context else ("edge-inline", "edge-layout")
cases = ("specialize", "nested") if context else ("edges", "layout")


def run(*args, **kwargs):
    r = subprocess.run(args, text=True, capture_output=True, timeout=180, **kwargs)
    if r.returncode:
        raise RuntimeError(str(args) + r.stderr[-1400:])
    return r.stdout


def build(name, directory, source, client, pin):
    pkg = Path("/opt/veyk") / (name + ".zip")
    assert digest(pkg) == pin
    work = Path("/tmp/bench/v41") / name
    work.mkdir(parents=True)
    with zipfile.ZipFile(pkg) as archive:
        archive.extractall(work)
    lib = work / directory
    cpp = name == "fmt"
    clang = "clang++-18" if cpp else "clang-18"
    flags = ["-O2", "-I", lib / "include", "-std=c++20"] if cpp else [
        "-O2", "-I", lib, "-std=c17", "-DSQLITE_THREADSAFE=0", "-DSQLITE_OMIT_LOAD_EXTENSION"]
    veyk = driver.with_name("veyk++") if cpp else driver
    profile = ROOT / "reference/v42-linux-aarch64/v41" / name / "train.profdata"
    # Regenerate the IR-bound library profile for the native target.
    old = train_edges(name, veyk, clang, flags, profile, lib / source, work, client, work)
    (work / "verify.edges").unlink()
    base = ["--passes=hotinline,hotlayout", "--inline-revisit=on", "--edge-inline=on",
            "--edge-profile=" + str(old), "-fprofile-instr-use=" + str(profile)]
    if not cpp:
        base.append("--edge-layout=on")
    run(veyk, *base, *flags, "-c", "-emit-llvm", lib / source, "-o", work / "lib.bc")
    # Select training data at link time, without changing the client IR.
    source_text = (projects.HERE / client).read_text()
    if cpp:
        source_text = source_text.replace("100000", "iterations").replace("2654435761u", "multiplier")
        declarations = "extern unsigned iterations, multiplier;\n"
        values = ["unsigned iterations=25000, multiplier=2246822519u;",
                  "unsigned iterations=100000, multiplier=2654435761u;"]
    else:
        source_text = (source_text.replace("n < 256", "n < iterations").replace("n * 211", "n * stride")
                       .replace("start + 4096", "start + span"))
        sql = source_text[source_text.index('"CREATE TABLE'):source_text.index('",\n                   NULL')+1]
        source_text = source_text.replace(sql, "schema")
        declarations = "extern int iterations, stride, span;\nextern const char *schema;\n"
        values = ["int iterations=64, stride=503, span=1024;\nconst char *schema=" + sql.replace("10000","4096") + ";",
                  "int iterations=256, stride=211, span=4096;\nconst char *schema=" + sql + ";"]
    if alternate:
        from alternate import transform
        source_text = transform(name, source_text)
    (work / client).write_text(declarations + source_text)
    run(clang, *flags, "-c", "-emit-llvm", work / client, "-o", work / "client.bc")
    for label, text in zip(("train", "test"), values):
        (work / "data.c").write_text(text)
        run("clang-18", "-c", work / "data.c", "-o", work / (label + ".o"))
    run("clang-18", "-O2", "-c", ROOT / "v49/edges.c", "-o", work / "edges.o")
    run("clang-18", "-O2", f"-DBATCH={BATCH[name]}", "-c", ROOT / "batch.c", "-o", work / "batch.o")
    target = output / "bin" / name
    target.mkdir(parents=True)
    cross = [driver, "cross", work / "lib.bc", work / "client.bc"]
    run(*cross, "--context-record=on" if context else "--edge-record=on", "--out=record", cwd=work)
    run(clang, "record/result.o", "train.o", "edges.o", "-lm", "-o", "trainer", cwd=work)
    if alternate:
        from alternate import reference
        expected, training = reference(name), reference(name, train=True)
    else:
        expected, training = projects.reference(name), train_reference(name)
    counts = output / (name + ".edges")
    for f in (counts, work / "verify.edges"):
        r = run("./trainer", cwd=work, env={**os.environ, "VEYK_EDGE_OUT": str(f)})
        assert r.strip() == training and digest(f) == digest(counts)
    for variant in ("separate", "base", *cases, "both"):
        objects = []
        if variant == "separate":
            for obj in ("lib", "client"):
                run("clang-18", "-O2", "-Xclang", "-disable-llvm-passes", "-c", obj + ".bc",
                    "-o", obj + ".o", cwd=work)
                objects.append(obj + ".o")
        else:
            opts = [] if variant == "base" else ["--edge-profile=" + str(counts)]
            if context:
                opts.extend("--" + rule + "=on" for case, rule in zip(cases, rules)
                            if variant in (case, "both"))
            elif variant in ("edges", "both"):
                opts.extend(["--edge-inline=on", "--edge-cost=" + os.environ.get("COST", "on")])
            if not context and variant in ("layout", "both"):
                opts.append("--edge-layout=on")
            run(*cross, *opts, "--out=" + variant, cwd=work)
            objects.append(variant + "/result.o")
        app = target / variant
        # Finish linking on the native filesystem before copying to a bind mount.
        local = work / "app"
        run(clang, *objects, "test.o", "batch.o", "-Wl,--wrap=main", "-lm", "-o", local, cwd=work)
        assert run(local).splitlines() == [expected] * BATCH[name]
        shutil.copy2(local, app)
        assert digest(local) == digest(app)
        log = work / variant / "passes.log"
        records = [json.loads(s[9:]) for s in log.read_text().splitlines()
                   if s.startswith("veyk-opt ")] if log.exists() else []
        totals = [sum(r["changed"] for r in records if r["pass"] == rule)
                  for rule in rules]
        with (output / "sites.jsonl").open("a") as f:
            for r in records:
                if r["changed"]:
                    print(json.dumps([name, variant, r["function"], r["pass"], r["changed"]]), file=f)
        size = next(s.split()[1] for s in run("size", "-A", app).splitlines() if s.startswith(".text "))
        rows.append([name, variant, digest(counts), *totals, size, digest(app)])
        print(name, variant, totals, size, flush=True)


for project, info in projects.SOURCES.items():
    build(project, *info)
with (output / "sizes.csv").open("x") as f:
    writer = csv.writer(f, lineterminator="\n")
    metrics = "context_sites,nested_sites" if context else "edge_sites,placed"
    writer.writerow(f"case,variant,cross_sha256,{metrics},text,elf_sha256".split(","))
    writer.writerows(rows)
