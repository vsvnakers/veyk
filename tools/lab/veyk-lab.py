"""Process adapters for the optional formal and hardware tools."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

BIN = Path(__file__).resolve().parent
MODEL = BIN / "veyk-model"
OPS = {"add": "+", "mul": "*", "sub": "-", "and": "&", "or": "|", "xor": "^",
       "lshr": ">>", "shl": "<<"}


def run(*cmd, cwd, log=None, timeout=60, env=None):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=env)
    if log:
        (cwd / log).write_text(p.stdout + p.stderr)
    if p.returncode:
        raise ValueError(f"{Path(cmd[0]).name} failed: {(p.stderr or p.stdout)[-1000:]}")
    return p.stdout


def write(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n")


def live_nodes(k):
    seen, todo = set(), [k["result"]]
    while todo:
        i = todo.pop()
        if i in seen:
            continue
        seen.add(i)
        n = k["nodes"][i]
        if n["op"] not in ("arg", "const"):
            todo.append(n["lhs"])
            if n["op"] != "cast":
                todo.append(n["rhs"])
    return sorted(seen)


def inputs(k):
    return [n["bits"] for n in k["nodes"][:k["args"]]]


def convert(term, src, dst):
    if src == dst:
        return term
    if src < dst:
        return f"((_ zero_extend {dst-src}) {term})"
    return f"((_ extract {dst-1} 0) {term})"


def expressions(k, prefix, narrow, operands=None):
    source = operands or prefix
    lines = []
    nodes = k["nodes"]
    for i in live_nodes(k):
        n = nodes[i]
        op, bits = n["op"], n["bits"]
        w = n["required"] if narrow else bits
        a, b = n["lhs"], n["rhs"]
        if op == "arg":
            term = f"x{i}"
        elif op == "const":
            term = f"(_ bv{n['value']} {bits})"
        elif op == "cast":
            term = convert(source + str(a), nodes[a]["bits"], bits)
        else:
            l = convert(source + str(a), bits, w)
            r = convert(source + str(b), bits, w)
            term = convert(f"(bv{op} {l} {r})", w, bits)
        lines.append(f"(define-fun {prefix}{i} () (_ BitVec {bits}) {term})")
    return lines


def check_values(out, left, right, narrow=False, stem="query"):
    if (left["name"] != right["name"] or inputs(left) != inputs(right) or
            left["nodes"][left["result"]]["bits"] != right["nodes"][right["result"]]["bits"]):
        raise ValueError("incompatible functions")
    lines = ["(set-logic QF_BV)"]
    lines += [f"(declare-const x{i} (_ BitVec {bits}))" for i, bits in enumerate(inputs(left))]
    lines += expressions(left, "a", False)
    if narrow:
        # Induct over topological order. At each node the operands have
        # already been shown equal, so both sides can use the original IDs.
        if left != right:
            raise ValueError("width proof requires identical topology")
        lines += expressions(right, "b", True, operands="a")
        bad = [f"(distinct a{i} b{i})" for i in live_nodes(left)]
        lines.append("(assert (or " + " ".join(bad) + "))")
    else:
        lines += expressions(right, "b", False)
        lines.append(f"(assert (distinct a{left['result']} b{right['result']}))")
    return prove(out, lines, stem)


def prove(out, lines, stem):
    query = out / (stem + ".smt2")
    check = "(check-sat)" if stem == "memory" else "(check-sat-using (then simplify bit-blast sat))"
    query.write_text("\n".join([*lines, check, ""]))
    log = "solver" if stem == "query" else stem
    answer = run("z3", "-T:30", query, cwd=out, log=log + ".txt").strip()
    if answer == "sat":
        query.write_text(query.read_text() + "(get-model)\n")
        run("z3", "-T:30", query, cwd=out, log="counterexample.txt")
        return "FAILED"
    return "PROVED" if answer == "unsat" else "UNKNOWN"


def ranges(out, k):
    lines = ["(set-logic QF_BV)"]
    lines += [f"(declare-const x{i} (_ BitVec {b}))" for i, b in enumerate(inputs(k))]
    lines += expressions(k, "v", False)
    bad = []
    for i in live_nodes(k):
        n = k["nodes"][i]
        bound = min(int(n["upper"]), (1 << n["required"]) - 1)
        if bound < (1 << n["bits"]) - 1:
            bad.append(f"(bvugt v{i} (_ bv{bound} {n['bits']}))")
    return prove(out, [*lines, "(assert (or false " + " ".join(bad) + "))"], "bounds")


def prefix_proof(out, record, report):
    # The matcher checks storage and absence of writes. Prove the arithmetic
    # schema for arbitrary immutable projections, seeds and query offsets.
    def bv(n):
        return f"(_ bv{n} 64)"
    width, length = bv(record["width"]), bv(record["factor"])
    stack = bv(record["stack_bytes"] // 4)
    lines = ["(set-logic QF_BV)"]
    lines += [f"(declare-const {x} (_ BitVec 32))" for x in ("seed", "p", "q", "s", "x", "data", "state")]
    lines += [f"(declare-const {x} (_ BitVec 64))" for x in ("j", "k")]
    lines += [f"(define-fun lo () (_ BitVec 64) (bvand ((_ zero_extend 32) state) {bv(record['offset_mask'])}))",
              f"(define-fun slot () (_ BitVec 64) (bvand ((_ zero_extend 32) data) {bv(record['slot_mask'])}))"]
    obligations = {
        "base": "(distinct seed (bvadd seed (bvsub p p)))",
        "step": """(and (= s (bvadd seed (bvsub q p)))
                     (distinct (bvadd s x) (bvadd seed (bvsub (bvadd q x) p))))""",
        "bounds": f"""(or (bvuge lo {stack}) (bvuge (bvadd lo {width}) {stack})
          (bvugt (bvadd lo {width}) {length})
          (and (bvult j {width}) (bvuge (bvadd lo j) {length}))
          (and (bvult k {length}) (or (bvuge k {bv(record['data_size'])})
             (bvuge (bvadd k (_ bv1 64)) {stack})
             (bvuge slot {bv(record['table_size'])}))))"""
    }
    report.update(scope="prefix schema under immutable, defined input memory",
                  match=record, obligations={})
    for name, expr in obligations.items():
        status = prove(out, [*lines, f"(assert {expr})"], name)
        report["obligations"][name] = status
        if status != "PROVED":
            return status
    # Writing P[k+1] extends the initialized prefix without clobbering
    # any P[j] already built, for arbitrary data and table contents.
    memory = ["(set-logic QF_AUFBV)", *lines[1:]]
    memory += [f"(declare-const {a} (Array (_ BitVec 64) (_ BitVec 32)))" for a in ("D", "T", "P")]
    memory += [f"(assert (and (bvult k {length}) (bvule j k) (= data (select D k))))",
               "(define-fun next () (_ BitVec 64) (bvadd k (_ bv1 64)))",
               "(define-fun sum () (_ BitVec 32) (bvadd (select P k) (select T slot)))",
               "(define-fun W () (Array (_ BitVec 64) (_ BitVec 32)) (store P next sum))",
               """(assert (or (distinct (select W j) (select P j))
                            (distinct (bvsub (select W next) (select W k)) (select T slot))))"""]
    status = prove(out, memory, "memory")
    report["obligations"]["memory"] = status
    return "CONDITIONAL" if status == "PROVED" else status


def verify(args, out, report):
    before = out / "before.ll"
    after = out / "candidate.ll"
    shutil.copyfile(args.source, before)
    if args.against:
        shutil.copyfile(args.against, after)
    else:
        plugin = BIN / "VeykPasses.so"
        if not plugin.is_file():
            plugin = BIN.parent / "lib/veyk/VeykPasses.so"
        run("opt-18", "-load-pass-plugin", plugin, "-verify-each",
            "-passes=veyk-" + args.rule, "-S", "before.ll", "-o", "candidate.ll", cwd=out,
            log="pass.txt", env={**os.environ, "VEYK_REPORT": "1", "VEYK_PIPELINE": ""})
        if args.rule == "prefix":
            records = [json.loads(line[9:]) for line in (out / "pass.txt").read_text().splitlines()
                       if line.startswith("veyk-opt ")]
            matches = [r for r in records if r["pass"] == "prefix" and r["changed"]]
            if len(matches) != 1:
                raise ValueError("expected one matched prefix reduction")
            return prefix_proof(out, matches[0], report)
    a, b = [json.loads(run(MODEL, "ir", p, cwd=out)) for p in (before, after)]
    report.update(function=a["name"], scope="one pure scalar function", rule=args.rule)
    report["bitvectors"] = check_values(out, a, b)
    if report["bitvectors"] != "PROVED":
        return report["bitvectors"]
    text = run("alive-tv", "before.ll", "candidate.ll", cwd=out, log="alive.txt")
    ok = re.search(r"Summary:\s+1 correct transformations\s+0 incorrect transformations"
                   r"\s+0 failed-to-prove transformations\s+0 Alive2 errors\s*\Z", text)
    report["refinement"] = "PROVED" if ok else "UNKNOWN"
    if not ok:
        return "UNKNOWN"
    shutil.copyfile(after, out / "verified.ll")
    return "PROVED"


def dslx(k, narrow):
    args = ", ".join(f"v{i}: u{b}" for i, b in enumerate(inputs(k)))
    nodes, result = k["nodes"], k["result"]
    lines = [f"pub fn {k['name']}({args}) -> u{nodes[result]['bits']} {{"]
    for i in live_nodes(k):
        n = nodes[i]
        op, bits = n["op"], n["bits"]
        w = n["required"] if narrow else bits
        a, b = n["lhs"], n["rhs"]
        if op == "arg":
            continue
        if op == "const":
            term = f"u{bits}:{n['value']}"
        elif op == "cast":
            term = f"v{a} as u{bits}"
        elif w != bits:
            term = f"((v{a} as u{w}) {OPS[op]} (v{b} as u{w})) as u{bits}"
        else:
            term = f"v{a} {OPS[op]} v{b}"
        lines.append(f"  let v{i} = {term};  // source line {n['line']}")
    return "\n".join([*lines, f"  v{result}", "}", ""])


def pipeline(out, k, stages):
    """Wrap the pinned XLS register banks in a single synchronous enable."""
    top = k["name"]
    rtl = run("codegen_main", "--generator=pipeline", f"--pipeline_stages={stages}",
              "--delay_model=asap7", "--use_system_verilog=false", "--module_name=veyk_data",
              "--output_signature_path=signature.textproto", "opt.ir", cwd=out)
    (out / "pipeline.v").write_text(rtl)
    sig = (out / "signature.textproto").read_text()
    match = re.search(r"pipeline \{\s+latency: (\d+)\s+initiation_interval: 1\s+\}", sig)
    if not match or top == "veyk_data":
        raise ValueError("unsupported XLS pipeline signature or reserved top")
    latency = int(match[1])
    width = k["nodes"][k["result"]]["bits"]
    ports = [f"  input wire [{b-1}:0] v{i}," for i, b in enumerate(inputs(k))]
    expected = "\n".join(["module veyk_data(", "  input wire clk,", *ports,
                          f"  output wire [{width-1}:0] out", ");"])
    # Fail closed on new shapes, including conditional or asynchronous banks.
    bank = r"  always @ \(posedge clk\) begin\n((?:    \w+ <= \w+;\n)+)  end"
    banks = re.findall(bank, rtl)
    if (not rtl.startswith(expected) or not 1 <= latency <= 7 or len(banks) != latency
            or len(re.findall(r"\b(?:always\w*|initial)\b", rtl)) != latency):
        raise ValueError("unexpected XLS port or register shape")
    regs = re.findall(r"^    (\w+) <= (\w+);$", rtl, re.M)
    rtl = rtl.replace("  input wire clk,", "  input wire clk, advance,", 1)
    rtl = re.sub(bank, r"  always @ (posedge clk) if (advance) begin\n\1  end", rtl)
    hold = "\n".join(f"      assert({r} == $past({r}));" for r, _ in regs)
    load = "\n".join(f"      assert({r} == $past({v}));" for r, v in regs)
    checks = f"""`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    if (seen && !$past(advance)) begin
{hold}
    end else if (seen) begin
{load}
    end
  end
`endif
"""
    rtl = rtl.replace("endmodule", checks + "endmodule")
    connections = ", ".join(f".v{i}(v{i})" for i in range(k["args"]))
    header = "\n".join(ports)
    rtl += f"""
