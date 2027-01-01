"""F8 negative controls for signedness, rollover and transaction alignment."""
from pathlib import Path
import shutil
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/graph"))
from mac import Graph, read, generate, timing_source, check, yosys
from prove import Counterexample, prove


def reject(f, message):
    try:
        f()
    except ValueError as e:
        assert message in str(e), e
        return
    raise AssertionError(message)


def mutate(d, t):
    module = read(d / "graph.json")["modules"]["mac"]
    reject(lambda: Graph(module), "signed operand")
    g = Graph(module, signed_mul=True)
    raw = (d / "raw.ir").read_text()
    opt = (d / "opt.ir").read_text()
    signed = generate(raw, opt, g, 16)
    assert signed == (d / "Signed.lean").read_text()
    reject(lambda: generate(raw, opt.replace("smul(", "umul("), g, 16), "unexpected MAC")
    wrong = generate(raw, opt.replace("smul(v0, v1,", "smul(v0, v0,"), g, 16)
    timing = timing_source(g, 16)
    assert timing == (d / "Timing.lean").read_text()
    for name, text in [("Signed", wrong), ("Signed", signed.replace("z - 65536", "z - 65535")),
                       ("Timing", timing.replace("if load then r.front.c", "if load then i.data.c"))]:
        assert text not in (signed, timing)
        reject(lambda: check(t, name, text), "Lean rejected")
        log = (t / (name + ".log")).read_text()
        assert "unsolved goals" in log or "omega could not prove" in log, log[:500]

    verilog = (d / "kernel.v").read_text()
    unsigned = verilog.replace("reg signed [7:0]", "reg [7:0]")
    assert unsigned != verilog
    (t / "kernel.v").write_text(unsigned)
    yosys(t, "read_verilog kernel.v; hierarchy -check -top mac; proc; opt; "
          "check -assert; write_json graph.json", "yosys.log")
    bad = Graph(read(t / "graph.json")["modules"]["mac"], signed_mul=True)
    reject(lambda: generate(raw, opt, bad, 16), "signed product")
    shutil.copy(d / "kernel.v", t)
    for v, old, new in (("s1i0", "$signed", "$unsigned"),
                        ("s2i1", "v2_s1 <= v2_s0", "v2_s1 <= v2")):
        sub = t / v
        sub.mkdir()
        for f in ["plan.json", "monitor.vh", "proof.json"]:
            shutil.copy(d / v / f, sub)
        pipe = (d / v / "pipe.v").read_text()
        assert old in pipe
        (sub / "pipe.v").write_text(pipe.replace(old, new))
        try:
            prove(sub)
        except Counterexample as e:
            assert str(e) == "step" and not (sub / "proof.json").exists()
        else:
            raise AssertionError(v)
    print("Rejected sign, product, overflow and latency errors in Lean and RTL")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        mutate(Path(sys.argv[1]), Path(tmp))
