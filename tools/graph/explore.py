"""Bounded signed DAG design exploration. Every selectable schedule needs induction."""
import argparse
from pathlib import Path
import re
import subprocess

from dag import certify, generate, miter
from flow import Graph, emit, read, require, simulate, testbench, prove, digest, save, yosys
from prove import Counterexample, CHECK, obligations
from ppa import validate, collect, choose, CORNERS, routed_sim


def verify(root, name, files):
    stamp = read(root / name)
    require(stamp["result"] == "PROVED" and set(stamp["sha256"]) == set(files) and
            all(digest(root / f) == stamp["sha256"][f] for f in files), "stale proof")


def check_source(root):
    verify(root, "dag.json", ["source.cpp", "kernel.json", "kernel.x", "raw.ir", "opt.ir",
                              "kernel.v", "Dag.lean", "check.v"])
    k = read(root / "kernel.json")
    raw, opt = [(root / f).read_text() for f in ("raw.ir", "opt.ir")]
    require(generate(k, raw, opt) == (root / "Dag.lean").read_text() and
            miter(k, opt) == (root / "check.v").read_text(), "different certificate")
    require(re.fullmatch(r"[A-Za-z_]\w*", k["name"]) and k["name"] not in ("veyk_pipe", "tb", "check"),
            "bad module")
    require("SAT proof finished - no model found: SUCCESS!" in (root / "sat.log").read_text(),
            "missing combinational proof")
    return k["name"]


def plans(g, top, depth, isolate, weighted, cap):
    """Enumerate order-preserving assignments, including reconvergent branches."""
    require(1 <= depth <= 6 and 1 <= cap <= 1024, "invalid search bounds")
    require(0 < len(g.order) <= 128 and isolate in ("0", "1", "both"), "unsupported graph or enable")
    costs = {k: g.cost[k] if weighted else 1 for k in g.order}
    stage = dict.fromkeys(g.inputs, 0)

    def walk(i, occupied):
        if i == len(g.order):
            count = max(occupied) + 1
            if len(occupied) != count:
                return
            last = dict(stage)
            path = dict.fromkeys(g.inputs, 0)
            for k in g.order:
                path[k] = costs[k] + max((path[j] for j in g.parents[k] if stage[j] == stage[k]), default=0)
                for j in g.parents[k]:
                    last[j] = max(last[j], stage[k])
            for k in g.sinks:
                last[k] = count-1
            for gate in (0, 1) if isolate == "both" else (int(isolate),):
                plan = dict(stages=count, latency=count+1, ii=1, stage=dict(stage), last=last,
                            peak=max(path.values()), cost=costs)
                pipe, monitor = emit(g, top, plan, bool(gate))
                yield plan, pipe, monitor
            return
        k = g.order[i]
        lo = max((stage[j] for j in g.parents[k]), default=0)
        for s in range(lo, depth):
            # A missing stage can only be filled by an unassigned node.
            used = occupied | {s}
            if max(used)+1-len(used) > len(g.order)-i-1:
                continue
            stage[k] = s
            yield from walk(i+1, used)
            del stage[k]

    for i, plan in enumerate(walk(0, set())):
        if i == cap:
            break
        yield f"p{i:04d}", *plan


def verify_pipe(d):
    verify(d, "proof.json", ["../kernel.v", "pipe.v", "monitor.vh", "plan.json",
                            "actual.smt2", "base.smt2", "step.smt2"])
    latency = read(d / "plan.json")["latency"]
    total = 0
    for phase in ("base", "step"):
        prefix, cases = obligations((d / "actual.smt2").read_text(), latency, phase)
        query = prefix + "".join("(push)\n" + c + CHECK + "(pop)\n" for c in cases)
        require((d / (phase + ".smt2")).read_text() == query, "different obligations")
        answers = d / (phase + ".retry")
        if not answers.exists():
            answers = d / (phase + ".answers")
        require(answers.read_text().splitlines() == ["unsat"] * len(cases), "unproved partition")
        total += len(cases)
    require(read(d / "proof.json")["obligations"] == total, "wrong obligation count")


def shortlist(rows, budget):
    good = [r for r in rows if r["status"] == "PROVED"]
    require(good and 1 <= budget <= 32, "no eligible designs or invalid route budget")
    # Reserve the lowest-latency control, then spend the budget on the
    # lowest peak costs at distinct depths before same-depth alternatives.
    best = min(good, key=lambda r: (r["latency"], r["bits"], r["name"]))
    result = [best]
    while len(result) < min(budget, len(good)):
        seen = {r["latency"] for r in result}
        result.append(min((r for r in good if r not in result),
                          key=lambda r: (r["latency"] in seen, r["peak"], r["bits"], r["name"])))
    return [r["name"] for r in result]


