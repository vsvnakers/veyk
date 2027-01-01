"""Reproducible image workload, gate VCD capture and SPEF sensitivity views."""
import argparse
from decimal import Decimal
import gzip
from hashlib import sha256
from pathlib import Path
import subprocess
import zlib

from flow import read, require, digest
from bridge import generate
from ppa import validate

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "benchmarks/reference/v48-linux-aarch64/mac16"
CASES = ("s1i0", "s1i1", "s2i0", "s2i1")
RC = {"low": ("0.80", "0.90"), "nom": ("1", "1"), "high": ("1.20", "1.10")}


def pixels():
    # Only the pinned non-interlaced grayscale PNG is supported.
    data = (ROOT / "benchmarks/v49/camera.png").read_bytes()
    require(sha256(data).hexdigest() ==
            "b0793d2adda0fa6ae899c03989482bff9a42d3d5690fc7e3648f2795d730c23a", "image mismatch")
    index = 8
    chunks = []
    while index < len(data):
        size = int.from_bytes(data[index:index+4], "big")
        if data[index+4:index+8] == b"IDAT":
            chunks.append(data[index+8:index+8+size])
        index += size + 12
    stream = zlib.decompress(b"".join(chunks))
    require(len(stream) == 512 * 513, "unexpected image size")
    rows = []
    for offset in range(0, len(stream), 513):
        mode = stream[offset]
        row = bytearray()
        for x, byte in enumerate(stream[offset+1:offset+513]):
            a = row[-1] if x else 0
            b = rows[-1][x] if rows else 0
            c = rows[-1][x-1] if rows and x else 0
            pred = a + b - c
            paeth = min((a, b, c), key=lambda v: abs(pred-v))
            row.append((byte + (0, a, b, (a+b)//2, paeth)[mode]) % 256)
        rows.append(row)
    return rows


def workload():
    image = pixels()
    lines = []
    for y in range(16, 512, 32):
        acc = [0] * 16
        for dy, scale in ((-1, 1), (0, 2), (1, 1)):
            for dx in (-1, 1):
                weight = dx * scale
                for i in range(16):
                    p = image[y+dy][16 + i*32 + dx] - 128
                    acc[i] += p * weight
                    lines.append(f"{p & 255:02x}{weight & 255:02x}{acc[i] & 65535:04x}\n")
    return "".join(lines)


def scale(text, r, c):
    if r == c == "1":
        return text
    out = []
    counts = dict(CAP=0, RES=0, D_NET=0)
    mode = None
    for line in text.splitlines():
        parts = line.split()
        if line.startswith("*"):
            mode = parts[0][1:]
        if parts and (mode == "D_NET" and parts[0] == "*D_NET" or
                      mode in ("CAP", "RES") and parts[0].isdigit()):
            parts[-1] = format(Decimal(parts[-1]) * Decimal(r if mode == "RES" else c), "f")
            line = " ".join(parts)
            counts[mode] += 1
        out.append(line)
    require(all(counts.values()), "incomplete SPEF")
    return "\n".join(out) + "\n"


def raw(p):
    return p.read_bytes() if p.exists() else gzip.decompress(Path(str(p) + ".gz").read_bytes())


def restore(root, f9, compact):
    require(f9 is not None, "missing narrow MAC proof")
    stamp = read(f9 / "bridge.json")
    files = {"source.cpp", "kernel.json", "kernel.x", "raw.ir", "opt.ir",
             "kernel.v", "Bridge.lean", "check.v"}
    require(set(stamp["sha256"]) == files and
            stamp["mode"] == "wrap" and stamp["result"] == "PROVED" and
            all(digest(f9 / k) == h for k, h in stamp["sha256"].items()), "stale bridge")
    text = generate(read(f9 / "kernel.json"), (f9 / "raw.ir").read_text(),
                    (f9 / "opt.ir").read_text(), "wrap")
    require((f9 / "source.cpp").read_bytes() == (ROOT / "examples/hls/signed.cpp").read_bytes()
            and (f9 / "Bridge.lean").read_text() == text, "different signed source")
    require((f9 / "kernel.v").read_bytes() == raw(BASE / "kernel.v"), "different MAC")
    samples = workload()
    (root / "sobel.hex").write_text(samples)
    for variant in CASES:
        src = BASE / variant
        proof = read(src / "proof.json")
        require(proof["result"] == "PROVED" and all(
            sha256(raw(src / k)).hexdigest() == h for k, h in proof["sha256"].items()), "proof mismatch")
        for prefix in (["ref", "compact"] if compact else ["ref"]):
            d = root / prefix / variant
            d.mkdir(parents=True)
            for f in ("proof.json", "pipe.v", "plan.json"):
                (d / f).write_bytes(raw(src / f))
            (d / "pipe.sha256").write_text(digest(d / "pipe.v") + "  pipe.v\n")
            if prefix == "ref":
                manifest = raw(src / "analysis.sha256")
                (d / "analysis.sha256").write_bytes(manifest)
                for line in manifest.decode().splitlines():
                    f = line.split()[1]
                    (d / f).write_bytes(raw(src / f))
                validate(d)


def capture(root, d, vcd, multiple):
    validate(d)
    require(digest(d / "pipe.v") == digest(BASE / d.name / "pipe.v"), "wrong variant")
    (d / "sobel.hex").write_bytes((root / "sobel.hex").read_bytes())
    subprocess.run(["iverilog", "-g2012", "-s", "tb", "-o", "sim", ROOT / "tools/graph/sobel.v",
                    "routed.v", root / "cells.v"], cwd=d, timeout=90, check=True)
    p = subprocess.run(["vvp", "sim"], cwd=d, timeout=120, check=True, text=True, capture_output=True)
    (d / "sim").unlink()
    require("PASS Sobel X pixels=256 transactions=1536" in p.stdout, "incomplete VCD")
    (d / "sobel.log").write_text(p.stdout)
    if not vcd:
        (d / "trace.vcd").unlink()
    text = (d / "routed.spef").read_text()
    for rc in (RC if multiple else ["nom"]):
        (d / (rc + ".spef")).write_text(scale(text, *RC[rc]))
    print(d.parent.name, d.name, flush=True)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("phase", choices=["restore", "capture"])
    p.add_argument("root", type=Path)
    p.add_argument("--bridge", type=Path)
    for option in ("compact", "multiple", "vcd"):
        p.add_argument("--" + option, type=int, choices=[0, 1], default=1)
    a = p.parse_args()
    if a.phase == "restore":
        restore(a.root, a.bridge, a.compact)
    else:
        for prefix in (["ref", "compact"] if a.compact else ["ref"]):
            for v in CASES:
                capture(a.root, a.root / prefix / v, a.vcd, a.multiple)
