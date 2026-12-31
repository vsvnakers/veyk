"""Process adapters for the optional formal and hardware tools."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

BIN = Path(__file__).resolve().parent
MODEL = BIN / "veyk-model"
OPS = {"add": "+", "mul": "*", "sub": "-", "and": "&", "or": "|", "xor": "^",
       "lshr": ">>", "shl": "<<"}


def run(*cmd, cwd, log=None, timeout=60):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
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


def expressions(k, prefix, narrow):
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
            term = convert(prefix + str(a), nodes[a]["bits"], bits)
        else:
            l = convert(prefix + str(a), bits, w)
            r = convert(prefix + str(b), bits, w)
            term = convert(f"(bv{op} {l} {r})", w, bits)
        lines.append(f"(define-fun {prefix}{i} () (_ BitVec {bits}) {term})")
    return lines


def check_values(out, left, right, narrow=False):
    if (left["name"] != right["name"] or inputs(left) != inputs(right) or
            left["nodes"][left["result"]]["bits"] != right["nodes"][right["result"]]["bits"]):
        raise ValueError("incompatible functions")
    lines = ["(set-logic QF_BV)"]
    lines += [f"(declare-const x{i} (_ BitVec {bits}))" for i, bits in enumerate(inputs(left))]
    lines += expressions(left, "a", False) + expressions(right, "b", narrow)
    lines += [f"(assert (distinct a{left['result']} b{right['result']}))", "(check-sat-using (then simplify bit-blast sat))"]
    query = out / "query.smt2"
    query.write_text("\n".join(lines) + "\n")
    answer = run("z3", "-T:30", query, cwd=out, log="solver.txt").strip()
    if answer == "sat":
        query.write_text(query.read_text() + "(get-model)\n")
        run("z3", "-T:30", query, cwd=out, log="counterexample.txt")
        return "FAILED"
    return "PROVED" if answer == "unsat" else "UNKNOWN"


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
            "-passes=veyk-" + args.rule, "-S", "before.ll", "-o", "candidate.ll", cwd=out)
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


def xls(out):
    k = json.loads((out / "kernel.json").read_text())
    top = k["name"]
    if not re.fullmatch("[a-zA-Z_][a-zA-Z_0-9]*", top):
        raise ValueError("invalid module name")
    raw = run("ir_converter_main", "--top=" + top, "kernel.x", cwd=out)
    (out / "raw.ir").write_text(raw)
    (out / "opt.ir").write_text(run("opt_main", "raw.ir", cwd=out))
    text = run("check_ir_equivalence_main", "raw.ir", "opt.ir", cwd=out, log="xls-check.txt")
    if text.strip() != "Verified equivalent":
        raise ValueError("XLS equivalence not established")
    rtl = run("codegen_main", "--generator=combinational", "--use_system_verilog=false",
              "--module_name=" + top, "--output_signature_path=signature.textproto", "opt.ir", cwd=out)
    if not rtl.strip():
        raise ValueError("empty RTL")
    (out / "kernel.v").write_text(rtl)
    write(out / "xls.json", dict(raw_to_optimized="PROVED", rtl="GENERATED", top=top))


def hls(args, out, report):
    k = json.loads(run(MODEL, "cpp", args.source.resolve(), args.top, cwd=out))
    write(out / "kernel.json", k)
    report.update(top=k["name"], narrow=args.narrow, scope="kernel bit-vector output")
    if args.narrow:
        report["width_equivalence"] = check_values(out, k, k, True)
        if report["width_equivalence"] != "PROVED":
            return report["width_equivalence"]
    (out / "kernel.x").write_text(dslx(k, args.narrow))
    if args.emit == "verilog":
        xls(out)
    return "GENERATED"


def main():
    parser = argparse.ArgumentParser()
    subs = parser.add_subparsers(dest="action", required=True)
    v = subs.add_parser("verify")
    group = v.add_mutually_exclusive_group(required=True)
    group.add_argument("--against", type=Path)
    group.add_argument("--pass", dest="rule", choices=["algebra", "fold", "cse", "dce"])
    h = subs.add_parser("hls")
    h.add_argument("--top", required=True)
    h.add_argument("--emit", choices=["dslx", "verilog"], default="verilog")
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
        report["status"] = (verify if args.action == "verify" else hls)(args, out, report)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        print(str(exc), file=sys.stderr)
    write(out / "report.json", report)
    print(json.dumps(report))
    return 0 if report["status"] in ("PROVED", "GENERATED") else 1


if __name__ == "__main__":
    sys.exit(main())
