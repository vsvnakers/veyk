"""Translate the small, acyclic Yosys data cone to Lean bit-vector terms."""
import subprocess
from retime import read, require, sha, write


def interface(graph, latency):
    top = graph["modules"]["dot8"]
    ports = {k: v["bits"] for k, v in top["ports"].items()}
    data = [c["connections"] for c in top["cells"].values() if c["type"] == "veyk_data"]
    require(len(data) == 1 and all(data[0][k] == ports[k] for k in ("v0", "v1", "out", "clk")),
            "data port mismatch")
    enable = top["netnames"].get("data_enable", top["ports"]["in_ready"])
    require(data[0]["advance"] == enable["bits"] and
            len(top["netnames"]["valid"]["bits"]) == latency, "invalid data/control binding")


def translate(graph, name):
    module = graph["modules"]["veyk_data"]
    ports = {p: v["bits"] for p, v in module["ports"].items()}
    signals = {}
    cells = module["cells"]

    def bind(bits, key):
        for i, bit in enumerate(bits):
            require(type(bit) is int and bit not in signals, "invalid driver")
            signals[bit] = key, i

    for port in ["v0", "v1"]:
        require(len(ports[port]) == 64, "bad input")
        bind(ports[port], port)
    for idx, c in cells.items():
        kind, wires = c["type"], c["connections"]
        require(kind in ("$dffe", "$mul", "$add"), "unsupported data cell")
        if kind == "$dffe":
            require(wires["CLK"] == ports["clk"] and wires["EN"] == ports["advance"]
                    and all(int(c["parameters"][k], 2) == 1 for k in ("CLK_POLARITY", "EN_POLARITY")),
                    "register not on shared enable")
            require(len(wires["D"]) == len(wires["Q"]), "bad register")
            bind(wires["Q"], idx)
        else:
            require(not any(int(c["parameters"][k], 2) for k in ("A_SIGNED", "B_SIGNED")),
                    "unexpected signed arithmetic")
            bind(wires["Y"], idx)

    lines = [f"def {name} (a b : Nat → BitVec 64) : BitVec 32 :="]
    active, cache = set(), {}

    def expr(bits, age):
        # One contiguous slice followed by optional zero-extension.
        width = len(bits)
        while bits and bits[-1] == "0":
            bits = bits[:-1]
        require(bool(bits) and age <= 3, "invalid slice or register depth")
        key, first = signals[bits[0]]
        require(all(signals[b] == (key, i + first) for i, b in enumerate(bits)), "non-contiguous slice")
        if key in ("v0", "v1"):
            term = f"({'a' if key == 'v0' else 'b'} {age})"
        else:
            require(key not in active, "feedback in arithmetic cone")
            if (key, age) not in cache:
                active.add(key)
                cell = cells[key]
                con = cell["connections"]
                if cell["type"] == "$dffe":
                    body = expr(con["D"], age + 1)
                else:
                    op = "+" if cell["type"] == "$add" else "*"
                    n = len(con["Y"])
                    body = f"({expr(con['A'], age)}).setWidth {n} {op} ({expr(con['B'], age)}).setWidth {n}"
                active.remove(key)
                var = f"t{len(cache)}"
                cache[key, age] = var
                lines.append(f"  let {var} := {body}")
            term = cache[key, age]
        if key in ("v0", "v1"):
            size = 64
        else:
            c = cells[key]
            size = len(c["connections"]["Q" if c["type"] == "$dffe" else "Y"])
        if first == 0 and len(bits) == size:
            return term if width == size else f"({term}).setWidth {width}"
        return f"(({term}).extractLsb' {first} {len(bits)}).setWidth {width}"

    result = expr(ports["out"], 0)
    return "\n".join([*lines, "  " + result, ""])


def certificate(gold, candidate, delay):
    require(delay in (0, 1), "unsupported latency change")
    interface(gold, 2)
    interface(candidate, 2 + delay)
    return "\n".join([
        "-- Inputs indexed backwards in enabled transitions, latest input at index 1.",
        translate(gold, "beforeCut"), translate(candidate, "afterCut"),
        "theorem aligned (a b : Nat → BitVec 64) :",
        f"    afterCut a b = beforeCut (fun i => a (i + {delay})) (fun i => b (i + {delay})) := by",
        "  rfl", "#print axioms aligned", ""])


def prove(d, reference):
    cert = certificate(read(reference), read(d / "data.json"), read(d / "xls.json")["latency"] - 2)
    (d / "Aligned.lean").write_text(cert)
    answer = subprocess.run(["lean", "-DwarningAsError=true", "Aligned.lean"], cwd=d,
                            capture_output=True, text=True, timeout=60)
    (d / "lean.log").write_text(answer.stdout + answer.stderr)
    require(answer.returncode == 0 and answer.stdout.strip() in (
        "'aligned' does not depend on any axioms", "'aligned' depends on axioms: [propext]"),
            f"unproved data alignment in {d}")
    write(d / "proof.json", dict(result="PROVED", scope="enabled data history",
                                 rtl=sha((d / "kernel.v").read_bytes()), query=sha(cert.encode()),
                                 graph=sha((d / "data.json").read_bytes()),
                                 reference=sha(reference.read_bytes())))
