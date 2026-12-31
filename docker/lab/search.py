"""Reproducible dot8 search. Use separate containers for each toolchain."""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import shutil
import subprocess
import sys

ROOT = Path("/out") / os.environ.get("SEARCH", "search")
SRC = Path("/src")
LAB = SRC / "tools/lab/veyk-lab.py"
FORMS = {"base": [], "tree": ["--tree"], "slim": ["--narrow"], "both": ["--tree", "--narrow"]}


def read(p):
    return json.loads(p.read_text())


def write(p, data):
    p.write_text(json.dumps(data, indent=2) + "\n")


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def prepare(forms, stages):
    ROOT.mkdir()
    for name in forms:
        out = ROOT / name
        subprocess.run(["/out/install/bin/veyk", "hls", SRC / "examples/hls/dot8.cpp",
                        "--top=dot8", "--emit=dslx", *FORMS[name], "--out", out], check=True)
        shutil.copyfile("/out/dot/vectors.txt", out / "vectors.txt")
        for depth in stages:
            (out / f"s{depth}").mkdir()
    write(ROOT / "plan.json", dict(forms=forms, stages=stages))


def check_form(out):
    report = read(out / "report.json")
    opts = FORMS[out.name]
    if (report["status"] != "GENERATED" or report["tree"] != ("--tree" in opts)
            or report["narrow"] != ("--narrow" in opts)
            or (report["tree"] and report["tree_equivalence"] != "PROVED")
            or (report["narrow"] and (report["ranges"], report["width_equivalence"]) != ("PROVED", "PROVED"))):
        raise ValueError("missing arithmetic proof")


def lower(plan):
    api = runpy.run_path(str(LAB))

    def generate(name):
        out = ROOT / name
        check_form(out)
        subprocess.run(["python3", "-B", SRC / "tests/lab/xls.py", LAB], cwd=out, check=True)
        for stage in plan["stages"]:
            folder = out / f"s{stage}"
            shutil.copyfile(out / "opt.ir", folder / "opt.ir")
            api["pipeline"](folder, read(out / "kernel.json"), stage)

    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(generate, plan["forms"]))


def simulate(plan):
    dot = runpy.run_path(str(SRC / "tests/lab/dot.py"))
    for name in plan["forms"]:
        out = ROOT / name
        subprocess.run(["python3", "-B", SRC / "tests/lab/dot.py"], cwd=out, check=True)
        for stage in plan["stages"]:
            folder = out / f"s{stage}"
            latency = read(folder / "xls.json")["latency"]
            shutil.copyfile(out / "vectors.txt", folder / "vectors.txt")
            shutil.copyfile(out / "opt.txt", folder / "expected.txt")
            dot["run"]("iverilog", "-g2005-sv", "-s", "tb", f"-Ptb.L={latency}", "-o", "/tmp/tb",
                       SRC / "tests/lab/stream.v", folder / "kernel.v")
            result = subprocess.run(["vvp", "/tmp/tb"], cwd=folder, capture_output=True,
                                    text=True, timeout=60, check=True).stdout
            if not result.startswith("PASS count=10225 "):
                raise ValueError(result)
            print(folder, result.strip())
            (folder / "simulation.txt").write_text(result)
            (folder / "rtl.sha256").write_text(digest(folder / "kernel.v") + "\n")


def gate(plan):
    def test(folder):
        latency = read(folder / "xls.json")["latency"]
        if digest(folder / "mapped.v") != (folder / "mapped.sha256").read_text().split()[0]:
            raise ValueError("mapped netlist changed")
        subprocess.run(["iverilog", "-g2005-sv", "-s", "tb", f"-Ptb.L={latency}", "-o", "sim",
                        SRC / "tests/lab/stream.v", "mapped.v", ROOT / "cells.v"],
                       cwd=folder, check=True, timeout=60)
        result = subprocess.run(["vvp", "sim"], cwd=folder, capture_output=True,
                                text=True, timeout=180, check=True).stdout
        (folder / "sim").unlink()
        if result != (folder / "simulation.txt").read_text():
            raise ValueError(f"gate simulation mismatch for {folder}")
        (folder / "gates.txt").write_text(result)
        print(folder, "mapped", result.strip(), flush=True)
    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(test, [ROOT / n / f"s{s}" for n in plan["forms"] for s in plan["stages"]]))


def scalar(pattern, text):
    matches = re.findall(pattern, text, re.M)
    if len(matches) != 1:
        raise ValueError(f"expected one metric matching {pattern}")
    return matches[0]


def registers(synth):
    return int(scalar(r"^\s*(\d+)\s+\S+\s+DFF_X1$", synth))


