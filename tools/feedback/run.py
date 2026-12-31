"""F5 / H3.1 experiment driver, split across the pinned tool images."""
import argparse
import math
from pathlib import Path
import subprocess

from proof import prove
from retime import BASE, ROOT, SEARCH, prepare, read, require, sha, split, write


def simulate(d):
    latency = read(d / "xls.json")["latency"]
    subprocess.run(["iverilog", "-g2005-sv", "-s", "tb", f"-Ptb.L={latency}", "-o", "/tmp/tb",
                    ROOT / "tests/lab/stream.v", "kernel.v"], cwd=d, check=True)
    result = subprocess.run(["vvp", "/tmp/tb"], cwd=d, check=True, timeout=90,
                            capture_output=True, text=True).stdout
    require(result.startswith("PASS count=10225 "), "simulation failed")
    (d / "simulation.txt").write_text(result)


def gates(d):
    require(sha((d / "mapped.v").read_bytes()) == (d / "mapped.sha256").read_text().split()[0],
            "wrong mapped netlist")
    latency = read(d / "xls.json")["latency"]
    subprocess.run(["iverilog", "-g2005-sv", "-s", "tb", f"-Ptb.L={latency}", "-o", "/tmp/tb",
                    ROOT / "tests/lab/stream.v", "mapped.v", "../cells.v"], cwd=d, check=True)
    result = subprocess.run(["vvp", "/tmp/tb"], cwd=d, check=True, timeout=180,
                            capture_output=True, text=True).stdout
    require(result == (d / "simulation.txt").read_text(), "gate mismatch")
    (d / "gates.txt").write_text(result)


def evidence(d):
    plan = read(d.parent / "plan.json")
    reference = (d.parent / "reference.v").read_text()
    require(sha(reference.encode()) == plan["source_sha256"] and
            split(reference, d.name, plan["isolate"]) == (d / "kernel.v").read_text(),
            "candidate outside the proposed rewrite")
    require(read(d / "xls.json") == dict(latency=2 + int(d.name != "off"), ii=1),
            "unexpected latency or initiation interval")
    proof = read(d / "proof.json")
    for label, file in (("rtl", "kernel.v"), ("graph", "data.json"), ("query", "Aligned.lean"),
                        ("reference", "../ref.json")):
        require(proof[label] == sha((d / file).read_bytes()), "changed " + label)
    require(proof["result"] == "PROVED" and "Import proof for assert" in (d / "formal.log").read_text()
            and "SAT proof finished - no model found: SUCCESS" in (d / "formal.log").read_text()
            and (d / "gates.txt").read_text().startswith("PASS count=10225 ")
            and (d / "simulation.txt").read_bytes() == (d / "gates.txt").read_bytes(),
            "incomplete formal or functional checks")
    require(sha((d / "mapped.v").read_bytes()) == (d / "mapped.sha256").read_text().split()[0],
            "netlist changed")
    require((d / "routed.spef").stat().st_size > 0 and float((d / "period.txt").read_text()) == 2,
            "missing extraction or inconsistent clock")
    before, after = (d / "route.log").read_text().split("ROUTED_TIMING\n")
    kernel = read(BASE / "search/base/kernel.json")
    scalar = SEARCH["scalar"]
    mapped = (d / "mapped.v").read_text()
    return dict(name=d.name, latency=read(d / "xls.json")["latency"], proof=proof["result"],
                mapped=SEARCH["trace"](kernel, mapped, before), routed=SEARCH["trace"](kernel, mapped, after),
                area_um2=int(scalar(r"^Design area (\d+) um\^2", after)),
                hold_ns=float(scalar(r"^worst slack min ([-0-9.]+)$", after)),
                drc_bytes=(d / "drc.rpt").stat().st_size)


