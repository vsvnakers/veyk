"""Build, check, route and select an arithmetic pipeline from XLS Verilog."""
import argparse
import json
import math
from pathlib import Path
import re
import subprocess

from prove import digest, prove, save, yosys
from schedule import Graph, require
from rtl import emit


def read(p):
    return json.loads(p.read_text())


def testbench(g, top, latency):
    decl = "\n".join(f"  reg [{w-1}:0] {k};" for k, w in g.inputs.items())
    assign = "\n".join(f"      {k} = {{$random(seed), $random(seed)}};" for k in g.inputs)
    args = ", ".join(g.inputs)
    return f"""module tb;
  integer seed = 46, i, j, count = 0, stalls = 0;
  reg clk = 0, rst, in_valid, out_ready;
{decl}
  wire in_ready, out_valid;
  wire [{len(g.output)-1}:0] out, gold;
  reg [{len(g.output)-1}:0] queue [0:{latency-1}];
  reg [{latency-1}:0] valid;
  {top} spec({args}, gold);
  veyk_pipe dut(clk, rst, in_valid, out_ready, {args}, in_ready, out_valid, out);
  initial begin
    for (i = 0; i < 4096 + {latency}; i = i+1) begin
      rst = i == 0 || i == 513 || i == 3000;
      out_ready = i >= 4096 || ($random(seed) & 3) != 0;
      in_valid = i < 4096 && ($random(seed) & 7) != 0;
{assign}
      #5;
      if (out_valid !== (!rst && valid[{latency-1}]) ||
          in_ready !== (!rst && (!valid[{latency-1}] || out_ready))) $fatal(1,"protocol");
      if (out_valid && out !== queue[{latency-1}]) $fatal(1,"data");
      if (out_valid && out_ready) count = count + 1;
      if (rst) valid = 0;
      else if (in_ready) begin
        valid = (valid << 1) | in_valid;
        for (j = {latency-1}; j > 0; j = j-1) queue[j] = queue[j-1];
        queue[0] = gold;
      end else stalls = stalls + 1;
      #5 clk = 1;
      #5 clk = 0;
    end
    if (valid || count < 2000 || stalls == 0) $fatal(1,"coverage");
    $display("PASS count=%0d stalls=%0d",count,stalls);
  end
endmodule
"""


def simulate(d, gates=False):
    source = ["mapped.v", "../../cells.v"] if gates else ["pipe.v"]
    subprocess.run(["iverilog", "-g2012", "-s", "tb", "-o", "sim", "tb.v", "../kernel.v", *source],
                   cwd=d, check=True, timeout=60)
    p = subprocess.run(["vvp", "sim"], cwd=d, check=True, timeout=120, text=True, capture_output=True)
    require(p.stdout.startswith("PASS count="), "simulation failed")
    if gates:
        require(p.stdout == (d / "rtl.txt").read_text(), "gate results differ")
    (d / ("gates.txt" if gates else "rtl.txt")).write_text(p.stdout)
    (d / "sim").unlink()


def build(root, top, limits, weighted, late, isolate):
    require(re.fullmatch(r"[A-Za-z_]\w*", top) and top not in ("veyk_pipe", "tb"), "bad top")
    xls = read(root / "xls.json")
    require(xls["raw_to_optimized"] == "PROVED", "XLS checks missing")
    if xls.get("checker") == "lean":
        from certificate import certify
        certify(root)
        require(digest(root / "opt.ir") == xls["ir"] and digest(root / "kernel.v") == xls["rtl_sha256"],
                "unbound XLS output")
    else:
        require((root / "xls-check.txt").read_text().strip() == "Verified equivalent", "XLS checks missing")
    yosys(root, f"read_verilog kernel.v; hierarchy -check -top {top}; proc; opt; check -assert; "
          "write_json graph.json", "graph.log")
    g = Graph(read(root / "graph.json")["modules"][top])
    if xls.get("checker") == "lean":
        certify(root, rtl=True)
    seen, variants = set(), []
    for limit in limits:
        require(1 <= limit <= 6, "expected stage limit in 1..6")
        plan = g.schedule(limit, weighted, late)
        rtl, monitor = emit(g, top, plan, isolate)
        if rtl in seen:
            continue
        seen.add(rtl)
        d = root / f"s{limit}"
        d.mkdir()
        save(d / "plan.json", plan)
        (d / "pipe.v").write_text(rtl)
        (d / "monitor.vh").write_text(monitor)
        (d / "tb.v").write_text(testbench(g, top, plan["latency"]))
        prove(d)
        simulate(d)
        (d / "pipe.sha256").write_text(digest(d / "pipe.v") + "  pipe.v\n")
        variants.append(d.name)
    save(root / "variants.json", variants)
    return variants


