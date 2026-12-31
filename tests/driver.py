"""Black-box checks for the installed CLI contract. Each case owns a clean cwd."""

import os
from pathlib import Path
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest

VEYK = Path(sys.argv.pop(1)).resolve()
EXAMPLES = Path(__file__).resolve().parents[1] / "examples"


class DriverTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="veyk tests ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def run_cli(self, *args, code=0, **env):
        proc = subprocess.run(
            [VEYK, *args], cwd=self.root, env={**os.environ, **env},
            text=True, capture_output=True, timeout=40,
        )
        self.assertEqual(proc.returncode, code, (args, proc.stdout, proc.stderr))
        return proc

    def fake_tool(self, body):
        path = self.root / "host 'compiler'"
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)
        return str(path)

    def test_help_version(self):
        self.assertIn("Usage: veyk", self.run_cli("--help", PATH="").stdout)
        self.assertRegex(self.run_cli("--version", PATH="").stdout, r"^veyk \d+\.\d+\.\d+")

    def test_pass_controls(self):
        self.assertIn("-O1", self.run_cli("-O2", "-O0", "--passes=ssa", "-c",
                                        "file.c", code=2).stderr)
        self.assertIn("code generation", self.run_cli("-O2", "-E", "--passes=all",
                                                    "file.c", code=2).stderr)
        self.assertIn("assembly", self.run_cli("-O2", "--passes=all", "-c",
                                              "file.S", code=2).stderr)
        for flags in (["--passes=none"], ["--enable=fold", "--disable=fold"]):
            plan = self.run_cli("-###", "-O2", *flags, "file.c")
            self.assertNotIn("pass-plugin", plan.stderr)
        plan = self.run_cli("-###", "--passes=all", "file.o")
        self.assertNotIn("pass-plugin", plan.stderr)

    def test_invalid_options(self):
        for args, message in [
            ([], "no input"),
            (["--bogus", "f.c"], "--bogus"),
            (["--passes=typo", "f.c"], "unknown Veyk pass"),
            (["--enable=load,", "f.c"], "unknown Veyk pass"),
            (["--disable=all", "f.c"], "unknown Veyk pass"),
            (["-emit-llvm", "f.c"], "requires -S or -c"),
            (["f.c", "-o"], "missing value"),
            (["f.c", "-I", "-###"], "missing value"),
            (["f.c", "-o", "@args"], "response files"),
            (["f.c", "-o", "x", "-o", "y"], "multiple -o"),
            (["-S", "-c", "f.c"], "conflicting"),
            (["-c", "f.c", "g.c", "-o", "a.o"], "multiple compile-only"),
            (["f.cc", "g.c"], "separately"),
            (["-c", "f.o"], "only valid when linking"),
            (["-fsyntax-only", "f.c", "-o", "x"], "does not produce"),
            (["--target=rv32", "f.c"], "unsupported target"),
            (["--target=riscv64-unknown-elf", "-mabi=lp64d", "-c", "f.c"], "lp64"),
            (["--target=riscv64-unknown-elf", "-arch", "arm64", "-c", "f.c"], "host SDK"),
            (["--target=riscv64-unknown-elf", "f.c"], "linker-script"),
            (["f.rs"], "unsupported input"),
        ]:
            with self.subTest(args=args):
                err = self.run_cli(*args, code=2, PATH="").stderr
                self.assertIn("veyk: error:", err)
                self.assertIn(message, err)
        self.assertFalse(list(self.root.iterdir()))

    def test_missing_compiler(self):
        for name, file in [("VEYK_CC", "a.c"), ("VEYK_CXX", "a.cpp")]:
            err = self.run_cli(file, code=127, **{name: "/missing/tool"}).stderr
            self.assertIn(name, err)
            self.assertIn("/missing/tool", err)
        proc = self.run_cli("doctor", code=1, VEYK_CC="missing", VEYK_CXX="lost", PATH="")
        self.assertIn("VEYK_CC", proc.stderr)
        self.assertIn("VEYK_CXX", proc.stderr)
        self.assertIn("FAILED", proc.stdout)

    def test_recursive_compiler(self):
        alias = self.root / "clang"
        alias.symlink_to(VEYK)
        err = self.run_cli("a.c", code=127, VEYK_CC=str(alias)).stderr
        self.assertIn("Veyk itself", err)

    def test_dry_run(self):
        compiler = self.fake_tool("touch ran; exit 3")
        args = ["-std=c++20", "-O2", "-c", "can't compile.cpp", "-o", "space here.o"]
        proc = self.run_cli("-###", *args, VEYK_CXX=compiler)
        self.assertEqual(shlex.split(proc.stderr), [compiler, *args])
        self.assertEqual(proc.stdout, "")
        self.assertFalse((self.root / "ran").exists())
        self.assertFalse((self.root / args[-1]).exists())

    def test_argv_boundaries(self):
        compiler = self.fake_tool('printf "%s\\n" "$@"')
        args = ["-E", "-D", "NAME=one two", "we're $(touch ran); echo unexpected.c"]
        proc = self.run_cli(*args, VEYK_CC=compiler)
        self.assertEqual(proc.stdout.splitlines(), args)
        self.assertFalse((self.root / "ran").exists())

    def test_xlinker(self):
        compiler = self.fake_tool('printf "%s\\n" "$@"')
        args = ["-Xlinker", "-rpath", "-Xlinker", "a path,with commas.cpp",
                "main.o", "-Xlinker", "--trace", "-Xlinker", "-O3", "-Wl,-s"]
        dry = self.run_cli("-###", *args, VEYK_CC=compiler)
        self.assertEqual(shlex.split(dry.stderr), [compiler, *args])
        proc = self.run_cli(*args, "-o", "/dev/null", VEYK_CC=compiler)
        self.assertEqual(proc.stdout.splitlines(), [*args, "-o", "/dev/null"])
        self.assertEqual(proc.stderr, "")
        for options, message in [
            (["-Xlinker"], "missing value after -Xlinker"),
            (["-Xlinker", ""], "missing value after -Xlinker"),
            (["-Xlinker", "@args"], "response files"),
            (["-Xlinker", "--dependency-file="], "empty"),
            (["-Xlinker", "--dependency-file"], "missing value"),
            (["-Wl,--dependency-file=l.d", "-Xlinker", "--dependency-file=r.d"], "duplicate"),
        ]:
            with self.subTest(options=options):
                self.assertIn(message, self.run_cli("main.o", *options, code=2, PATH="").stderr)

    def test_child_status(self):
        compiler = self.fake_tool("echo compiler-failed >&2; exit 37")
        self.assertIn("compiler-failed", self.run_cli("a.c", code=37, VEYK_CC=compiler).stderr)
        proc = self.run_cli("doctor", code=1, VEYK_CC=compiler, VEYK_CXX=compiler)
        self.assertIn("exited with 37", proc.stderr)

    def test_language_probe(self):
        compiler = self.fake_tool('if [ "$3" = "-std=c++20" ]; then exit 42; fi')
        proc = self.run_cli("doctor", code=1, VEYK_CC=compiler, VEYK_CXX=compiler)
        self.assertIn("failed -std=c++20 probe (exit 42)", proc.stderr)
        self.assertNotIn("failed -std=c17", proc.stderr)
        self.assertIn("FAILED", proc.stdout)

    def test_child_signal(self):
        compiler = self.fake_tool("kill -TERM $$")
        proc = self.run_cli("a.c", code=128 + signal.SIGTERM, VEYK_CC=compiler)
        self.assertIn("terminated by signal", proc.stderr)

    def test_spawn_failure(self):
        compiler = self.root / "bad-tool"
        compiler.write_text("invalid executable\n")
        compiler.chmod(0o755)
        proc = self.run_cli("a.c", code=126, VEYK_CC=str(compiler))
        self.assertIn("cannot launch", proc.stderr)

    def test_doctor(self):
        info = self.run_cli("doctor").stdout
        for key in ("VEYK_CC", "VEYK_CXX", "Host drivers: OK"):
            self.assertIn(key, info)

    def test_c17(self):
        self.run_cli("-std=c17", "-O2", EXAMPLES / "answer.c", "-o", "answer")
        result = subprocess.run([self.root / "answer"], timeout=5)
        self.assertEqual(result.returncode, 42)

    def test_cxx20(self):
        self.run_cli("-std=c++20", "-Wall", "-Werror", EXAMPLES / "hello.cpp", "-o", "hello world")
        out = subprocess.check_output([self.root / "hello world"], text=True, timeout=5)
        self.assertEqual(out, "Hello from Veyk! 42\n")

    def test_phases(self):
        (self.root / "-source.c").write_text("int main(void) { return VALUE; }\n")
        self.assertIn("return 42", self.run_cli("-E", "-DVALUE=42", "--", "-source.c").stdout)
        self.run_cli("-fsyntax-only", "-D", "VALUE=42", "--", "-source.c")
        self.run_cli("-S", "-DVALUE=42", "-o", "source.s", "--", "-source.c")
        self.assertIn("main", (self.root / "source.s").read_text())

    def test_separate_link(self):
        (self.root / "lib.c").write_text("int value(void) { return 42; }\n")
        (self.root / "main.cpp").write_text(
            'extern "C" int value(void);\nint main() { return value() == 42 ? 0 : 1; }\n'
        )
        self.run_cli("-c", "lib.c", "-o", "lib.o")
        self.run_cli("-c", "main.cpp", "-o", "main.o")
        # Both Darwin and ELF linkers must receive the entire search path.
        rpath = str(self.root / "libs, with spaces")
        self.run_cli("--cxx", "lib.o", "main.o", "-Xlinker", "-rpath",
                     "-Xlinker", rpath, "-o", "app")
        self.assertIn(os.fsencode(rpath) + b"\0", (self.root / "app").read_bytes())
        subprocess.run([self.root / "app"], check=True, timeout=5)

    def test_cmake_consumer(self):
        source = self.root / "consumer"
        shutil.copytree(EXAMPLES / "consumer", source)
        # No Veyk-specific code or paths in the consumer project.
        subprocess.run([
            "cmake", "-G", "Ninja", "-S", source, "-B", self.root / "out",
            "-DCMAKE_BUILD_TYPE=Release", f"-DCMAKE_C_COMPILER={VEYK}",
            f"-DCMAKE_CXX_COMPILER={VEYK.with_name('veyk++')}",
        ], check=True, cwd=self.root, timeout=40)

        def build(expected):
            subprocess.run(["cmake", "--build", "out"], cwd=self.root, check=True, timeout=30)
            result = subprocess.check_output([self.root / "out/consumer"], text=True, timeout=5)
            self.assertEqual(result.strip(), expected)
            out = self.root / "out"
            files = [out / "consumer", *out.rglob("*.o")]
            return {p.name: p.stat().st_mtime_ns for p in files}

        before = build("42")
        (source / "value.h").write_text("#define ANSWER 17\n")
        after = build("17")
        self.assertEqual(before["main.cpp.o"], after["main.cpp.o"])
        self.assertNotEqual(before["value.c.o"], after["value.c.o"])
        self.assertEqual(after, build("17"))

    def test_linker_depfile(self):
        (self.root / "main.c").write_text("int main(void) { return 0; }\n")
        self.run_cli("-c", "main.c", "-o", "main.o")
        for flags, name in [
            (["-Xlinker", "--dependency-file=link, file.d"], "link, file.d"),
            (["-Xlinker", "--dependency-file", "-Xlinker", "split.d"], "split.d"),
            (["-Wl,--dependency-file=old.d"], "old.d"),
            (["-Wl,--as-needed,--dependency-file,other.d,--gc-sections"], "other.d"),
        ]:
            with self.subTest(flags=flags):
                self.run_cli(*flags, "main.o", "-o", "app")
                text = (self.root / name).read_text()
                self.assertTrue(text.startswith("app:"), text)
                self.assertIn("main.o", text)
                self.assertNotIn(".veyk-", text)
                subprocess.run(["./app"], cwd=self.root, check=True, timeout=5)

        # Compile and link dependency files have different targets and lifetimes.
        self.run_cli("-MMD", "-MF", "source.d", "main.c", "-Xlinker",
                     "--dependency-file=linked.d", "-o", "app")
        for name in ["source.d", "linked.d"]:
            self.assertTrue((self.root / name).read_text().startswith("app:"))
        for name in ["./app", "source.d", "main.c"]:
            self.run_cli("-MMD", "-MF", "source.d", "main.c", "-Xlinker",
                         "--dependency-file=" + name, "-o", "app", code=2)
        self.assertFalse(list(self.root.glob(".veyk-*")))

    def test_depfile(self):
        (self.root / "header.h").write_text("#define RESULT 7\n")
        (self.root / "source.c").write_text('#include "header.h"\nint f(void) {return RESULT;}\n')
        proc = self.run_cli("--trace", "-MMD", "-MP", "-MF", "a.d", "-MT", "special.o",
                            "-c", "source.c", "-o", "a.o")
        self.assertIn("veyk [compile]", proc.stderr)
        dep = (self.root / "a.d").read_text()
        self.assertIn("special.o:", dep)
        self.assertIn("header.h", dep)

    def test_failed_outputs(self):
        # Even a misbehaving tool may create both files before returning failure.
        compiler = self.fake_tool(
            'while [ "$#" -gt 0 ]; do case "$1" in -o|-MF) shift; echo partial > "$1";; esac; shift; done; exit 8'
        )
        for prior in (False, True):
            paths = [self.root / "source.o", self.root / "source.d"]
            if prior:
                for p in paths:
                    p.write_text("prior")
            self.run_cli("-c", "source.c", "-MMD", code=8, VEYK_CC=compiler)
            for path in paths:
                if prior:
                    self.assertEqual(path.read_text(), "prior")
                else:
                    self.assertFalse(path.exists())
            self.assertFalse(list(self.root.glob(".veyk-*")))

        # A failing linker can leave a partially written depfile behind.
        linker = self.fake_tool(
            'for arg do case "$arg" in --dependency-file=*) echo broken > "${arg#*=}";; esac; done; exit 8'
        )
        (self.root / "link.d").write_text("prior")
        self.run_cli("main.o", "-Xlinker", "--dependency-file=link.d", code=8, VEYK_CC=linker)
        self.assertEqual((self.root / "link.d").read_text(), "prior")
        self.assertFalse(list(self.root.glob(".veyk-*")))

    def test_multi_file(self):
        (self.root / "a.c").write_text("int a(void) {return 7;}\n")
        b = self.root / "b.c"
        b.write_text("int a(void); int main(void) {return a()-7;}\n")
        self.run_cli("-c", "a.c", "b.c")
        self.run_cli("a.o", "b.o", "-o", "both")
        subprocess.run(["./both"], check=True, cwd=self.root, timeout=5)
        prior = (self.root / "a.o").read_bytes()
        (self.root / "a.c").write_text("int a(void) {return 99;}\n")
        b.write_text("broken syntax!\n")
        self.run_cli("-c", "a.c", "b.c", code=1)
        self.assertEqual((self.root / "a.o").read_bytes(), prior)
        self.assertFalse(list(self.root.glob(".veyk-*")))

    def test_debug_rebuild(self):
        src = self.root / "debug.c"
        for result in [7, 13]:
            src.write_text(f"int main(void) {{ return {result}; }}\n")
            self.run_cli("-g", src, "-o", "debug")
            proc = subprocess.run(["./debug"], cwd=self.root, timeout=5)
            self.assertEqual(proc.returncode, result)
        if sys.platform == "darwin":
            self.assertTrue((self.root / "debug.dSYM/Contents/Resources/DWARF/debug").is_file())

    def test_failed_link(self):
        (self.root / "missing.c").write_text("extern int missing(void); int main(void){return missing();}\n")
        binary = self.root / "app"
        binary.write_bytes(b"old application")
        self.assertIn("missing", self.run_cli("missing.c", "-o", "app", code=1).stderr)
        self.assertEqual(binary.read_bytes(), b"old application")
        self.assertFalse(list(self.root.glob(".veyk-*")))

    def test_protect_source(self):
        src = self.root / "value.c"
        src.write_text("int value;\n")
        self.run_cli("-c", "value.c", "-o", "./value.c", code=2)
        self.run_cli("-c", "value.c", "-MD", "-MF", "out", "-o", "out", code=2)
        self.assertEqual(src.read_text(), "int value;\n")

    def test_external_archive(self):
        host = os.environ.get("VEYK_CC", "clang")
        (self.root / "lib.c").write_text("int value(void) { return 42; }\n")
        (self.root / "main.c").write_text("extern int value(void); int main(void){return value()-42;}\n")
        for compile_cc, link_cc in [(host, VEYK), (VEYK, host)]:
            for argv in ([compile_cc, "-g", "-c", "lib.c", "-o", "lib.o"],
                         ["ar", "rcs", "libvalue.a", "lib.o"],
                         [link_cc, "main.c", "-L.", "-lvalue", "-o", "app"], ["./app"]):
                subprocess.run(argv, cwd=self.root, check=True, timeout=20)
            self.assertIn(b"lib.c", (self.root / "lib.o").read_bytes())
        self.run_cli("-c", "lib.c", "-o", "nodebug.o")
        self.assertGreater((self.root / "lib.o").stat().st_size, (self.root / "nodebug.o").stat().st_size)

    def test_diagnostics(self):
        (self.root / "bad.c").write_text("int main(void) { return undeclared; }\n")
        proc = self.run_cli("-c", "bad.c", "-o", "bad.o", code=1)
        self.assertIn("bad.c:1:", proc.stderr)
        self.assertIn("undeclared", proc.stderr)
        self.assertFalse((self.root / "bad.o").exists())


if __name__ == "__main__":
    unittest.main()
