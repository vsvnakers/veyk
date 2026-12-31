# Veyk

Veyk is a C++20 compiler driver for native C and C++ programs and bare-metal RV64IMC. It uses Clang for the frontend and LLVM for code generation. A separate LLVM 18 plugin provides 17 experimental optimization passes, all disabled by default.

## Build and run

On Linux or macOS, install a C++20 toolchain, Clang, CMake 3.20 or newer, Ninja and Python 3.9 or newer. From the repository root, run these commands.

```sh
cmake --preset release
cmake --build --preset release
ctest --preset release --no-tests=error
./build/release/veyk doctor
./build/release/veyk++ -std=c++20 examples/hello.cpp -o build/hello
./build/hello
```

The example prints `Hello from Veyk! 42`. Run `./build/release/veyk --help` to inspect the available options.

## Optional components

Run `./docker/run.sh` to build the LLVM plugin and test the driver, optimization passes and RV64 programs in QEMU. The image build needs network access. The tests run offline.

See the [usage guide](docs/usage.md) for installation, CMake integration, pass selection and cross-compilation.
