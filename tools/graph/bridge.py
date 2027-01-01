"""F9: independent interpretations of Clang's signed MAC tree and XLS IR."""
import argparse
from pathlib import Path
import subprocess

from certificate import parse
from flow import require, read, save, digest, yosys
from mac import ARGS, HERE

MODES = {"mac": "wrap", "saturate": "sat", "overflowed": "flag"}


def cpp(k):
    require(k["inputs"] == [8, 8, 16] and k["sum"] == ["+", ["*", 0, 1], 2] and
            k["promoted"] == 32, "unsupported input arithmetic")

    def term(e):
        op = e[0]
        if op == "z":
            return "z"
        if op == "int":
            require(type(e[1]) is int and -32768 <= e[1] <= 32768, "invalid constant")
            return f"({e[1]} : Int)"
        if op == "if":
            return f"(if {term(e[1])} then {term(e[2])} else {term(e[3])})"
        symbol = {"<": "<", ">": ">", "||": "∨"}[op]
        return f"({term(e[1])} {symbol} {term(e[2])})"

    value = term(k["expr"])
    if k["return"] == "short":
        value = f"Int.bmod {value} 65536"
    return "let z := v0.toInt * v1.toInt + v2.toInt\n  " + value


def xls(text, top, output):
    (name, args, bits), nodes = parse(text, signed=True, predicates=True)
    require((name, args, bits) == ("__kernel__" + top, [8, 8, 16], output), "bad signature")
    # Signed integer interpretation. A sign extension preserves the integer,
    # while a low slice and each modular operation use balanced remainder.
    values = {f"v{i}": f"v{i}.toInt" for i in range(3)}
    predicates = set()
    for key, w, op, p in nodes:
        if op == "literal":
            n = p[0] if p[0] < 2**(w-1) else p[0] - 2**w
            term = f"({n} : Int)"
        elif op == "sign_ext":
            term = values[p[0]]
        elif op == "bit_slice":
            require(p[1] == 0, "expected low slice")
            term = f"(Int.bmod {values[p[0]]} {2**w})"
        elif op == "sel":
            require(p[0] in predicates and w > 1, "expected a comparison")
            term = f"(if {values[p[0]]} then {values[p[2]]} else {values[p[1]]})"
        else:
            a, b = [values[i] for i in p]
            symbol = {"sgt": ">", "slt": "<", "smul": "*", "add": "+", "or": "∨"}[op]
            term = f"({a} {symbol} {b})"
            if op in ("add", "smul"):
                term = f"(Int.bmod {term} {2**w})"
            else:
                predicates.add(key)
        values[key] = term
    return values[nodes[-1][0]]


def generate(k, raw, opt, mode):
    flag = mode == "flag"
    width = 1 if flag else 16
    require(k["return"] == ("bool" if flag else "short"), "return type mismatch")
    spec = {"wrap": "Int.bmod z 65536",
            "sat": "if z < -32768 then -32768 else if z > 32767 then 32767 else z",
            "flag": "z < -32768 ∨ 32767 < z"}[mode]
    kind, rel = ("Prop", "↔") if flag else ("Int", "=")
    prefix = (HERE / "Product.lean").read_text()
    text = prefix[:prefix.index("theorem ext8")] + prefix[prefix.index("theorem sumRange"):prefix.index("def overflow")]
    exprs = dict(source=cpp(k), rawIR=xls(raw, k["name"], width),
                 optimizedIR=xls(opt, k["name"], width),
                 contract="let z := exactMAC v0 v1 v2\n  " + spec)
    for name, term in exprs.items():
        text += f"def {name} {ARGS} : {kind} :=\n  {term}\n\n"
    text += f"""-- C++20 integer promotions. Neither the product nor the sum can overflow int.
theorem defined {ARGS} :
    let p := v0.toInt * v1.toInt
    let z := p + v2.toInt
    (-2147483648) ≤ p ∧ p ≤ 2147483647 ∧ -2147483648 ≤ z ∧ z ≤ 2147483647 := by
  have a := productRange v0 v1
  have b := sumRange v0 v1 v2
  unfold exactMAC at b
  dsimp only
  omega

theorem bridge {ARGS} :
    (source v0 v1 v2 {rel} contract v0 v1 v2) ∧
    (rawIR v0 v1 v2 {rel} contract v0 v1 v2) ∧
    (optimizedIR v0 v1 v2 {rel} contract v0 v1 v2) := by
  have a := productRange v0 v1
  have b := sumRange v0 v1 v2
  unfold exactMAC at b
"""
    rules = []
    for n, term in (("p", "v0.toInt * v1.toInt"), ("s", "v0.toInt * v1.toInt + v2.toInt")):
        for w in ([16, 17, 32] if n == "p" else [17, 32]):
            text += f"  have {n}{w} : Int.bmod ({term}) {2**w} = {term} := by\n"
            text += "    rw [Int.bmod_def]\n    split <;> omega\n"
            rules.append(n + str(w))
    text += "  simp only [source, rawIR, optimizedIR, contract, exactMAC, " + ", ".join(rules) + "]\n"
    if mode == "sat":
        text += "  split <;> first | decide | split <;> first | decide | (rw [Int.bmod_def]; split <;> omega)\n"
    else:
        text += "  trivial\n"
    return text + "\n#print axioms defined\n#print axioms bridge\n"


def prove(d, mode):
    stamp = d / "bridge.json"
    stamp.unlink(missing_ok=True)
    k = read(d / "kernel.json")
    proof = generate(k, (d / "raw.ir").read_text(), (d / "opt.ir").read_text(), mode)
    (d / "Bridge.lean").write_text(proof)
    r = subprocess.run(["lean", "-DwarningAsError=true", "Bridge.lean"], cwd=d, timeout=90,
                       text=True, capture_output=True)
    (d / "lean.log").write_text(r.stdout + r.stderr)
    expected = [f"'{name}' depends on axioms: [propext, Classical.choice, Quot.sound]"
                for name in ("defined", "bridge")]
    require(r.returncode == 0 and r.stdout.splitlines() == expected,
            "Lean rejected signed translation")
    top = k["name"]
    require(top in MODES and MODES[top] == mode, "unexpected top")
    expr = {"wrap": "z[15:0]", "flag": "z[16] ^ z[15]",
            "sat": "z[16] ^ z[15] ? (z[16] ? 16'h8000 : 16'h7fff) : z[15:0]"}[mode]
    width = 1 if mode == "flag" else 16
    (d / "check.v").write_text(f"""module check(input signed [7:0] a,b, input signed [15:0] c, output bad);
  wire signed [15:0] p = a*b;
  wire signed [16:0] z = p+c;
  wire [{width-1}:0] y;
  {top} dut(.v0(a),.v1(b),.v2(c),.out(y));
  assign bad = y != ({expr});
endmodule
""")
    yosys(d, "read_verilog kernel.v check.v; prep -top check -flatten; opt; "
          "sat -verify -prove bad 0 -show-inputs", "sat.log")
    files = ["source.cpp", "kernel.json", "kernel.x", "raw.ir", "opt.ir", "kernel.v",
             "Bridge.lean", "check.v"]
    save(stamp, dict(mode=mode, result="PROVED", sha256={f: digest(d / f) for f in files}))
    print(top, "PROVED", flush=True)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("root", type=Path)
    p.add_argument("--tops", nargs="+", choices=list(MODES), default=list(MODES))
    args = p.parse_args()
    for top in args.tops:
        prove(args.root / top, MODES[top])
