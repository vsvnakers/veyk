"""Compare paired Clang and Veyk profiles, native ThinLTO and cache reuse."""
import csv
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from compare import run, digest  # noqa: E402

HERE = Path(__file__).resolve().parent
SOURCES = [HERE / "client.c", HERE / "lookup.c"]


def reference(x, count=1 << 20):
    for i in range(count):
        x ^= i
        x = ((x * 33 + (x >> 7) + 3) if x & 31 else ((x * 33 + (x >> 5)) ^ 0xcafe)) % 2**32
    return f"{x:08x}"


def measure(bench, out, log, writer):
    manifest = json.loads((bench / "manifest.json").read_text())
    clang, driver, lld = [manifest["tools"][k]["path"] for k in ("clang", "veyk", "lld")]
    # A single frontend profile, with different inputs for training and evaluation.
    run([clang, "-std=c17", "-O2", "-fprofile-instr-generate", *SOURCES, "-o", "train"], out, log)
    training = run(["env", "LLVM_PROFILE_FILE=train.raw", "./train", "train"], out, log)
    train_hash = reference(397, 1 << 18)
    if training["stdout"].strip() != train_hash:
        raise ValueError("training signature")
    run(["llvm-profdata-18", "merge", "train.raw", "-o", "train.profdata"], out, log)
    profile = digest(out / "train.profdata")
    expected = reference(7937)
    info = run(["llvm-profdata-18", "show", "--function=lookup", "--counts", "train.profdata"], out, log)
    if train_hash == expected or "Function count: 262144" not in info["stdout"]:
        raise ValueError("unexpected profile or indistinguishable training/evaluation signatures")
    writer.writerow(["compiler", "pgo", "thin", "compile_ms", "link_ms", "relink_ms", "cache_files",
                     "lookup_symbol", "signature", "text_bytes", "profile_sha256", "runtime_ms", "training_signature"])
    for pgo in (0, 1):
        for thin in (0, 1):
            for variant in ("clang", "all"):
                work = out / f"{variant}-{pgo}-{thin}"
                work.mkdir()
                cc = [clang] if variant == "clang" else [driver, "--passes=all" if manifest.get("stage") == "v4" else "--passes=v3"]
                flags = ["-O2", "-std=c17"]
                link = []
                if pgo:
                    flags.append("-fprofile-instr-use=" + str(out / "train.profdata"))
                if thin:
                    flags.append("-flto=thin")
                    if variant == "clang":
                        link = ["--ld-path=" + lld, "-Wl,--thinlto-cache-dir=" + str(work / "cache")]
                    else:
                        link = ["--thin-cache=cache"]
                elapsed = sum(run([*cc, *flags, "-c", src], work, log)["ms"] for src in SOURCES)
                command = [*cc, *flags, *link, "client.o", "lookup.o", "-o", "app"]
                first = run(command, work, log)
                def cache():
                    return {p.name: p.stat().st_mtime_ns for p in (work / "cache").glob("llvmcache-*")}
                cold = cache()
                second = run(command, work, log)
                if thin and (not cold or cache() != cold):
                    raise ValueError("expected a warm ThinLTO cache")
                syms = run(["llvm-nm-18", "app"], work, log)["stdout"]
                size = next(l.split()[1] for l in run(["size", "-A", "app"], work, log)["stdout"].splitlines()
                            if l.startswith(".text "))
                times = []
                for step in range(8):
                    result = run(["./app"], work, log)
                    if result["stdout"].strip() != expected:
                        raise ValueError(f"{work} feedback mismatch")
                    if step:
                        times.append(str(round(result["ms"], 5)))
                writer.writerow([variant, pgo, thin, round(elapsed, 4), round(first["ms"], 4),
                                 round(second["ms"], 4), len(cold), int(" lookup\n" in syms),
                                 expected, size, profile if pgo else "", " ".join(times), train_hash])
    print("PGO + ThinLTO", expected, "8 configurations PASS", flush=True)


if __name__ == "__main__":
    bench = Path(sys.argv[1]).resolve()
    out = bench / "feedback"
    out.mkdir()
    with (out / "commands.jsonl").open("w") as log, (out / "feedback.csv").open("w", newline="") as f:
        measure(bench, out, log, csv.writer(f, lineterminator="\n"))
