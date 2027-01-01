"""Signed C++ DAG range and bit-vector certificates, plus a separate RTL miter."""
from pathlib import Path
import subprocess

from certificate import parse
from flow import digest, read, require, save, yosys


def ranges(k, args):
    inputs = k["inputs"]
    require(1 <= len(inputs) <= 8 and all(w in (8, 16) for w in inputs), "bad inputs")
    n = len(inputs) + len(k["nodes"])
    require(len(k["bounds"]) == len(k["widths"]) == n and 0 <= k["result"] < n, "bad DAG")
    body, proof, claims = [], [], []
    for i, (w, (a, b)) in enumerate(zip(k["widths"], k["bounds"])):
        require(type(w) is int and 2 <= w <= 32 and type(a) is int and type(b) is int and
                -(1 << (w-1)) <= a <= b < 1 << (w-1), "unsafe signed width")
        if i < len(inputs):
            require(w == inputs[i], "bad input width")
            val = f"v{i}.toInt"
            tactic = (f"by\n    have l := BitVec.le_toInt v{i}\n"
                      f"    have h := BitVec.toInt_lt (x := v{i})\n    omega")
        else:
            op, *p = k["nodes"][i-len(inputs)]
            if op == "const":
                require(len(p) == 1 and type(p[0]) is int and 0 <= p[0] < 2**31, "bad constant")
                val = str(p[0])
                tactic = "by decide"
            else:
                require(op in ("+", "-", "*") and len(p) == 2 and
                        all(type(x) is int and 0 <= x < i for x in p), "invalid dependency")
                x, y = p
                val = f"x{x} {op} x{y}"
                tactic = (f"productBounds h{x} h{y}" + " (by decide)"*4 if op == "*" else "by omega")
        body.append(f"  let x{i} : Int := {val}")
        claim = f"({a} ≤ x{i} ∧ x{i} ≤ {b})"
        claims.append(claim)
        proof.append(f"  have h{i} : {claim} := {tactic}")
    result = "h0" if n == 1 else "⟨" + ", ".join("h"+str(i) for i in range(n)) + "⟩"
    return "\n".join([f"theorem ranges {args} :", *body, "  " + " ∧\n  ".join(claims) + " := by",
                      *body, *proof, "  exact " + result])


def output_width(k):
    require(k.get("contract", "wrap") in ("wrap", "sat", "flag"), "unknown result contract")
    return 1 if k.get("contract") == "flag" else 16


def source(k):
    names = [f"v{i}" for i in range(len(k["inputs"]))]
    terms = []
    for op, *p in k["nodes"]:
        t = (f"BitVec.ofNat 32 {p[0]}" if op == "const" else
             f"({names[p[0]]}.signExtend 32) {op} ({names[p[1]]}.signExtend 32)")
        name = f"x{len(names)}"
        terms.append(f"  let {name} := {t}")
        names.append(name)
    value = names[k["result"]]
    if k.get("contract") in ("sat", "flag"):
        rule = "overflow16" if k["contract"] == "flag" else "clamp16"
        terms.append(f"  {rule} ({value}.signExtend 32)")
    else:
        terms.append(f"  {value}.signExtend 16")
    return "\n".join(terms)


def translate(k, ir):
    sig, nodes = parse(ir, signed=True, predicates=True)
    require(sig == ("__kernel__" + k["name"], k["inputs"], output_width(k)), "wrong signature")
    names = {f"v{i}": f"v{i}" for i in range(len(k["inputs"]))}
    terms = []
    for i, (key, w, op, p) in enumerate(nodes):
        if op == "literal":
            t = f"BitVec.ofNat {w} {p[0]}"
        elif op == "bit_slice":
            t = f"{names[p[0]]}.extractLsb' {p[1]} {w}"
        elif op == "sign_ext":
            t = f"{names[p[0]]}.signExtend {w}"
        elif op == "concat":
            t = f"{names[p[0]]} ++ {names[p[1]]}"
        elif op in ("slt", "sgt"):
            a, b = (names[x] for x in (p if op == "slt" else reversed(p)))
            t = f"if {a}.slt {b} then 1#1 else 0#1"
        elif op == "or":
            t = f"{names[p[0]]} ||| {names[p[1]]}"
        elif op == "sel":
            t = f"if {names[p[0]]} == 1#1 then {names[p[2]]} else {names[p[1]]}"
        else:
            require(op in ("smul", "add", "sub", "umul"), "unsupported arithmetic op")
            symbol = {"smul": "*", "umul": "*", "add": "+", "sub": "-"}[op]
            ext = "zeroExtend" if op == "umul" else "signExtend"
            t = f"({names[p[0]]}.{ext} {w}) {symbol} ({names[p[1]]}.{ext} {w})"
        names[key] = f"n{i}"
        terms.append(f"  let n{i} : BitVec {w} := {t}")
    return "\n".join([*terms, "  " + names[nodes[-1][0]]])


