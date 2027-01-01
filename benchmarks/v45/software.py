"""Replay the V4.2 FE profiles on the same paths with an independent consumer."""
import csv
import json
from pathlib import Path
import random
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "v41"))
import paired
from library import projects, digest

run = paired.run
driver, output = map(Path, sys.argv[1:3])
v49 = sys.argv[-1] == "--v49"
v48 = sys.argv[-1] == "--v48"
v47 = sys.argv[-1] == "--v47"
new = sys.argv[-1] == "--v46"
variants = ["clang", "base", "revisit" if new else "affinity", "peel" if new else "chain", "both"]
policies = ("--inline-revisit=", "--switch-peel=") if new else ("--inline-affinity=", "--call-chain=")
metrics = [("inline-revisit", "changed"), ("switch-peel", "changed")] if new else [
    ("hotinline", "preferred"), ("hotlayout", "preferred")]

if v47:
    variants = ["clang", "base", "loop", "cases", "both"]
    policies = ("--loop-dispatch=", "--case-chain=")
    metrics = [("loop-dispatch", "changed"), ("case-chain", "changed")]


if v48:
    variants = ["clang", "base", "dispatch", "scratch", "both"]
    policies = ("--dispatch-inline=", "--scratch-inline=")
    metrics = [("dispatch-inline", "changed"), ("scratch-inline", "changed")]


if v49:
    variants = ["clang", "base", "edges", "layout", "both"]
    policies = ("--edge-inline=", "--edge-layout=")
    metrics = [("edge-inline", "changed"), ("edge-layout", "changed")]


def train_edges(name, veyk, clang, flags, profile, source, work, client):
    from library import train_reference
    data = (projects.HERE / client).read_text()
    if name == "fmt":
        data = data.replace("100000", "25000").replace("2654435761u", "2246822519u")
    else:
        data = (data.replace("x<10000", "x<4096").replace("n < 256", "n < 64")
                .replace("n * 211", "n * 503").replace("start + 4096", "start + 1024"))
    (work / client).write_text(data)
    run(clang, *flags, "-c", work / client, "-o", work / "trainer.o")
    run("clang-18", "-O2", "-c", ROOT / "v49/edges.c", "-o", work / "edges.o")
    run(veyk, "--passes=hotinline,hotlayout", "--inline-revisit=on", "--edge-record=on",
        *flags, "-fprofile-instr-use=" + str(profile), "-c", source, "-o", work / "lib.o")
    run(clang, work / "lib.o", work / "trainer.o", work / "edges.o", "-lm", "-o", work / "train")
    path = output / (name + ".edges")
    for f in (path, work / "verify.edges"):
        p = run("env", "VEYK_EDGE_OUT=" + str(f), work / "train")
        if p.stdout.strip() != train_reference(name) or digest(f) != digest(path):
            raise ValueError("edge training mismatch")
    return path


