"""H3.3: rank legal cuts using multiple post-route STA endpoints."""
import argparse
import math
from pathlib import Path
import re

from flow import read, save, require, digest, Graph, emit, prove, simulate, testbench, physical


def paths(d, count):
    require(1 <= count <= 32, "expected 1..32 paths")
    mapped = (d / "mapped.v").read_text()
    nets = dict(re.findall(r"\bDFF_X\d+ (\w+) \([^;]*?\.Q\(([^)]+)\)", mapped))
    report = (d / "paths.rpt").read_text()
    found = []
    endpoints = set()
    for part in report.split("Startpoint: ")[1:]:
        src = part.split()[0]
        dst = re.search(r"^Endpoint: (\S+)", part, re.M)[1]
        slack = re.findall(r"^ *(-?\d+\.\d+) +slack \((?:MET|VIOLATED)\)", part, re.M)
        require(len(slack) == 1 and dst not in endpoints, "ambiguous STA report")
        endpoints.add(dst)
        found.append(dict(start=nets.get(src, src), end=nets.get(dst, dst), slack=float(slack[0])))
    require(found and len(found) <= 32 and found == sorted(found, key=lambda r: r["slack"]),
            "missing or unordered STA paths")
    return found[:count]


def cone(g, plan, path):
    # Estimate the cell chain from surviving register nets. Do not infer
    # datapath weights for reset/ready paths or renamed endpoints.
    src = re.fullmatch(r"([vn]\d+)_s(\d+)(?:\[\d+\])?", path["start"])
    dst = re.fullmatch(r"([vn]\d+)_s(\d+)(?:\[\d+\])?", path["end"])
    if not src:
        return []
    s = int(src[2])
    if dst and int(dst[2]) == s + 1:
        sinks = [dst[1]]
    elif re.fullmatch(r"out(?:\[\d+\])?", path["end"]) and s == plan["stages"] - 1:
        sinks = g.sinks
    else:
        return []
    chains = {src[1]: (0, [])}
    for k in g.order:
        if plan["stage"][k] == s:
            choices = [chains[d] for d in g.parents[k] if d in chains]
            if choices:
                cost, nodes = max(choices)
                chains[k] = cost + plan["cost"][k], nodes + [k]
    return max((chains[k] for k in sinks if k in chains), default=(0, []))[1]


def measure(d, count, guard):
    r = physical(d)
    sampled = paths(d, count)
    require(sampled[0]["slack"] == r["setup"], "inconsistent route timing")
    debt = [max(0, round((guard - t["slack"]) * 10000)) for t in sampled]
    r.update(paths=sampled, below=sum(x > 0 for x in debt), deficit_ns=sum(debt) / 10000,
             report=digest(d / "paths.rpt"), spef=digest(d / "routed.spef"))
    save(d / "evidence.json", r)
    return r


def rank(rows, growth, latency):
    require(0 <= growth and math.isfinite(growth) and 2 <= latency <= 7, "invalid budget")
    base = rows[0]
    candidates = []
    for r in rows:
        r["reason"] = ("routing" if r["drc"] else "hold" if r["hold"] < 0 else
                       "setup" if r["setup"] < 0 else "latency" if r["latency"] > latency else
                       "area" if r["area"] > base["area"] * (1 + growth) else
                       "lost slack" if r["setup"] < base["setup"] else "eligible")
        if r["reason"] == "eligible":
            candidates.append(r)
    if not candidates:
        return None
    return min(candidates, key=lambda r: (r["deficit_ns"], r["below"], r["latency"],
                                          r["area"], -r["setup"], r["name"]))["name"]