def generate(k, raw, opt):
    args = " ".join(f"(v{i} : BitVec {w})" for i, w in enumerate(k["inputs"]))
    app = " ".join(f"v{i}" for i in range(len(k["inputs"])))
    proof = Path(__file__).with_name("Bounds.lean").read_text() + "\n" + ranges(k, args) + "\n"
    unfold = ""
    if k.get("contract") in ("sat", "flag"):
        proof += Path(__file__).with_name("Bounded.lean").read_text() + "\n"
        unfold = " overflow16" if k["contract"] == "flag" else " clamp16"
    for name, text in (("cpp", source(k)), ("rawIR", translate(k, raw)), ("optIR", translate(k, opt))):
        proof += f"\ndef {name} {args} : BitVec {output_width(k)} :=\n{text}\n"
    return proof + f"""
theorem equivalent {args} :
    cpp {app} = rawIR {app} ∧ cpp {app} = optIR {app} := by
  unfold cpp rawIR optIR{unfold}
  constructor <;> bv_decide (config := {{timeout := 30}})

#print axioms ranges
#print axioms equivalent
"""


def miter(k, ir):
    # Compare actual codegen against a second lowering of the proved optimized
    # bit-vector graph. Keep the node widths explicit for the SAT solver.
    sig, nodes = parse(ir, signed=True, predicates=True)
    require(sig == ("__kernel__" + k["name"], k["inputs"], output_width(k)), "wrong signature")
    inputs = [f"input [{w-1}:0] v{i}" for i, w in enumerate(k["inputs"])]
    lines = ["module check(" + ", ".join(inputs) + ", output bad);"]
    names = {f"v{i}": f"v{i}" for i in range(len(inputs))}
    for i, (key, w, op, p) in enumerate(nodes):
        if op == "literal":
            val = f"{w}'d{p[0]}"
        elif op == "bit_slice":
            val = f"{names[p[0]]}[{p[1]} +: {w}]"
        elif op == "sign_ext":
            val = f"$signed({names[p[0]]})"
        elif op == "concat":
            val = "{" + names[p[0]] + ", " + names[p[1]] + "}"
        elif op in ("slt", "sgt"):
            cmp = "<" if op == "slt" else ">"
            val = f"$signed({names[p[0]]}) {cmp} $signed({names[p[1]]})"
        elif op == "or":
            val = f"{names[p[0]]} | {names[p[1]]}"
        elif op == "sel":
            val = f"{names[p[0]]} ? {names[p[2]]} : {names[p[1]]}"
        else:
            sym = {"smul": "*", "umul": "*", "add": "+", "sub": "-"}[op]
            a, b = (names[x] for x in p)
            val = f"$signed({a}) * $signed({b})" if op == "smul" else f"{a} {sym} {b}"
        names[key] = f"n{i}"
        lines.append(f"  wire [{w-1}:0] n{i} = {val};")
    ports = ", ".join(f".v{i}(v{i})" for i in range(len(inputs)))
    lines += [f"  wire [{output_width(k)-1}:0] actual;", f"  {k['name']} dut({ports}, .out(actual));",
              f"  assign bad = actual != {names[nodes[-1][0]]};", "endmodule"]
    return "\n".join(lines) + "\n"


def certify(root):
    stamp = root / "dag.json"
    stamp.unlink(missing_ok=True)
    k = read(root / "kernel.json")
    text = generate(k, (root / "raw.ir").read_text(), (root / "opt.ir").read_text())
    (root / "Dag.lean").write_text(text)
    p = subprocess.run(["lean", "-DwarningAsError=true", "Dag.lean"], cwd=root, timeout=120,
                       capture_output=True, text=True)
    (root / "lean.log").write_text(p.stdout + p.stderr)
    require(p.returncode == 0 and p.stdout.splitlines() == [
        *(["'bounded' depends on axioms: [propext, Classical.choice, Lean.ofReduceBool, Quot.sound]"]
          if k.get("contract") in ("sat", "flag") else []),
        "'ranges' depends on axioms: [propext, Classical.choice, Quot.sound]",
        "'equivalent' depends on axioms: [propext, Classical.choice, Lean.ofReduceBool, Quot.sound]"],
        "Lean rejected DAG")
    (root / "check.v").write_text(miter(k, (root / "opt.ir").read_text()))
    yosys(root, "read_verilog kernel.v check.v; prep -top check -flatten; opt; "
          "sat -verify -prove bad 0 -show-inputs", "sat.log")
    files = ("source.cpp", "kernel.json", "kernel.x", "raw.ir", "opt.ir", "kernel.v",
             "Dag.lean", "check.v")
    save(stamp, dict(result="PROVED", sha256={f: digest(root / f) for f in files}))
    print(root, "PROVED", flush=True)


if __name__ == "__main__":
    import sys
    certify(Path(sys.argv[1]))
