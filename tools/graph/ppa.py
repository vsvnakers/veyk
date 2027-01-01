"""H3.4 robust selection over one physical implementation per candidate."""
import argparse
import math
from pathlib import Path
import re
import subprocess

from flow import require, digest, read, save, simulate

CORNERS = ("slow_1p08V_125C", "typ_1p20V_25C", "fast_1p32V_m40C")


def metric(pattern, text):
    values = re.findall("^" + pattern, text, re.M)
    require(len(values) == 1, "missing or repeated " + pattern)
    return values[0]


def corner(text):
    require("Power (Watts)" in text and " time 1ns" in text and "[ERROR" not in text,
            "invalid analysis units or tool error")
    area = int(metric(r"Design area (\d+) um\^2", text))
    setup = float(metric(r"worst slack max (\S+)", text))
    hold = float(metric(r"worst slack min (\S+)", text))
    mhz = float(metric(r"core period_min = \S+ fmax = (\S+)", text))
    watts = [float(s) for s in metric(r"Total +(\S+) +(\S+) +(\S+) +(\S+) +100\.0%", text)]
    require(area > 0 and math.isfinite(hold) and math.isfinite(setup) and math.isfinite(mhz)
            and mhz > 0 and all(math.isfinite(v) and v >= 0 for v in watts)
            and watts[3] > 0 and math.isclose(sum(watts[:3]), watts[3], rel_tol=1e-5),
            "bad timing or power values")
    return dict(area=area, setup=setup, hold=hold, mhz=mhz,
                internal_w=watts[0], switching_w=watts[1], leakage_w=watts[2], total_w=watts[3])


def collect(d, plan):
    logs = {c: corner((d / (c + ".log")).read_text()) for c in CORNERS}
    require(len({v["area"] for v in logs.values()}) == 1, "area mismatch across corners")
    return dict(name=d.name, latency=plan["latency"], drc=(d / "drc.rpt").stat().st_size,
                corners=logs)


def choose(rows, *, corners="all", area=1., power=1., speed=1., max_area=0.,
           max_mw=0., min_mhz=0., latency=3, scenarios=None):
    weights = (area, power, speed)
    require(all(math.isfinite(v) and v >= 0 for v in (*weights, max_area, max_mw, min_mhz))
            and 0 < sum(weights) < math.inf and 2 <= latency <= (7 if scenarios else 3) and corners in ("typ", "all"),
            "bad budgets or weights")
    active = scenarios or (CORNERS if corners == "all" else CORNERS[1:2])
    eligible = []
    for row in rows:
        views = [row["corners"][c] for c in active]
        a = views[0]["area"]
        mw = max(v["total_w"] for v in views) * 1000
        mhz = min(v["mhz"] for v in views)
        reason = ("routing" if row["drc"] else "latency" if row["latency"] > latency else
                  "setup" if min(v["setup"] for v in views) < 0 else
                  "hold" if min(v["hold"] for v in views) < 0 else
                  "area" if max_area and a > max_area else
                  "power" if max_mw and mw > max_mw else
                  "speed" if mhz < min_mhz else "eligible")
        row.update(area=a, mw=mw, mhz=mhz, reason=reason, score=None, pareto=False)
        if reason == "eligible":
            eligible.append(row)
    if not eligible:
        return None

    def objectives(row):
        return [v for v, w in zip((row["area"], row["mw"], 1 / row["mhz"]), weights) if w]

    def dominates(a, b):
        x, y = objectives(a), objectives(b)
        return x != y and all(i <= j for i, j in zip(x, y))

    ideal = [min(v) for v in zip(*(objectives(r) for r in eligible))]
    for row in eligible:
        row["pareto"] = not any(dominates(r, row) for r in eligible)
        penalties = [x / best - 1 for x, best in zip(objectives(row), ideal)]
        row["score"] = sum((w / sum(weights)) * x for x, w in
                           zip(penalties, (w for w in weights if w)))
    return min((r for r in eligible if r["pareto"]),
               key=lambda r: (r["score"], r["latency"], r["name"]))["name"]


def routed_sim(d):
    # OpenROAD can reorder top ports. Connect the DUT by name.
    tb = (d / "tb.v").read_text()
    tb, count = re.subn(r"veyk_pipe dut\(.*\);", "veyk_pipe dut(.*);", tb)
    require(count == 1, "missing DUT")
    (d / "routed-tb.v").write_text(tb)
    subprocess.run(["iverilog", "-g2012", "-s", "tb", "-o", "sim", "routed-tb.v",
                    "../kernel.v", "routed.v", "../../cells.v"], cwd=d, check=True, timeout=60)
    p = subprocess.run(["vvp", "sim"], cwd=d, text=True, capture_output=True, timeout=120, check=True)
    (d / "sim").unlink()
    require(p.stdout == (d / "rtl.txt").read_text(), "routed mismatch")
    (d / "routed.txt").write_text(p.stdout)


def validate(d):
    expected = {"pipe.v", "mapped.v", "routed.v", "routed.spef", "drc.rpt",
                "route.log", "synth.log"} | {c + ext for c in CORNERS for ext in (".log", ".sha256")}
    for line in (d / "analysis.sha256").read_text().splitlines():
        h, f = line.split()
        require(f in expected and digest(d / f) == h, "changed physical evidence")
        expected.remove(f)
    require(not expected and b"*D_NET" in (d / "routed.spef").read_bytes(), "incomplete analysis")
    for c in CORNERS:
        h, path = (d / (c + ".sha256")).read_text().split()
        require(re.fullmatch(r"[0-9a-f]{64}", h) and
                Path(path).name == "sg13g2_stdcell_" + c + ".lib", "wrong corner library")


def finish(root, limits):
    selected = root / "selected.v"
    selected.unlink(missing_ok=True)
    stamp = read(root / "mac.json")
    require(all(digest(root / f) == h for f, h in stamp["sha256"].items()), "stale input")
    rows = []
    for name in stamp["variants"]:
        d = root / name
        proof = read(d / "proof.json")
        require(proof["result"] == "PROVED" and
                all(digest(d / f) == h for f, h in proof["sha256"].items()), "changed RTL proof")
        validate(d)
        simulate(d, gates=True)
        routed_sim(d)
        rows.append(collect(d, read(d / "plan.json")))
    best = choose(rows, **limits)
    save(root / "selection.json", dict(limits=limits, candidates=rows, selected=best))
    require(best, "no feasible candidate")
    selected.write_bytes((root / best / "pipe.v").read_bytes())
    print(root.name, "selected", best)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("root", type=Path)
    p.add_argument("--corners", choices=["typ", "all"], default="all")
    for flag in ("area", "power", "speed", "max-area", "max-mw", "min-mhz"):
        p.add_argument("--" + flag, type=float, default=0. if "-" in flag else 1.)
    p.add_argument("--latency", type=int, default=3)
    args = vars(p.parse_args())
    finish(args.pop("root"), args)