def propose(g, base, sampled, latency, guard, alternate):
    pressure = dict.fromkeys(g.order, 0)
    traces = []
    for path in sampled:
        nodes = cone(g, base, path)
        amount = max(0, round((guard - path["slack"]) * 10000))
        traces.append(dict(**path, nodes=nodes, deficit=amount))
        for k in nodes:
            pressure[k] += amount
    if not any(pressure.values()):
        return traces, []
    # Give the most exposed nodes up to 2x their ordinary weight. Use a
    # common scale so paths sharing a register boundary compete for cuts.
    peak = max(pressure.values())
    scaled = {k: c * (100 + (100 * pressure[k] + peak//2) // peak) for k, c in g.cost.items()}
    costs = g.cost
    plans = []
    try:
        g.cost = scaled
        for limit in range(base["stages"], latency):
            for late in ([False, True] if alternate else [False]):
                p = g.schedule(limit, weighted=True, late=late)
                if p["stage"] == base["stage"] or any(x["stage"] == p["stage"] for x in plans):
                    continue
                plans.append(p)
    finally:
        g.cost = costs
    return traces, plans


def controls(root, seed, plans, latency):
    # Retain ordinary schedules at the same depths. Do not credit a deeper
    # pipeline's speedup to the path weights if a simpler cut is better.
    depths = {p["stages"] for p in plans}
    for name in read(root / "variants.json"):
        if name == seed:
            continue
        p = read(root / name / "plan.json")
        if p["stages"] in depths and p["latency"] <= latency and all(
                p["stage"] != other["stage"] for other in plans):
            yield name


def prepare(root, seed, count, latency, guard, alternate, control):
    require(seed in read(root / "variants.json") and 2 <= latency <= 7 and 0 <= guard <= 2,
            "invalid seed or constraints")
    d = root / seed
    base = read(d / "plan.json")
    require(base["latency"] <= latency, "latency below seed")
    g = Graph(read(root / "graph.json")["modules"][root.name])
    require(emit(g, root.name, base, base["isolate"])[0] == (d / "pipe.v").read_text(), "stale graph")
    row = measure(d, count, guard)
    traces, plans = propose(g, base, row["paths"], latency, guard, alternate)
    variants = [seed]
    for p in plans:
        name = "j" + str(p["limit"]) + ("r" if p["late"] else "f")
        dest = root / name
        dest.mkdir()
        rtl, monitor = emit(g, root.name, p, base["isolate"])
        save(dest / "plan.json", p)
        (dest / "pipe.v").write_text(rtl)
        (dest / "monitor.vh").write_text(monitor)
        (dest / "tb.v").write_text(testbench(g, root.name, p["latency"]))
        prove(dest)
        simulate(dest)
        (dest / "pipe.sha256").write_text(digest(dest / "pipe.v") + "  pipe.v\n")
        variants.append(name)
    if control:
        variants.extend(controls(root, seed, plans, latency))
    save(root / "joint.json", dict(control=control, seed=seed, report=row["report"], guard=guard, count=count,
                                   latency=latency, alternate=alternate, traces=traces, variants=variants))
    print(" ".join(f"{root.name}/{v}" for v in variants[1:]))


def finish(root, growth):
    p = read(root / "joint.json")
    rows = [measure(root / p["seed"], p["count"], p["guard"])]
    require(rows[0]["report"] == p["report"] == digest(root / p["seed"] / "paths.rpt"), "changed paths")
    for v in p["variants"][1:]:
        rows.append(measure(root / v, p["count"], p["guard"]))
    best = rank(rows, growth, p["latency"])
    save(root / "joint-result.json", dict(selected=best, growth=growth, candidates=rows))
    require(best, "no feasible design")
    selected = root / best / "pipe.v"
    require(digest(selected) == next(r["rtl"] for r in rows if r["name"] == best), "changed RTL")
    (root / "selected.v").write_bytes(selected.read_bytes())
    print(root.name, "selected", best)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("action", choices=["prepare", "finish"])
    p.add_argument("root", type=Path)
    p.add_argument("--seed", default="s2")
    p.add_argument("--count", type=int, default=32)
    p.add_argument("--latency", type=int, default=4)
    p.add_argument("--growth", type=float, default=0.30)
    p.add_argument("--guard", type=float, default=0.20)
    p.add_argument("--alternate", type=int, choices=[0, 1], default=0)
    p.add_argument("--control", type=int, choices=[0, 1], default=1)
    a = p.parse_args()
    if a.action == "prepare":
        prepare(a.root, a.seed, a.count, a.latency, a.guard, bool(a.alternate), bool(a.control))
    else:
        finish(a.root, a.growth)
