"""Exercise both solvers on deliberately broken translations."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools/graph"))
from dag import certify
from explore import check_source, read

root = Path(sys.argv[1])
for top in ("satmix", "satprod", "flagmix", "flagprod"):
    for mode in ("narrow", "full"):
        d = root / mode / top
        assert check_source(d) == top
        k = read(d / "kernel.json")
        assert k["contract"] == ("sat" if top.startswith("sat") else "flag")
        assert (k["widths"][-1] == 32) == (mode == "full")

for name, file, old, new in (("flagmix", "opt.ir", " = sgt(", " = slt("),
                             ("satmix", "kernel.v", "16'h8000", "16'h8001")):
    with tempfile.TemporaryDirectory() as temp:
        d = Path(temp) / name
        shutil.copytree(root / "narrow" / name, d)
        original = (d / file).read_text()
        assert old in original
        (d / file).write_text(original.replace(old, new, 1))
        try:
            certify(d)
        except ValueError as err:
            assert name == "flagmix" and "Lean rejected" in str(err)
            assert "counterexample" in (d / "lean.log").read_text().lower()
        except subprocess.CalledProcessError:
            assert name == "satmix" and "fail" in (d / "sat.log").read_text().lower()
        else:
            raise AssertionError("accepted " + new)
        assert not (d / "dag.json").exists()
print("Rejected inverted XLS comparison and corrupted RTL lower bound")