module {top}(
  input wire clk, rst, in_valid, out_ready,
{header}
  output wire in_ready, out_valid,
  output wire [{width-1}:0] out
);
  reg [{latency-1}:0] valid;
  assign out_valid = !rst && valid[{latency-1}];
  assign in_ready = !rst && (!out_valid || out_ready);
  always @(posedge clk) begin
    if (rst) valid <= 0;
    else if (in_ready) valid <= (valid << 1) | in_valid;
  end
  veyk_data data(.clk(clk), .advance(in_ready), {connections}, .out(out));
`ifdef FORMAL
  reg seen = 0;
  always @(posedge clk) begin
    seen <= 1;
    assert(out_valid == (!rst && valid[{latency-1}]));
    assert(in_ready == (!rst && (!valid[{latency-1}] || out_ready)));
    if (seen) begin
      if ($past(rst)) assert(valid == 0);
      else if ($past(out_valid && !out_ready)) begin
        assert(valid == $past(valid));
        assert(out == $past(out));
      end else begin
        assert(valid == (($past(valid) << 1) | $past(in_valid)));
      end
    end
  end
`endif
endmodule
"""
    (out / "kernel.v").write_text(rtl)
    write(out / "xls.json", dict(raw_to_optimized="PROVED", rtl="GENERATED", top=top,
                                 stages=stages, latency=latency, ii=1, registers=len(regs)))


def xls(out, stages=None):
    if stages is None:
        plan = json.loads((out / "report.json").read_text())
        if plan["status"] != "GENERATED":
            raise ValueError("source lab checks incomplete")
        stages = plan.get("stages", 0)
    k = json.loads((out / "kernel.json").read_text())
    top = k["name"]
    if not re.fullmatch("[a-zA-Z_][a-zA-Z_0-9]*", top):
        raise ValueError("invalid module name")
    xls_ir(out, top)
    text = run("check_ir_equivalence_main", "raw.ir", "opt.ir", cwd=out, log="xls-check.txt")
    if text.strip() != "Verified equivalent":
        raise ValueError("XLS equivalence not established")
    if stages:
        pipeline(out, k, stages)
        return
    xls_comb(out, top)


def xls_ir(out, top):
    raw = run("ir_converter_main", "--top=" + top, "kernel.x", cwd=out)
    (out / "raw.ir").write_text(raw)
    (out / "opt.ir").write_text(run("opt_main", "raw.ir", cwd=out))


def xls_comb(out, top):
    rtl = run("codegen_main", "--generator=combinational", "--use_system_verilog=false",
              "--module_name=" + top, "--output_signature_path=signature.textproto", "opt.ir", cwd=out)
    if not rtl.strip():
        raise ValueError("empty RTL")
    (out / "kernel.v").write_text(rtl)
    write(out / "xls.json", dict(raw_to_optimized="PROVED", rtl="GENERATED", top=top))


def signed_dslx(k, narrow):
    if k["inputs"] != [8, 8, 16] or k["sum"] != ["+", ["*", 0, 1], 2] or k["promoted"] != 32:
        raise ValueError("unsupported signed input")
    name, expr = k["name"], k["expr"]
    flag = k["return"] == "bool"
    short = not flag and expr == ["z"]
    bits = (16 if short else 17) if narrow else 32

    def lower(e):
        op = e[0]
        if op == "int":
            return f"s{bits}:{e[1]}"
        if op == "z":
            return "z"
        if op == "if":
            return f"(if {lower(e[1])} {{ {lower(e[2])} }} else {{ {lower(e[3])} }})"
        if op not in ("||", "<", ">"):
            raise ValueError("unsupported signed expression")
        return f"({lower(e[1])} {op} {lower(e[2])})"

    result = "bool" if flag else "s16"
    body = f"(v0 as s{bits}) * (v1 as s{bits}) + (v2 as s{bits})"
    if bits != 16:
        body = f"let z = {body}; " + lower(expr) + ("" if flag else " as s16")
    return f"pub fn {name}(v0: s8, v1: s8, v2: s16) -> {result} {{ {body} }}\n"


def cross(args, out, report):
    if len(args.modules) < 2 or len(set(p.resolve() for p in args.modules)) != len(args.modules):
        raise ValueError("expected distinct LLVM modules")
    plugin = BIN / "VeykPasses.so"
    if not plugin.exists():
        plugin = BIN.parent / "lib/veyk/VeykPasses.so"
    opt = ["opt-18", "-load-pass-plugin", plugin, "-verify-each"]
    env = {k: v for k, v in os.environ.items() if not k.startswith("VEYK_")}
    policies = [p for p in ("edge-inline", "edge-layout", "context-inline",
                            "context-specialize") if getattr(args, p.replace("-", "_")) == "on"]
    if args.context_record == "on":
        if args.edge_record == "on":
            raise ValueError("choose one recording mode")
        args.edge_record = "on"
    if bool(args.edge_profile) != bool(policies) or (policies and args.edge_record == "on"):
        raise ValueError("use a profile only with cross-module consumers")
    units = []
    for i, path in enumerate(args.modules):
        name = f"unit{i}.bc"
        run(*opt, "-passes=veyk-origin", path.resolve(), "-o", name, cwd=out,
            env={**env, "VEYK_UNIT": str(i)})
        units.append(name)
    run("llvm-link-18", *units, "-o", "linked.bc", cwd=out, env=env)
    if args.context_record == "on":
        policies.append("context-record")
    if args.edge_cost == "on":
        if "edge-inline" not in policies:
            raise ValueError("edge cost needs cross-module inlining")
        policies.append("edge-cost")
    if args.edge_record == "on":
        policies.append("edge-record")
    if args.edge_profile:
        env["VEYK_EDGE_PROFILE"] = str(args.edge_profile.resolve())
    if policies:
        env.update(VEYK_PIPELINE=",".join(["cross", *policies]), VEYK_REPORT="1")
        run(*opt, "-passes=veyk-cross", "linked.bc", "-o", "result.bc", cwd=out,
            env=env, log="passes.log")
    else:
        shutil.copyfile(out / "linked.bc", out / "result.bc")
    run("clang-18", "-O2", "-Xclang", "-disable-llvm-passes", "-c", "result.bc",
        "-o", "result.o", cwd=out, env=env)
    report.update(units=len(units), policies=policies)
    return "GENERATED"


def signed_graph(k, narrow):
    widths = list(k["inputs"])
    bounds = [(-(1 << (w-1)), (1 << (w-1))-1) for w in widths]
    args = ", ".join(f"v{i}: s{w}" for i, w in enumerate(widths))
    contract = k.get("contract", "wrap")
    if contract not in ("wrap", "sat", "flag"):
        raise ValueError("unknown result contract")
    output = "bool" if contract == "flag" else "s16"
    lines = [f"pub fn {k['name']}({args}) -> {output} {{"]
    for node in k["nodes"]:
        op = node[0]
        if op == "const":
            lo = hi = node[1]
        else:
            a, b = node[1:]
            values = [{"+": u+v, "-": u-v, "*": u*v}[op] for u in bounds[a] for v in bounds[b]]
            lo, hi = min(values), max(values)
        if lo < -(1 << 31) or hi >= 1 << 31:
            raise ValueError("possible signed int overflow")
        bits = next(w for w in range(2, 33) if -(1 << (w-1)) <= lo and hi < 1 << (w-1)) if narrow else 32
        rhs = f"s{bits}:{lo}" if op == "const" else f"(v{a} as s{bits}) {op} (v{b} as s{bits})"
        lines.append(f"  let v{len(widths)} = {rhs};")
        widths.append(bits)
        bounds.append((lo, hi))
    k.update(bounds=bounds, widths=widths)
    index = k["result"]
    value = f"v{index} as s16"
    if contract != "wrap":
        w = max(17, widths[index])
        lines.append(f"  let z = v{index} as s{w};")
        lo, hi = f"s{w}:-32768", f"s{w}:32767"
        value = (f"(z < {lo}) || (z > {hi})" if contract == "flag" else
                 f"(if z < {lo} {{ {lo} }} else {{ if z > {hi} {{ {hi} }} else {{ z }} }}) as s16")
    return "\n".join([*lines, "  " + value, "}", ""])


def hls(args, out, report):
    if args.signed_graph:
        if args.tree or args.stages or args.signed_mac:
            raise ValueError("choose only signed graph lowering")
        k = json.loads(run(MODEL, "dag", args.source.resolve(), args.top, cwd=out))
        (out / "kernel.x").write_text(signed_graph(k, args.narrow))
        write(out / "kernel.json", k)
        report.update(top=k["name"], narrow=args.narrow, scope="signed arithmetic DAG")
        if args.emit == "verilog":
            xls(out, stages=0)
        return "GENERATED"
    if args.signed_mac:
        if args.tree or args.stages:
            raise ValueError("signed MAC expects a combinational kernel")
        k = json.loads(run(MODEL, "signed", args.source.resolve(), args.top, cwd=out))
        write(out / "kernel.json", k)
        (out / "kernel.x").write_text(signed_dslx(k, args.narrow))
        report.update(top=k["name"], narrow=args.narrow, scope="signed MAC translation")
        if args.emit == "verilog":
            xls(out, stages=0)
        return "GENERATED"
    k = json.loads(run(MODEL, "cpp", args.source.resolve(), args.top, cwd=out))
    report.update(tree=args.tree, stages=args.stages)
    if args.tree:
        original = k
        k = json.loads(run(MODEL, "cpp", args.source.resolve(), args.top, "tree", cwd=out))
        write(out / "original.json", original)
        report["tree_equivalence"] = check_values(out, original, k, stem="tree")
        if report["tree_equivalence"] != "PROVED":
            return report["tree_equivalence"]
    write(out / "kernel.json", k)
    report.update(top=k["name"], narrow=args.narrow, scope="kernel bit-vector output")
    if args.narrow:
        report["ranges"] = ranges(out, k)
        if report["ranges"] != "PROVED":
            return report["ranges"]
        report["width_equivalence"] = check_values(out, k, k, True)
        if report["width_equivalence"] != "PROVED":
            return report["width_equivalence"]
    (out / "kernel.x").write_text(dslx(k, args.narrow))
    if args.emit == "verilog":
        xls(out, args.stages)
    return "GENERATED"


def main():
    parser = argparse.ArgumentParser()
    subs = parser.add_subparsers(dest="action", required=True)
    c = subs.add_parser("cross")
    c.add_argument("modules", nargs="+", type=Path)
    c.add_argument("--out", required=True, type=Path)
    c.add_argument("--edge-profile", type=Path)
    for flag in ("record", "inline", "specialize"):
        c.add_argument("--context-" + flag, choices=["on", "off"], default="off")
    for flag in ("record", "inline", "layout", "cost"):
        c.add_argument("--edge-" + flag, choices=["on", "off"], default="off")
    v = subs.add_parser("verify")
    group = v.add_mutually_exclusive_group(required=True)
    group.add_argument("--against", type=Path)
    group.add_argument("--pass", dest="rule", choices=["algebra", "fold", "cse", "dce", "prefix"])
    h = subs.add_parser("hls")
    h.add_argument("--top", required=True)
    h.add_argument("--emit", choices=["dslx", "verilog"], default="verilog")
    h.add_argument("--signed-graph", action="store_true")
    h.add_argument("--signed-mac", action="store_true")
    h.add_argument("--tree", action="store_true")
    h.add_argument("--stages", type=int, choices=range(7), default=0)
    h.add_argument("--narrow", action="store_true")
    for sub in (v, h):
        sub.add_argument("source", type=Path)
        sub.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    out = args.out.resolve()
    if out.exists():
        parser.error("choose a new output directory")
    out.mkdir(parents=True)
    report = {"action": args.action, "status": "UNKNOWN"}
    try:
        report["status"] = {"verify": verify, "hls": hls, "cross": cross}[args.action](args, out, report)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        print(str(exc), file=sys.stderr)
    write(out / "report.json", report)
    print(json.dumps(report))
    return 0 if report["status"] in ("PROVED", "GENERATED", "CONDITIONAL") else 1


if __name__ == "__main__":
    sys.exit(main())
