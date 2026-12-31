"""Compile upstream C and C++ libraries and separately rebuild their consumers."""
import csv
from pathlib import Path
import random
import sys
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from compare import digest, run  # noqa: E402

SOURCES = {
    "sqlite": ("sqlite-amalgamation-3450300", "sqlite3.c", "sqlite.c",
               "ea170e73e447703e8359308ca2e4366a3ae0c4304a8665896f068c736781c651"),
    "fmt": ("fmt-10.2.1", "src/format.cc", "format.cpp",
            "d368f9c39a33a3aef800f5be372ec1df1c12ad57ada1f60adc62f24c0e348469"),
}
HERE = Path(__file__).resolve().parent


def reference(name):
    if name == "fmt":
        code = 17
        for i in range(100000):
            for c in f"{i}:{i * 2654435761 % 2**32:08x}\n".encode():
                code = (code * 33 + c) % 2**32
    else:
        code = 0
        prefix = [0] * 65522
        for k in range(1, 10001):
            prefix[1 + k * 7919 % 65521] += k
        for i in range(1, len(prefix)):
            prefix[i] += prefix[i - 1]
        for n in range(256):
            i = 211 * n
            code = (code * 33 + prefix[i + 4097] - prefix[i]) % 2**32
    return f"{code:08x}"


def measure(driver, out, stage="v3"):
    rng = random.Random(305)
    out.mkdir(parents=True)
    with (out / "projects.csv").open("w", newline="") as f, (out / "commands.jsonl").open("w") as log:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["project", "compiler", "library_ms", "client_ms", "link_ms", "rebuild_ms",
                         "text_bytes", "signature", "elf_sha256", "run_ms"])
        for name, (directory, source, client, pin) in SOURCES.items():
            archive = Path("/opt/veyk") / (name + ".zip")
            if digest(archive) != pin:
                raise ValueError("unexpected project archive: " + name)
            base = out / name
            base.mkdir()
            with zipfile.ZipFile(archive) as z:
                for item in z.namelist():
                    if item == directory + "/" + source or item.startswith(directory + "/include/") or item.endswith("/sqlite3.h"):
                        z.extract(item, base)
            project = base / directory
            cpp = name == "fmt"
            flags = ["-I", project / "include", "-std=c++20"] if cpp else [
                "-I", project, "-std=c17", "-DSQLITE_THREADSAFE=0", "-DSQLITE_OMIT_LOAD_EXTENSION"]
            clang = "clang++-18" if cpp else "clang-18"
            veyk = driver.with_name("veyk++") if cpp else driver
            expected = reference(name)
            phases = {}
            compilers = {"gcc": ["g++-13" if cpp else "gcc-13"], "clang": [clang],
                         "none": [veyk, "--passes=none"]}
            if stage == "v4":
                compilers["v3"] = [veyk, "--passes=v3"]
            compilers["all"] = [veyk, "--passes=all" if stage == "v4" else "--passes=v3"]
            for variant, compiler in compilers.items():
                work = base / variant
                work.mkdir()
                cmd = [*compiler, "-O2", *flags, "-c"]
                lib = run([*cmd, project / source, "-o", "lib.o"], work, log)["ms"]
                consumer = [*cmd, HERE / client, "-o", "user.o"]
                user = run(consumer, work, log)["ms"]
                link = [clang, "lib.o", "user.o", "-lm", "-o", "app"]
                link_ms = run(link, work, log)["ms"]
                rebuild = run(consumer, work, log)["ms"] + run(link, work, log)["ms"]
                if variant == "none" and digest(work / "app") != digest(base / "clang/app"):
                    raise RuntimeError(name + " disabled baseline differs")
                text = next(l.split()[1] for l in run(["size", "-A", "app"], work, log)["stdout"].splitlines()
                            if l.startswith(".text "))
                phases[variant] = [round(t, 4) for t in (lib, user, link_ms, rebuild)] + [text, expected, digest(work / "app")]
                print(name, variant, "built", flush=True)
            for step in range(8):
                order = list(phases)
                rng.shuffle(order)
                for variant in order:
                    result = run(["./app"], base / variant, log)
                    if result["stdout"].strip() != expected:
                        raise RuntimeError(f"{name}/{variant} incorrect result")
                    if step:
                        phases[variant].append(round(result["ms"], 5))
            for variant, fields in phases.items():
                writer.writerow([name, variant, *fields[:-7], " ".join(map(str, fields[-7:]))])
            f.flush()
            print(name, expected, "PASS", flush=True)
            # Retain the objects, links and logs, not another upstream source tree.
            import shutil
            shutil.rmtree(project)


if __name__ == "__main__":
    measure(Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), *sys.argv[3:])
