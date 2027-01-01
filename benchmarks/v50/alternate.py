"""Hold out a row-at-a-time SQLite client and a padded decimal fmt client."""
import json
from pathlib import Path
import sys


def transform(name, source):
    if name == "fmt":
        assert '"{}:{:08x}' in source
        return source.replace('"{}:{:08x}', '"{:010}:{:08x}')
    source = source.replace("SELECT SUM(k)", "SELECT k")
    start = source.index(" ||\n        sqlite3_step")
    end = source.index("    if (sqlite3_reset", start)
    return source[:start] + """)
      return 2;
    unsigned total = 0;
    int rc;
    while ((rc = sqlite3_step(query)) == SQLITE_ROW)
      total += (unsigned)sqlite3_column_int(query, 0);
    if (rc != SQLITE_DONE) return 4;
    sum = sum * 33u + total;
""" + source[end:]


def reference(name, train=False):
    if name == "sqlite":
        return train_reference(name) if train else projects.reference(name)
    code = 17
    for i in range(25000 if train else 100000):
        x = i * (2246822519 if train else 2654435761) % 2**32
        for c in f"{i:010}:{x:08x}\n".encode():
            code = (code * 33 + c) % 2**32
    return f"{code:08x}"


sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "v48"))
from pairs import measure, evaluate_pairs
from library import projects, train_reference

if __name__ == "__main__":
    root = Path(sys.argv[1])
    measure(root, reference)
    print(json.dumps(evaluate_pairs(root), indent=2))
