# Veyk

Veyk is an independent optimizing compiler project written in C++20. **V0 is a host compiler driver.** It validates options, selects a C or C++ tool, previews commands and runs the installed compiler. The host toolchain currently provides parsing, optimization, code generation and linking.

## Try it on macOS or Linux

Use a C++20 toolchain, CMake 3.20+, Ninja, Python 3.9+ for tests and Clang with the host SDK or development libraries. No LLVM source checkout or hardware tools are required.

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
cmake --preset dev
cmake --build --preset dev
ctest --preset dev
./build/dev/veyk doctor
./build/dev/veyk -std=c++20 -O2 examples/hello.cpp -o build/hello
./build/hello
~~~

Expected output is `Hello from Veyk! 42`.

~~~sh
# Print the command without compiling
./build/dev/veyk '-###' -std=c17 -c examples/answer.c -o build/answer.o

# Generate assembly using the host compiler
./build/dev/veyk -std=c17 -O2 -S examples/answer.c -o build/answer.s
~~~

Run `./build/dev/veyk --help` for the supported options. Set `VEYK_CC` and `VEYK_CXX` to select executables other than `clang` and `clang++`. V0 supports a limited set of native invocations. Cross-compilation, custom optimization passes and hardware synthesis are planned.

## Documentation

- [V0 使用与验证](docs/v0.md)
- [Architecture and compiler interfaces](docs/architecture.md)
- [Development roadmap and V1 tasks](docs/roadmap.md)
- [Optional hardware synthesis and physical evaluation](docs/hardware.md)

Development and pull requests target `dev`. The `main` branch currently contains only the project introduction.