def physical(d):
    proof = read(d / "proof.json")
    require(proof["result"] == "PROVED" and
            all(digest(d / k) == v for k, v in proof["sha256"].items()), "proof mismatch")
    require(digest(d / "mapped.v") == (d / "mapped.sha256").read_text().split()[0] and
            (d / "routed.spef").stat().st_size > 0, "missing physical evidence")
    simulate(d, gates=True)
    _, report = (d / "route.log").read_text().split("ROUTED_TIMING\n")

    def metric(key):
        found = re.findall("^" + key + r" (\S+)", report, re.M)
        require(len(found) == 1, "STA metric missing or repeated")
        return found[0]

    plan = read(d / "plan.json")
    mapped = (d / "mapped.v").read_text()

    def net(endpoint):
        match = re.search(r"\bDFF_X\d+\s+" + re.escape(endpoint) + r"\s+\(([^;]+)\);", mapped)
        if match:
            q = re.search(r"\.Q\(([^)]+)\)", match[1])
            if q:
                return q[1]
        return endpoint

    return dict(name=d.name, latency=plan["latency"], setup=float(metric("worst slack max")),
                hold=float(metric("worst slack min")), area=int(metric("Design area")),
                start=net(metric("Startpoint:")), end=net(metric("Endpoint:")),
                drc=(d / "drc.rpt").stat().st_size, rtl=digest(d / "pipe.v"),
                mapped=digest(d / "mapped.v"))


def select(rows, growth, latency):
    require(rows and math.isfinite(growth) and growth >= 0 and 2 <= latency <= 7, "invalid budgets")
    eligible = []
    for r in rows:
        r["reason"] = ("routing" if r["drc"] else "hold" if r["hold"] < 0 else
                       "setup" if r["setup"] < 0 else "latency" if r["latency"] > latency else
                       "area" if r["area"] > rows[0]["area"] * (1 + growth) else "eligible")
        if r["reason"] == "eligible":
            eligible.append(r)
    if not eligible:
        return None
    return min(eligible, key=lambda r: (-r["setup"], r["area"], r["latency"], r["name"]))["name"]


def continue_search(row, guard):
    return (row["setup"] < guard and row["end"] not in ("in_ready", "out_valid")
            and not row["end"].startswith("valid[")
            and not row["drc"] and row["hold"] >= 0)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("action", choices=("build", "next", "record"))
    p.add_argument("root", type=Path)
    p.add_argument("--mode", choices=("off", "auto", "sweep"), default="auto")
    p.add_argument("--weighted", type=int, choices=(0, 1), default=1)
    p.add_argument("--late", type=int, choices=(0, 1), default=0)
    p.add_argument("--isolate", type=int, choices=(0, 1), default=1)
    p.add_argument("--guard", type=float, default=0.20)
    p.add_argument("--growth", type=float, default=0.60)
    p.add_argument("--latency", type=int, default=5)
    args = p.parse_args()
    root = args.root.resolve()
    require(2 <= args.latency <= 7 and math.isfinite(args.guard) and args.guard >= 0, "invalid budget")
    if args.action == "build":
        limits = range(1, args.latency) if args.mode != "off" else [1]
        build(root, root.name, limits, bool(args.weighted), bool(args.late), bool(args.isolate))
        return
    variants = read(root / "variants.json")
    rows = []
    for v in variants:
        record = root / v / "physical.json"
        if not record.exists():
            if args.mode == "auto" and rows and not continue_search(rows[-1], args.guard):
                break
            if args.action == "next":
                print(f"{root.name}/{v}")
                return
            save(record, physical(record.parent))
            return
        rows.append(read(record))
    require(args.action == "next", "no pending candidate")
    winner = select(rows, args.growth, args.latency)
    save(root / "result.json", dict(selected=winner, growth=args.growth, latency=args.latency,
                                   mode=args.mode, guard=args.guard, candidates=rows))
    require(winner, "no timing-clean candidate within budget")
    rtl = root / winner / "pipe.v"
    row = next(r for r in rows if r["name"] == winner)
    require(digest(rtl) == row["rtl"], "selected RTL changed")
    (root / "selected.v").write_bytes(rtl.read_bytes())


if __name__ == "__main__":
    main()