def build():
    rows = []
    for name, (directory, source, client, pin) in projects.SOURCES.items():
        pkg = Path("/opt/veyk") / (name + ".zip")
        if digest(pkg) != pin:
            raise ValueError(name)
        work = Path("/tmp/bench/v41") / name
        work.mkdir(parents=True)
        with zipfile.ZipFile(pkg) as archive:
            archive.extractall(work)
        lib = work / directory
        profile = ROOT / "reference/v42-linux-aarch64/v41" / name / "train.profdata"
        cpp = name == "fmt"
        flags = ["-O2", "-I", lib / "include", "-std=c++20"] if cpp else [
            "-O2", "-I", lib, "-std=c17", "-DSQLITE_THREADSAFE=0", "-DSQLITE_OMIT_LOAD_EXTENSION"]
        clang = "clang++-18" if cpp else "clang-18"
        veyk = driver.with_name("veyk++") if cpp else driver
        run(clang, *flags, "-c", projects.HERE / client, "-o", work / "user.o")
        run("clang-18", "-std=c17", "-O2", f"-DBATCH={paired.BATCH[name]}",
            "-c", ROOT / "batch.c", "-o", work / "batch.o")
        target = output / "bin" / name
        target.mkdir(parents=True)
        if v49:
            edges = train_edges(name, veyk, clang, flags, profile, lib / source, work, client)
        for v in variants:
            cc = [clang] if v == "clang" else [veyk, "--passes=hotinline,hotlayout", "--opt-report",
                  policies[0] + ("on" if v in (variants[2], "both") else "off"),
                  policies[1] + ("on" if v in (variants[3], "both") else "off")]
            if (v47 or v48 or v49) and v != "clang":
                cc.append("--inline-revisit=on")
            if v49 and v in ("edges", "layout", "both"):
                cc.append("--edge-profile=" + str(edges))
            p = run(*cc, *flags, "-fprofile-instr-use=" + str(profile), "-c", lib / source, "-o", work / "lib.o")
            if "warning:" in p.stderr:
                raise ValueError(p.stderr[-500:])
            records = [json.loads(x[9:]) for x in p.stderr.splitlines() if x.startswith("veyk-opt ")]
            if v48 or v49:
                with (output / "sites.jsonl").open("a") as log:
                    for r in records:
                        if r["changed"] and r["pass"] in {rule for rule, _ in metrics}:
                            print(json.dumps(dict(case=name, variant=v, function=r["function"],
                                                  policy=r["pass"], sites=r["changed"])), file=log)
            counts = [sum(r[k] for r in records if r["pass"] == rule)
                      for rule, k in [("hotinline", "changed"), *metrics]]
            app = target / v
            run(clang, work / "lib.o", work / "user.o", "-lm", work / "batch.o", "-Wl,--wrap=main", "-o", app)
            size = next(s.split()[1] for s in run("size", "-A", app).stdout.splitlines() if s.startswith(".text "))
            rows.append([name, v, digest(profile), *counts, size, digest(app)])
            print(name, v, counts, size, flush=True)
    with (output / "sizes.csv").open("w") as stream:
        writer = csv.writer(stream, lineterminator="\n")
        extra = "revisited,peeled" if new else "dominant,followers"
        if v47:
            extra = "loop_cases,chain_cases"
        if v48:
            extra = "dispatch_sites,scratch_sites"
        if v49:
            extra = "edge_sites,placed"
        writer.writerow(f"case,variant,profile_sha256,inlined,{extra},text,elf_sha256".split(","))
        writer.writerows(rows)


def measure(label, seed):
    rng = random.Random(seed)
    with (output / "sizes.csv").open() as f:
        hashes = {(r["case"], r["variant"]): r["elf_sha256"] for r in csv.DictReader(f)}
    with (output / (label + ".csv")).open("x") as samples:
        log = csv.writer(samples, lineterminator="\n")
        log.writerow("case,round,position,variant,calls,signature,wall_ns,cpu_ns".split(","))
        for name in projects.SOURCES:
            expected = projects.reference(name)
            paths = {v: output / "bin" / name / v for v in variants}
            for v, path in paths.items():
                if digest(path) != hashes[name, v]:
                    raise ValueError("program changed")
            # One warmup and six shuffled Latin squares. Every variant runs
            # six times in each position, using the same uninstrumented client.
            orders = [variants[:]]
            for _ in range(6):
                row = variants[:]
                rng.shuffle(row)
                for i in rng.sample(range(len(row)), len(row)):
                    orders.append(row[i:] + row[:i])
            for r, order in enumerate(orders):
                for pos, v in enumerate(order):
                    p = run(paths[v])
                    if p.stdout.splitlines() != [expected] * paired.BATCH[name]:
                        raise ValueError((name, v, r, p.stdout[:120]))
                    wall, cpu = map(int, p.stderr.split())
                    log.writerow([name, r, pos, v, paired.BATCH[name], expected, wall, cpu])


if sys.argv[3] == "build":
    output.mkdir()
    build()
else:
    measure(sys.argv[3], int(sys.argv[4]))
