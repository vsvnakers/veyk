"""Prove initialization and universal one-step preservation over actual RTL."""
from hashlib import sha256
import json
import re
import subprocess

from schedule import require


def digest(p):
    return sha256(p.read_bytes()).hexdigest()


def save(p, obj):
    p.write_text(json.dumps(obj, indent=2) + "\n")


def yosys(d, commands, log):
    with (d / log).open("w") as f:
        subprocess.run(["yosys", "-p", commands], cwd=d, stdout=f, stderr=subprocess.STDOUT,
                       check=True, timeout=120)
    return (d / log).read_text()


def prove(d):
    stamp = d / "proof.json"
    stamp.unlink(missing_ok=True)
    design = (d / "pipe.v").read_text()
    require(design.endswith("endmodule\n") and design.count("endmodule") == 1, "unexpected module")
    (d / "check.v").write_text(design.removesuffix("endmodule\n") +
                               (d / "monitor.vh").read_text() + "endmodule\n")
    yosys(d, "read_verilog ../kernel.v check.v; hierarchy -check -top veyk_pipe; "
          "proc; flatten; opt_clean; check -assert; write_smt2 -stdt -wires actual.smt2", "extract.log")
    actual = (d / "actual.smt2").read_text()
    bits = json.loads((d / "plan.json").read_text())["latency"]
    files = ["../kernel.v", "pipe.v", "monitor.vh", "plan.json", "actual.smt2"]
    for name in ("base", "step"):
        prefix, cases = obligations(actual, bits, name)
        query = d / (name + ".smt2")
        query.write_text(prefix + "".join("(push)\n" + c + CHECK + "(pop)\n" for c in cases))
        response = solve(query.read_text())
        (d / (name + ".answers")).write_text(response)
        answers = response.splitlines()
        if len(answers) != len(cases) or not set(answers) <= {"sat", "unsat"}:
            # Never infer success from a partial batch. Recheck every partition
            # in a fresh process and retain the initial response for diagnosis.
            require("sat" not in answers, "counterexample in incomplete batch")
            answers = [solve(prefix + c + CHECK).strip() for c in cases]
            (d / (name + ".retry")).write_text("\n".join(answers) + "\n")
            require(set(answers) <= {"sat", "unsat"}, "incomplete proof")
        if "sat" in answers:
            witness = prefix + cases[answers.index("sat")] + CHECK + "(get-model)\n"
            (d / (name + ".model")).write_text(solve(witness))
            raise Counterexample(name)
        files.append(query.name)
    save(stamp, dict(result="PROVED", method="induction after synchronous reset",
                     obligations=1 + len(cases), sha256={p: digest(d / p) for p in files}))


CHECK = "(check-sat-using (then simplify solve-eqs simplify qfbv))\n"


def obligations(actual, bits, name):
    # Construct two completely unconstrained states from the scalar fields
    # of Yosys' datatype. solve-eqs can then substitute the transition.
    require(2 <= bits <= 7, "induction supports 2..7 slots")
    fields = re.findall(r"^  \(\|[^|]+\| (Bool|\(_ BitVec \d+\))\)", actual, re.M)
    require(fields and "(declare-datatype |veyk_pipe_s|" in actual, "unexpected SMT format")
    text = actual
    for x in ("s", "t"):
        text += "".join(f"(declare-const {x}{i} {w})\n" for i, w in enumerate(fields))
        args = " ".join(f"{x}{i}" for i in range(len(fields)))
        text += f"(define-fun {x} () |veyk_pipe_s| (|veyk_pipe_mk| {args}))\n"
    text += "(assert (|veyk_pipe_t| s t))\n"
    if name == "base":
        return text + "(assert (|veyk_pipe_n rst| s))\n(assert (not (|veyk_pipe_n good| t)))\n", [""]
    text += ("(assert (|veyk_pipe_n invariant| s))\n"
             "(assert (not (and (|veyk_pipe_n good| s) (|veyk_pipe_n good| t))))\n")
    # Exhaustively partition the induction step. No restrictions on data,
    # reset, in_valid, out_ready or the number of cycles between advances.
    cases = [f"(assert (= (|veyk_pipe_n occupied| s) (_ bv{i} {bits})))\n"
             f"(assert (= (|veyk_pipe_n accept| s) {accept}))\n"
             for i in range(1 << bits) for accept in ("true", "false")]
    return text, cases


def solve(text):
    p = subprocess.run(["z3", "-in"], input=text, capture_output=True, text=True, timeout=90, check=True)
    return p.stdout


class Counterexample(Exception):
    pass
