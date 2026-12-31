# Veyk

Veyk is an independent C++20 compiler project for native C/C++ and bare-metal RV64IMC. **V4.1 provides 21 opt-in LLVM 18 transformations** covering scalar simplification, SSA, memory accesses, loop restructuring and interprocedural optimization. Native builds can use instrumentation PGO and ThinLTO. Clang handles the frontend and LLVM provides the standard pipeline and code generation. The default driver keeps all Veyk passes off.

## Try the V4.1 optimizer

On AArch64, `--passes=stencil` processes groups of eight interior elements and handles wrapping edges separately. `--passes=gather` advances the index pointer in four-element steps. With an instrumentation profile, `--passes=coldsize` optimizes eligible functions with zero recorded entries for size. Use `--passes=v4` for the earlier 19 passes and the original stencil algorithm, or `--passes=v3` for the 17-pass group.

[Implementation and limitations](docs/v4.1.md) | [Measurements and raw data](benchmarks/reference/v41-linux-aarch64/README.md)

~~~sh
git clone --branch dev https://github.com/vsvnakers/veyk.git
cd veyk
./docker/v4.sh test
VEYK_OFFLINE=1 VEYK_REPEAT=3 ./docker/v4.sh all
~~~

The Docker workflow builds the plugin, runs IR and runtime checks, and compares GCC, Clang and Veyk on native Linux and RV64 QEMU. It also builds SQLite and fmt, checks profile and ThinLTO combinations and measures reduction policies across 16 input distributions and sizes. Results stay under `build/docker/`. See [switches and examples](docs/v4.1.md), [reproduction instructions](docker/README.md) and [measurements and limitations](benchmarks/reference/v41-linux-aarch64/README.md).

~~~sh
# In a build configured with -DVEYK_ENABLE_LLVM=ON and matching Clang 18
veyk -O2 --passes=all --disable=load,reduce --opt-report -c benchmarks/branches.c
veyk -O2 --passes=reduce --reduction=report -DGATHER -S -emit-llvm benchmarks/reduction.c
~~~

## Build the standalone driver on macOS or Linux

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

The example links a C library into a C++ program and prints `42`. The driver accepts both `-Wl,` and `-Xlinker` options. Repeat `-Xlinker` for each linker argument. On Linux, CMake can request a link dependency file with `-Xlinker --dependency-file=link.d`. Veyk records the final executable name in that file so incremental builds can track the correct target.

## Reproduce the full V1 suite with Docker

From the checkout, run `./docker/run.sh all`. This builds an Ubuntu image and runs the tests, a QEMU virt firmware example and 18 GCC/Clang/Veyk comparisons. The runtime container has no network access. Reports go into a fresh directory under `build/docker/`. See the [Docker guide](docker/README.md) for offline use and the [benchmark notes](benchmarks/README.md) for the measurement limits.

## Documentation

- [V4.1 stencil, gather and profile-based code size](docs/v4.1.md)
- [V4 circular loops and reduction policies](docs/v4.md)
- [V3.0-V3.9 optimizations, PGO and ThinLTO](docs/v3.md)
- [V3 benchmarks, regressions and limitations](benchmarks/reference/v3-linux-aarch64/README.md)
- [V2.0-V2.5 optimizations and diagnostics](docs/v2.md)
- [V2 benchmarks and pass ablations](benchmarks/reference/v2-linux-aarch64/README.md)
- [V1 usage and validation](docs/v1.md)
- [V0 development history](docs/v0.md)
- [Architecture and compiler interfaces](docs/architecture.md)
- [Development roadmap and milestones](docs/roadmap.md)
- [Optional hardware synthesis and physical evaluation](docs/hardware.md)

Development and pull requests target `dev`. The `main` branch contains a separate snapshot. Benchmark comparisons stay on `dev`.
