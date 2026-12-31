"""Run both XLS interpreters using the C API of the pinned XLS release."""
import ctypes as c
from pathlib import Path
import runpy
import sys

api = c.CDLL("/opt/xls/libxls.so")
ptr = c.c_void_p
string = c.c_char_p
err = c.POINTER(string)
value = c.POINTER(ptr)


def bind(name, *args, result=c.c_bool):
    f = getattr(api, "xls_" + name)
    f.restype, f.argtypes = result, list(args)
    return f


parse = bind("parse_ir_package", string, string, err, value)
get_fn = bind("package_get_function", ptr, string, err, value)
make = bind("value_make_ubits", c.c_int64, c.c_uint64, err, value)
interpret = bind("interpret_function", ptr, c.c_size_t, value, err, value)
get_bits = bind("value_get_bits", ptr, err, value)
as_int = bind("bits_to_uint64", ptr, err, c.POINTER(c.c_uint64))
free_value = bind("value_free", ptr, result=None)
free_bits = bind("bits_free", ptr, result=None)
free_package = bind("package_free", ptr, result=None)


def call(f, *args):
    error = string()
    out = c.c_uint64() if f is as_int else ptr()
    if not f(*args, c.byref(error), c.byref(out)):
        raise ValueError(error.value)
    return out.value


def evaluate(stage):
    ir = Path(stage + ".ir")
    package = call(parse, ir.read_bytes(), ir.name.encode())
    fn = call(get_fn, package, b"__kernel__dot8")
    with Path(stage + ".txt").open("w") as out:
        for line in Path("vectors.txt").read_text().splitlines():
            a, b = [call(make, 64, int(x, 16)) for x in line.split()]
            result = call(interpret, fn, 2, (ptr * 2)(a, b))
            bits = call(get_bits, result)
            out.write(f"{call(as_int, bits):08x}\n")
            free_bits(bits)
            for v in (result, a, b):
                free_value(v)
    free_package(package)


if __name__ == "__main__":
    bind("init_xls", string, c.c_int, c.POINTER(string), result=None)(
        b"Veyk", 1, (string * 2)(b"veyk-xls", None))
    runpy.run_path(sys.argv[1])["xls"](Path.cwd())
    for stage in ["raw", "opt"]:
        evaluate(stage)
