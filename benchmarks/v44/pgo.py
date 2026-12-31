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
driver, output = map(Path, sys.argv[1:])
variants = ["clang", "base", "path", "pressure", "both"]
rng = random.Random(4400)
output.mkdir()
with (output / "sizes.csv").open("w") as sizes, (output / "paired.csv").open("w") as samples:
    w = csv.writer(sizes, lineterminator="\n")
    w.writerow("case,variant,profile_sha256,inlined,cold_sites,pressure_sites,text,elf_sha256".split(","))
    log = csv.writer(samples, lineterminator="\n")
    log.writerow("case,round,position,variant,calls,signature,wall_ns,cpu_ns".split(","))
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
        paths = {}
        for v in variants:
            cc = [clang] if v == "clang" else [veyk, "--passes=hotinline", "--opt-report",
                  "--hot-path=" + ("on" if v in ("path", "both") else "off"),
                  "--pressure=" + ("on" if v in ("pressure", "both") else "off")]
            p = run(*cc, *flags, "-fprofile-instr-use=" + str(profile), "-c", lib / source, "-o", work / "lib.o")
            if "warning:" in p.stderr:
                raise ValueError(p.stderr[-500:])
            records = [json.loads(x[9:]) for x in p.stderr.splitlines() if x.startswith("veyk-opt ")]
            counts = [sum(r[k] for r in records) for k in ("changed", "cold_sites", "pressure_sites")]
            app = paths[v] = work / v
            run(clang, work / "lib.o", work / "user.o", "-lm", work / "batch.o", "-Wl,--wrap=main", "-o", app)
            size = next(s.split()[1] for s in run("size", "-A", app).stdout.splitlines() if s.startswith(".text "))
            w.writerow([name, v, digest(profile), *counts, size, digest(app)])
            print(name, v, counts, size, flush=True)
        paired.VARIANTS[name] = variants
        paired.sample(log, paths, name, projects.reference(name), rng)