def metrics(folder, period, limit):
    form = folder.parent
    check_form(form)
    info = read(folder / "xls.json")
    formal = (folder / "formal.log").read_text()
    timing = (folder / "timing.log").read_text()
    synth = (folder / "synth.log").read_text()
    if (info["raw_to_optimized"] != "PROVED" or info["ii"] != 1
            or info["stages"] != int(folder.name[1:]) or not 1 <= info["latency"] <= 7
            or digest(folder / "opt.ir") != digest(form / "opt.ir")
            or digest(folder / "mapped.v") != (folder / "mapped.sha256").read_text().split()[0]
            or (form / "xls-check.txt").read_text().strip() != "Verified equivalent"
            or not (folder / "simulation.txt").read_text().startswith("PASS count=10225 ")
            or (folder / "gates.txt").read_bytes() != (folder / "simulation.txt").read_bytes()
            or digest(folder / "kernel.v") != (folder / "rtl.sha256").read_text().strip()
            or "Import proof for assert" not in formal or "no model found: SUCCESS" not in formal
            or "Path Group: core" not in timing or "time 1ns" not in timing
            or re.search("warning|unconstrained|error", timing, re.I)
            or float((folder / "period.txt").read_text()) != period):
        raise ValueError(f"incomplete evidence for {folder}")
    area = float(scalar(r"Chip area for module .*?: ([0-9.]+)", synth))
    slack = float(scalar(r"^worst slack max ([-0-9.]+)$", timing))
    reason = "latency" if info["latency"] > limit else "setup" if slack < 0 else "eligible"
    return dict(name=str(folder.relative_to(ROOT)), latency=info["latency"], area=area,
                slack=slack, reason=reason, registers=registers(synth))


def select(rows, objective):
    def key(row):
        cost = (row["area"], -row["slack"])
        return (*(cost if objective == "area" else reversed(cost)), row["latency"], row["name"])
    feasible = [r for r in rows if r["reason"] == "eligible"]
    return min(feasible, key=key)["name"] if feasible else None


def trace(kernel, netlist, timing):
    """Recover available XLS node names. Physical optimization may rename cells."""
    def endpoint(label):
        name = scalar(r"^" + label + r": (\S+)", timing)
        item = dict(name=name)
        cell = re.search(r"\bDFF_X1\s+" + re.escape(name) + r"\s+\(([^;]+)\);", netlist)
        if not cell:
            return item
        q = re.search(r"\.Q\(([^)]+)\)", cell[1])
        if not q:
            return item
        item["net"] = q[1]
        found = re.search(r"\bp\d+_v(\d+)_", q[1])
        node = int(found[1]) if found else kernel["result"] if q[1].startswith("out[") else None
        if node is not None and node < len(kernel["nodes"]):
            item.update(node=node, source_line=kernel["nodes"][node]["line"])
        return item
    return dict(start=endpoint("Startpoint"), end=endpoint("Endpoint"),
                setup_ns=float(scalar(r"^worst slack max ([-0-9.]+)$", timing)))


def feedback(plan):
    winner = (ROOT / "winner.txt").read_text().strip()
    if winner not in {f"{n}/s{s}" for n in plan["forms"] for s in plan["stages"]}:
        raise ValueError("invalid finalist")
    d = ROOT / winner
    kernel = read(d.parent / "kernel.json")
    netlist = (d / "mapped.v").read_text()
    before, after = (d / "route.log").read_text().split("ROUTED_TIMING\n")
    result = dict(winner=winner, mapped=trace(kernel, netlist, before),
                  routed=trace(kernel, netlist, after),
                  hold_ns=float(scalar(r"^worst slack min ([-0-9.]+)$", after)),
                  area_um2=int(scalar(r"^Design area (\d+) um\^2", after)),
                  drc_bytes=(d / "drc.rpt").stat().st_size)
    write(ROOT / "feedback.json", result)
    print(json.dumps(result))
    if result["drc_bytes"] or min(result["hold_ns"], result["routed"]["setup_ns"]) < 0:
        raise ValueError("physical recheck failed")


def rank(plan):
    for name in ("winner.txt", "results.json"):
        (ROOT / name).unlink(missing_ok=True)
    period = float(os.environ["PERIOD"])
    limit = int(os.environ["LIMIT"])
    objective = os.environ["OBJECTIVE"]
    if not (0 < period < 1000 and 1 <= limit <= 7 and objective in ("area", "slack")):
        raise ValueError("invalid constraints")
    rows = [metrics(ROOT / n / f"s{s}", period, limit) for n in plan["forms"] for s in plan["stages"]]
    winner = select(rows, objective)
    write(ROOT / "results.json", dict(period=period, limit=limit, objective=objective,
                                      candidates=rows, winner=winner))
    if not winner:
        raise ValueError("no feasible design")
    (ROOT / "winner.txt").write_text(winner + "\n")
    print("Selected", winner)


if __name__ == "__main__":
    action = sys.argv[1]
    if action == "prepare":
        smoke = "smoke" in sys.argv
        prepare(["both"] if smoke else list(FORMS), [2] if smoke else [1, 2, 3])
    else:
        actions = {"lower": lower, "simulate": simulate, "gate": gate, "rank": rank, "feedback": feedback}
        actions[action](read(ROOT / "plan.json"))
