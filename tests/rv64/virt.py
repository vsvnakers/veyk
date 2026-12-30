"""Check ELF metadata and run real bare-metal code with no firmware or libc."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

DRIVER, QEMU, READELF = sys.argv[1:]
BOARD = Path(__file__).resolve().parents[2] / "examples" / "rv64"
TARGET = "--target=riscv64-unknown-elf"


def check(condition, message):
    if not condition:
        raise RuntimeError(message)


def run(*args, fail=False, **env):
    result = subprocess.run(args, capture_output=True, text=True, timeout=15,
                            env={**os.environ, "LC_ALL": "C", **env})
    check((result.returncode != 0) == fail, (args, result.returncode, result.stdout, result.stderr))
    return result.stderr if fail else result.stdout


def boot(image):
    return run(QEMU, "-machine", "virt", "-m", "128M", "-smp", "1", "-bios", "none",
               "-display", "none", "-monitor", "none", "-serial", "stdio",
               "-kernel", image).strip()


def test():
    cc = [DRIVER, TARGET, "-march=rv64imc", "-mabi=lp64"]
    run(*cc, "-c", BOARD / "start.S", "-o", "start.o")
    run(*cc, "-S", "-O2", BOARD / "signature.c", "-o", "signature.s")
    check("main:" in Path("signature.s").read_text(), "assembly missing main")
    run(*cc, "-c", "-O2", BOARD / "signature.c", "-o", "signature.o")
    run(*cc, "start.o", "signature.o", "-T", BOARD / "virt.ld", "-o", "test.elf")
    for file in ("signature.o", "test.elf"):
        info = run(READELF, "-h", "-A", file)
        check("ELF64" in info and "RISC-V" in info and "soft-float ABI" in info, info)
        check(re.search(r'rv64i[0-9p]+_m[0-9p]+_c', info), info)
    check("0x80000000" in run(READELF, "-h", "test.elf"), "entry point")
    check("INTERP" not in run(READELF, "-l", "test.elf"), "dynamic loader in bare-metal ELF")
    expected = 17
    for i in range(100):
        expected = (expected * 33 + i) & 0xffffffff
    output = boot("test.elf")
    check(output == f"{expected:08x}", f"unexpected signature: {output!r}")
    print(f"RV64IMC LP64 signature: {output}")

    # An intentionally incompatible real object must never produce a soft-float image.
    clang = os.environ.get("VEYK_RV64_CC", "clang")
    run(clang, TARGET, "-march=rv64gc", "-mabi=lp64d", "-ffreestanding", "-c",
        BOARD / "signature.c", "-o", "hard.o")
    diag = run(*cc, "start.o", "hard.o", "-T", BOARD / "virt.ld", "-o", "bad.elf", fail=True)
    check("float" in diag.lower() and not Path("bad.elf").exists(), diag)

    Path("target/include").mkdir(parents=True)
    Path("target/include/check.h").write_text("#define VALUE 42\n")
    Path("host").mkdir()
    Path("host/check.h").write_text("#error host header contamination\n")
    Path("program.cpp").write_text(
        '#include <check.h>\nextern "C" int main() { static_assert(VALUE == 42); return 0; }\n'
    )
    run(*cc, "-std=c++20", "--sysroot=target", "-c", "program.cpp", "-o", "program.o",
        CPATH=str(Path("host").resolve()))
    run(*cc, "start.o", "program.o", "-T", BOARD / "virt.ld", "-o", "cpp.elf")
    check(boot("cpp.elf") == "", "unexpected C++ UART output")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="veyk rv64 ") as work:
        os.chdir(work)
        test()