def choose(baseline, rows, growth, latency):
    require(math.isfinite(growth) and growth >= 0 and latency >= 2, "invalid budgets")
    base = baseline["routed"]["setup_ns"]
    for row in rows:
        slack = row["routed"]["setup_ns"]
        row["reason"] = ("routing" if row["drc_bytes"] else "hold" if row["hold_ns"] < 0 else
                         "setup" if slack < 0 else "latency" if row["latency"] > latency else
                         "area" if row["area_um2"] > baseline["area_um2"] * (1 + growth) else
                         "no improvement" if slack <= base else "eligible")
    qualified = [r for r in rows if r["reason"] == "eligible"]
    if not qualified:
        return "baseline"
    return min(qualified, key=lambda r: (-r["routed"]["setup_ns"], r["area_um2"], r["name"]))["name"]


def retry(rows):
    # Only spend another route on candidates now limited by the interface.
    return [r["name"] for r in rows if r["routed"]["end"]["name"] == "in_ready"
            and r["routed"]["start"]["name"] in ("rst", "out_ready")
            and r["reason"] not in ("routing", "hold", "latency")]


def finalize(root, growth, latency):
    primary = read(root / "loop/plan.json")
    require(sha((root / "loop/reference.v").read_bytes()) == primary["source_sha256"] ==
            (BASE / "search/base/s1/rtl.sha256").read_text().strip(), "invalid fallback RTL")
    rows = []
    for folder in ("loop", "isolated"):
        if not (root / folder).exists():
            continue
        plan = read(root / folder / "plan.json")
        require(plan["report_sha256"] == primary["report_sha256"] and
                plan["baseline"] == primary["baseline"], "mixed baseline conditions")
        for name in plan["cuts"]:
            row = evidence(root / folder / name)
            row["name"] = f"{folder}/{name}"
            row["isolate"] = plan["isolate"]
            rows.append(row)
    selected = choose(primary["baseline"], rows, growth, latency)
    result = dict(selected=selected, max_growth=growth, max_latency=latency, candidates=rows)
    write(root / "result.json", result)
    rtl = root / ("loop/reference.v" if selected == "baseline" else selected + "/kernel.v")
    (root / "selected.v").write_bytes(rtl.read_bytes())
    print("Selected", selected, sha(rtl.read_bytes()))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("stage", choices=["prepare", "prove", "gate", "select", "retry", "final"])
    p.add_argument("--out", type=Path, default=Path("/out/loop"))
    p.add_argument("--baseline", type=Path, default=BASE)
    p.add_argument("--cuts", choices=["mul,pair", "mul", "pair", "off"], default="mul,pair")
    p.add_argument("--isolate", type=int, choices=[0, 1], default=0)
    p.add_argument("--guard", type=float, default=0.15)
    p.add_argument("--growth", type=float, default=0.20)
    p.add_argument("--latency", type=int, default=3)
    args = p.parse_args()
    out = args.out.resolve()
    if args.stage == "final":
        return finalize(out.parent, args.growth, args.latency)
    if args.stage == "retry":
        print(",".join(retry(read(out / "decision.json")["candidates"])))
        return
    if args.stage == "prepare":
        cuts = [] if args.cuts == "off" else args.cuts.split(",")
        plan = prepare(args.baseline, out, cuts, bool(args.isolate), args.guard)
        print(*plan["cuts"])
        return
    plan = read(out / "plan.json")
    designs = [out / name for name in plan["cuts"]]
    if args.stage == "prove":
        theorem = subprocess.run(["lean", "-DwarningAsError=true", ROOT / "tools/feedback/Stream.lean"],
                                 text=True, capture_output=True, check=True, timeout=60)
        require(theorem.stdout.strip() == "'stream' does not depend on any axioms", "stream proof")
        (out / "stream.log").write_text(theorem.stdout)
        for d in designs:
            prove(d, out / "ref.json")
            simulate(d)
    if args.stage == "gate":
        for d in designs:
            gates(d)
    if args.stage == "select":
        result = out / "decision.json"
        result.unlink(missing_ok=True)
        rows = [evidence(d) for d in designs]
        selected = choose(plan["baseline"], rows, args.growth, args.latency)
        write(result, dict(selected=selected, max_growth=args.growth, max_latency=args.latency, candidates=rows))
        print(result.read_text())


if __name__ == "__main__":
    main()
