"""Constrained PPA search across proof-backed schedules and placement densities."""
import argparse
from pathlib import Path

from flow import require, read, save, digest
from ppa import choose, CORNERS, corner, metric, validate
from workload import BASE, CASES, RC, scale, workload


def collect(d, multiple, vcd):
    validate(d)
    src = BASE / d.name
    for f in ("pipe.v", "plan.json", "proof.json", *(c + ".sha256" for c in CORNERS)):
        require(digest(src / f) == digest(d / f), "candidate identity mismatch")
    latency = read(d / "plan.json")["latency"]
    expected = {"routed.v", "sobel.hex", "routed.spef"}
    require(digest(d / "sobel.hex") == digest(d.parents[1] / "sobel.hex"), "different trace input")
    require(f"PASS Sobel X pixels=256 transactions=1536 cycles={1536 + latency}" in
            (d / "sobel.log").read_text(), "missing functional check")
    if vcd:
        expected.add("trace.vcd")
        require(b"$enddefinitions" in (d / "trace.vcd").read_bytes(), "missing VCD")
    parasitics = (d / "routed.spef").read_text()
    views = {}
    for rc in (RC if multiple else ["nom"]):
        expected.add(rc + ".spef")
        require(scale(parasitics, *RC[rc]) == (d / (rc + ".spef")).read_text(), "bad RC view")
        for c in CORNERS:
            name = rc + "-" + c
            expected.add(name + ".log")
            text = (d / (name + ".log")).read_text()
            values = corner(text)
            if vcd:
                n = int(metric(r"vcd +(\d+)", text))
                other = int(metric(r"unannotated +(\d+)", text))
                require(n > 0 and n >= 9 * other, "low VCD coverage")
                values.update(vcd_pins=n, unannotated=other)
            else:
                require("\nvcd " not in text, "unexpected VCD")
            if rc == "nom":
                baseline = corner((d / (c + ".log")).read_text())
                require(all(values[k] == baseline[k] for k in ("area", "mhz", "setup", "hold")),
                        "nominal timing mismatch")
                values["vectorless_w"] = baseline["total_w"]
            views[name] = values
    require(len({v["area"] for v in views.values()}) == 1, "area mismatch")
    for line in (d / "scenarios.sha256").read_text().splitlines():
        h, f = line.split()
        require(f in expected and digest(d / f) == h, "changed scenario evidence")
        expected.remove(f)
    require(not expected, "missing scenario evidence")
    return dict(name=d.parent.name + "/" + d.name, latency=latency, corners=views,
                drc=(d / "drc.rpt").stat().st_size, evidence=digest(d / "scenarios.sha256"))


def search(root, compact=1, multiple=1, vcd=1, search=1, **limits):
    for f in ("selected.v", "selected-routed.v", "selection.json"):
        (root / f).unlink(missing_ok=True)
    require((root / "sobel.hex").read_text() == workload(), "workload mismatch")
    rows = [collect(root / prefix / case, multiple, vcd)
            for prefix in (["ref", "compact"] if compact else ["ref"])
            for case in CASES]
    if not search:
        rows = rows[:1]
    else:
        depth, isolate = limits.get("depth", "both"), limits.get("isolate", "both")
        rows = [r for r in rows if (depth == "both" or r["name"][-3] == depth) and
                (isolate == "both" or r["name"][-1] == isolate)]
    weights = {k: v for k, v in limits.items() if k not in ("isolate", "depth")}
    best = choose(rows, scenarios=list(rows[0]["corners"]), **weights)
    result = dict(selected=best, frontier=[r["name"] for r in rows if r["pareto"]],
                  candidates=rows, limits=limits, compact=compact, multiple=multiple,
                  vcd=vcd, search=search)
    save(root / "selection.json", result)
    require(best, "no feasible design")
    for dest, src in (("selected.v", "pipe.v"), ("selected-routed.v", "routed.v")):
        (root / dest).write_bytes((root / best / src).read_bytes())
    print("Selected", best, "frontier", result["frontier"])
    return result


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("root", type=Path)
    for flag in ("compact", "multiple", "vcd", "search"):
        p.add_argument("--" + flag, type=int, choices=[0, 1], default=1)
    for flag in ("area", "power", "speed", "max-area", "max-mw", "min-mhz"):
        p.add_argument("--" + flag, type=float, default=0. if "-" in flag else 1.)
    p.add_argument("--latency", type=int, default=3)
    p.add_argument("--depth", choices=["1", "2", "both"], default="both")
    p.add_argument("--isolate", choices=["0", "1", "both"], default="both")
    search(**vars(p.parse_args()))
