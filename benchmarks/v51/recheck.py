"""A second randomized order with the exact same test binaries."""
import json
from pathlib import Path
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "v50"))
from alternate import reference, projects, measure, evaluate_pairs

lab = Path(sys.argv[1])
for name, tag, expected in (("v51", "software", projects.reference),
                            ("alternate", "alternate", reference)):
    d = lab / ("recheck-" + tag)
    d.mkdir()
    (d / "bin").symlink_to("../" + name + "/bin", target_is_directory=True)
    shutil.copyfile(lab / name / "sizes.csv", d / "sizes.csv")
    (d / "pairs-cpu.txt").write_text(sys.argv[2] + "\n")
    measure(d, expected, seed=5107)
    (d / "pairs.json").write_text(json.dumps(evaluate_pairs(d, seed=5107), indent=2) + "\n")
