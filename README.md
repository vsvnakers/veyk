# Veyk

Veyk is an independent optimizing compiler project written in C++20. **V1 is a compiler driver for native C/C++ and bare-metal RV64IMC.** It supports a small CMake consumer, static archives, dependency files and cross-compilation with Clang and LLD. The selected toolchain performs language analysis, optimization and code generation. Custom optimization passes are planned for V2.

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

Run `./build/dev/veyk --help` for the supported options. Set `VEYK_CC` and `VEYK_CXX` to select executables other than `clang` and `clang++`. Use `veyk++` when linking C++ objects.

## Build an external CMake project

~~~sh
cmake -S examples/consumer -B build/consumer -G Ninja \
  -DCMAKE_C_COMPILER="$PWD/build/dev/veyk" \
  -DCMAKE_CXX_COMPILER="$PWD/build/dev/veyk++"
cmake --build build/consumer
./build/consumer/consumer
~~~

The example links a C library into a C++ program and prints `42`.

## Reproduce the full V1 suite with Docker

From the checkout, run `./docker/run.sh all`. This builds an Ubuntu image and runs the tests, a QEMU virt firmware example and 18 GCC/Clang/Veyk comparisons. The runtime container has no network access. Reports go into a fresh directory under `build/docker/`. See the [Docker guide](docker/README.md) for offline use and the [benchmark notes](benchmarks/README.md) for the measurement limits.

## Documentation

- [V1 使用与验证](docs/v1.md)
- [V0 历史记录](docs/v0.md)
- [Architecture and compiler interfaces](docs/architecture.md)
- [Development roadmap and V1 tasks](docs/roadmap.md)
- [Optional hardware synthesis and physical evaluation](docs/hardware.md)

Development and pull requests target `dev`. The `main` branch currently contains only the project introduction.
