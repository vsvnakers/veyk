"""Collect two independent exact site profiles for the library."""
from pathlib import Path

from paired import run
from library import digest, projects

ROOT = Path(__file__).resolve().parents[1]


def train_edges(name, veyk, clang, flags, profile, source, work, client, output):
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