def explore(root, options):
    (root / "search.json").unlink(missing_ok=True)
    for f in ("selected.v", "selection.json"):
        (root / f).unlink(missing_ok=True)
    top = check_source(root)
    yosys(root, f"read_verilog kernel.v; hierarchy -check -top {top}; proc; opt; check -assert; "
          "write_json graph.json", "graph.log")
    g = Graph(read(root / "graph.json")["modules"][top], signed_mul=True)
    rows = []
    for name, plan, pipe, monitor in plans(g, top, **options["space"]):
        row = dict(name=name, bits=plan["register_bits"], peak=plan["peak"], latency=plan["latency"],
                   status="over budget")
        rows.append(row)
        if options["max_bits"] and row["bits"] > options["max_bits"]:
            continue
        d = root / name
        d.mkdir()
        save(d / "plan.json", plan)
        (d / "pipe.v").write_text(pipe)
        (d / "monitor.vh").write_text(monitor)
        (d / "tb.v").write_text(testbench(g, top, plan["latency"]))
        try:
            prove(d)
            verify_pipe(d)
            simulate(d)
        except (Counterexample, subprocess.TimeoutExpired, subprocess.CalledProcessError, ValueError) as err:
            (d / "proof.json").unlink(missing_ok=True)
            row["status"] = type(err).__name__
            continue
        row.update(status="PROVED", proof=digest(d / "proof.json"))
        (d / "pipe.sha256").write_text(digest(d / "pipe.v") + "  pipe.v\n")
        print(root.name, name, row["peak"], row["bits"], flush=True)
    save(root / "trials.json", rows)
    candidates = shortlist(rows, options["routes"])
    save(root / "search.json", dict(options=options, trials=digest(root / "trials.json"),
                                     source=digest(root / "dag.json"), candidates=candidates))


def eligible(root):
    check_source(root)
    stamp = read(root / "search.json")
    rows = read(root / "trials.json")
    require(digest(root / "dag.json") == stamp["source"] and digest(root / "trials.json") == stamp["trials"]
            and shortlist(rows, stamp["options"]["routes"]) == stamp["candidates"], "changed search")
    for r in rows:
        require(re.fullmatch(r"p[0-9]{4}", r["name"]), "bad candidate name")
        if r["status"] == "PROVED":
            d = root / r["name"]
            verify_pipe(d)
            require(digest(d / "proof.json") == r["proof"], "changed schedule proof")
    return stamp["candidates"]


def finish(root, limits, simulate_gates=True, net_equiv=False):
    for f in ("selected.v", "selection.json"):
        (root / f).unlink(missing_ok=True)
    rows = []
    proofs = {}
    for name in eligible(root):
        d = root / name
        validate(d)
        if net_equiv:
            from netlist import check
            check(d, root.parent / "cells.v", d / "cec")
            proofs[name] = digest(d / "cec/equivalence.json")
        if simulate_gates:
            simulate(d, gates=True)
            routed_sim(d)
        require((d / "rtl.txt").read_bytes() == (d / "gates.txt").read_bytes() ==
                (d / "routed.txt").read_bytes(), "gate mismatch")
        rows.append(collect(d, read(d / "plan.json")))
    winner = choose(rows, scenarios=CORNERS, **limits)
    decision = dict(limits=limits, candidates=rows, selected=winner)
    if net_equiv:
        decision["net_equiv"] = proofs
    save(root / "selection.json", decision)
    require(winner, "no feasible schedule")
    (root / "selected.v").write_bytes((root / winner / "pipe.v").read_bytes())
    print("Selected", winner)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("phase", choices=["prove", "list", "finish"])
    p.add_argument("root", type=Path)
    p.add_argument("--net-equiv", choices=[0, 1], type=int, default=0)
    p.add_argument("--depth", type=int, default=3)
    p.add_argument("--cap", type=int, default=24)
    p.add_argument("--routes", type=int, default=3)
    p.add_argument("--max-bits", type=int, default=0)
    p.add_argument("--isolate", choices=["0", "1", "both"], default="both")
    p.add_argument("--weighted", choices=[0, 1], type=int, default=1)
    for flag in ("area", "speed", "power", "max-area", "min-mhz", "max-mw"):
        p.add_argument("--" + flag, type=float, default=0. if "-" in flag else 1.)
    p.add_argument("--latency", type=int, default=4)
    a = p.parse_args()
    if a.phase == "prove":
        certify(a.root)
        explore(a.root, dict(space=dict(depth=a.depth, cap=a.cap, isolate=a.isolate, weighted=a.weighted),
                             routes=a.routes, max_bits=a.max_bits))
    elif a.phase == "list":
        print(" ".join(a.root.name + "/" + name for name in eligible(a.root)))
    else:
        finish(a.root, {k: vars(a)[k] for k in ("area", "speed", "power", "max_area", "min_mhz",
                                                "max_mw", "latency")}, net_equiv=a.net_equiv)
