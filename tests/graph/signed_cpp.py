"""Mutate each side of the signed translation independently."""
from pathlib import Path
import shutil
from subprocess import CalledProcessError
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools/graph"))
from bridge import prove


def reject(root, top, mode, file, old, new):
    with tempfile.TemporaryDirectory() as t:
        d = Path(t) / top
        shutil.copytree(root / "narrow" / top, d)
        f = d / file
        text = f.read_text()
        assert old in text
        f.write_text(text.replace(old, new, 1))
        try:
            prove(d, mode)
        except ValueError as e:
            assert file != "kernel.v" and "Lean rejected" in str(e), e
            assert "error:" in (d / "lean.log").read_text()
        except CalledProcessError:
            assert file == "kernel.v" and "proof did fail" in (d / "sat.log").read_text()
        else:
            raise AssertionError("mutated input accepted")
        assert not (d / "bridge.json").exists()


root = Path(sys.argv[1])
reject(root, "saturate", "sat", "kernel.json", "-32768", "-32767")
reject(root, "overflowed", "flag", "raw.ir", "value=32767", "value=32766")
reject(root, "overflowed", "flag", "opt.ir", "sgt(z,", "slt(z,")
reject(root, "overflowed", "flag", "kernel.v", "assign out = ", "assign out = 1'b1 | ")
print("Rejected changed C++ threshold, raw literal, optimized comparison and RTL flag")
