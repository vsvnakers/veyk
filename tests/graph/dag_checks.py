"""Negative controls for arithmetic and schedule proof gates."""
from pathlib import Path
import shutil
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools/graph"))
from dag import certify
from explore import check_source, eligible, read, save, shortlist, verify_pipe
from prove import Counterexample, prove


def reject(op, message):
    try:
        op()
    except ValueError as e:
        assert message in str(e), e
    else:
        raise AssertionError(message)


with tempfile.TemporaryDirectory() as t:
    root = Path(t) / "filter"
    shutil.copytree(Path(sys.argv[1]), root)
    names = eligible(root)
    rows = read(root / "trials.json")
    assert len(rows) == 20 and len(names) == 3
    assert all(r["status"] == "PROVED" for r in rows)
    assert sum(read(root / r["name"] / "proof.json")["obligations"] for r in rows) == 484
    assert shortlist([dict(r, status="timeout") if r["name"] == names[0] else r
                      for r in rows], 1) == ["p0001"]
    reject(lambda: shortlist([dict(r, status="timeout") for r in rows], 1), "no eligible")
    d = root / names[1]
    answers = d / "step.answers"
    original = answers.read_bytes()
    answers.write_text("unknown\n")
    reject(lambda: eligible(root), "unproved partition")
    answers.write_bytes(original)
    verify_pipe(d)
    rtl = (d / "pipe.v").read_text()
    (d / "pipe.v").write_text(rtl.replace("assign out = result;", "assign out = result ^ 16'd1;"))
    reject(lambda: eligible(root), "stale proof")
    try:
        prove(d)
    except Counterexample:
        assert (d / "step.model").exists() and not (d / "proof.json").exists()
    else:
        raise AssertionError("corrupted pipeline accepted")
    k = read(root / "kernel.json")
    first = k["bounds"][4]
    assert first == [-255, 255]
    k["bounds"][4] = [-127, 127]
    save(root / "kernel.json", k)
    reject(lambda: check_source(root), "stale proof")
    reject(lambda: certify(root), "Lean rejected")
    assert "error:" in (root / "lean.log").read_text()
    k["bounds"][4] = first
    save(root / "kernel.json", k)
    ir = root / "opt.ir"
    text = ir.read_text()
    assert "sub(" in text
    ir.write_text(text.replace("sub(", "add(", 1))
    reject(lambda: certify(root), "Lean rejected")
    assert not (root / "dag.json").exists()
print("Rejected stale and incomplete proofs, incorrect ranges, IR and RTL")
