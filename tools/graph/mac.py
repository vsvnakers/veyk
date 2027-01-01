"""Signed DSLX multiply-accumulate, independently checked in Lean."""
import argparse
from pathlib import Path
import subprocess

from certificate import parse
from flow import read, save, require, Graph, emit, testbench, simulate, prove, yosys, digest

HERE = Path(__file__).resolve().parent
ARGS = "(v0 v1 : BitVec 8) (v2 : BitVec 16)"


def ir(text, w):
    (name, args, width), nodes = parse(text, signed=True)
    require((name, args, width) == ("__kernel__mac", [8, 8, 16], w), "MAC signature")
    values = {f"v{i}": (f"v{i}", bits) for i, bits in enumerate(args)}

    def extend(key, bits):
        term, n = values[key]
        require(n <= bits <= 17, "unsupported MAC width")
        return term if n == bits else f"(BitVec.signExtend {bits} {term})"

    for key, bits, op, operands in nodes:
        require(op in ("add", "sign_ext", "smul"), "unexpected MAC operation")
        term = extend(operands[0], bits)
        if op != "sign_ext":
            symbol = "*" if op == "smul" else "+"
            term = f"({term} {symbol} {extend(operands[1], bits)})"
        values[key] = term, bits
    return values[nodes[-1][0]][0]


def circuit(g, w):
    require(g.inputs == {"v0": 8, "v1": 8, "v2": 16} and len(g.output) == w and
            len(g.order) == 2, "bad RTL interface")
    mul, add = g.order
    require(g.signed == {mul} and g.width[mul] == 16 and g.width[add] == w and
            g.cells[add][0] == "$add", "expected a signed product and full-width sum")

    def bus(bits):
        k = g.source[bits[0]][0]
        n = g.width[k]
        require(len(bits) >= n and all(g.source[b] == (k, min(i, n-1)) for i, b in enumerate(bits)),
                "expected complete bus or sign extension")
        return k

    a, b = g.cells[mul][1]
    require([bus(a), bus(b)] == ["v0", "v1"] and len(a) == len(b) == 8, "bad operands")
    x, y = g.cells[add][1]
    require([bus(x), bus(y)] == [mul, "v2"] and len(x) == len(y) == w and
            bus(g.output) == add, "bad sum")
    product = "(BitVec.signExtend 16 v0 * BitVec.signExtend 16 v1)"
    if w == 16:
        return f"({product} + v2)"
    return f"(BitVec.signExtend 17 {product} + BitVec.signExtend 17 v2)"


def generate(raw, opt, g, w):
    require(w in (16, 17), "choose wrap16 or wide17")
    defs = dict(rawMAC=ir(raw, w), optimized=ir(opt, w), hardware=circuit(g, w))
    text = (HERE / "Product.lean").read_text()
    for name, term in defs.items():
        text += f"\ndef {name} {ARGS} : BitVec {w} := {term}\n"
    text += f"""
theorem equivalent {ARGS} :
    rawMAC v0 v1 v2 = optimized v0 v1 v2 ∧
    rawMAC v0 v1 v2 = hardware v0 v1 v2 ∧
    (hardware v0 v1 v2).toInt = (exactMAC v0 v1 v2).bmod (2^{w}) := by
  have extend : ∀ x : BitVec 16, (x.signExtend 17).toInt = x.toInt :=
    fun x => ext16 x 17 (by decide)
  simp only [← BitVec.toInt_inj, rawMAC, optimized, hardware, exactMAC,
             BitVec.toInt_add, extend, prod16, prod17, and_self]
"""
    if w == 16:
        text += f"""
theorem semantics {ARGS} :
    let z := exactMAC v0 v1 v2
    let y := (hardware v0 v1 v2).toInt
    (y ≠ z ↔ overflow z) ∧
    y = (if z < -32768 then z + 65536 else if z > 32767 then z - 65536 else z) := by
  dsimp only
  rw [(equivalent v0 v1 v2).2.2, wrap16 _ (sumRange v0 v1 v2)]
  unfold overflow
  split <;> first | omega | split <;> omega
"""
    else:
        text += f"""
theorem semantics {ARGS} :
    (hardware v0 v1 v2).toInt = exactMAC v0 v1 v2 := by
  have h := sumRange v0 v1 v2
  rw [(equivalent v0 v1 v2).2.2, Int.bmod_def]
  split <;> omega
"""
    return text + "\n#print axioms equivalent\n#print axioms semantics\n"


def timing_source(g, w):
    hardware = f"def hardware {ARGS} : BitVec {w} := {circuit(g, w)}\n"
    return hardware + (HERE / "Timing.lean").read_text() + (
        HERE / "Refinement.lean.in").read_text().replace("WIDTH", str(w))


def check(d, name, content):
    (d / (name + ".lean")).write_text(content)
    p = subprocess.run(["lean", "-DwarningAsError=true", name + ".lean"], cwd=d, text=True,
                       capture_output=True, timeout=90)
    (d / (name + ".log")).write_text(p.stdout + p.stderr)
    allowed = {"[propext, Classical.choice, Quot.sound]", "[propext, Quot.sound]"}
    expected = ["equivalent", "semantics"] if name == "Signed" else ["timing", "stall", "flush", "delivery", "refine"]
    messages = [line.split(" depends on axioms: ") for line in p.stdout.splitlines()]
    require(p.returncode == 0 and len(messages) == len(expected) and
            all(len(item) == 2 and item[0] == repr(thm) and item[1] in allowed
                for item, thm in zip(messages, expected)),
            "Lean rejected " + name)


def build(d, w, depth, isolate, timing):
    stamp = d / "mac.json"
    stamp.unlink(missing_ok=True)
    yosys(d, "read_verilog kernel.v; hierarchy -check -top mac; proc; opt; check -assert; "
          "write_json graph.json", "graph.log")
    g = Graph(read(d / "graph.json")["modules"]["mac"], signed_mul=True)
    check(d, "Signed", generate((d / "raw.ir").read_text(), (d / "opt.ir").read_text(), g, w))
    files = ["raw.ir", "opt.ir", "kernel.v", "graph.json", "Signed.lean", "kernel.x"]
    variants = []
    for s in ([1, 2] if depth == "both" else [int(depth)]):
        for iso in ([0, 1] if isolate == "both" else [int(isolate)]):
            v = d / f"s{s}i{iso}"
            v.mkdir()
            plan = g.schedule(s)
            rtl, monitor = emit(g, "mac", plan, bool(iso))
            (v / "pipe.v").write_text(rtl)
            (v / "monitor.vh").write_text(monitor)
            (v / "tb.v").write_text(testbench(g, "mac", plan["latency"]))
            save(v / "plan.json", plan)
            prove(v)
            simulate(v)
            (v / "pipe.sha256").write_text(digest(v / "pipe.v") + "  pipe.v\n")
            variants.append(v.name)
            files.extend([v.name + "/proof.json", v.name + "/pipe.v", v.name + "/plan.json"])
    if timing:
        check(d, "Timing", timing_source(g, w))
        files.append("Timing.lean")
    save(stamp, dict(width=w, timing=timing, variants=variants,
                     sha256={f: digest(d / f) for f in files}))
    print(" ".join(d.name + "/" + v for v in variants))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("root", type=Path)
    p.add_argument("--width", type=int, choices=[16, 17], required=True)
    p.add_argument("--depth", choices=["1", "2", "both"], default="both")
    p.add_argument("--isolate", choices=["0", "1", "both"], default="both")
    p.add_argument("--timing", type=int, choices=[0, 1], default=1)
    args = p.parse_args()
    build(args.root, args.width, args.depth, args.isolate, bool(args.timing))
