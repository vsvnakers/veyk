# Using Veyk

Start with the [native build](../README.md#build-and-run). The examples below run from the repository root.

## Install the driver

```sh
cmake --install build/release --prefix "$PWD/build/install"
export PATH="$PWD/build/install/bin:$PATH"
veyk doctor
```

Set `VEYK_CC` and `VEYK_CXX` to the Clang executables when they have versioned names. Use `veyk++` for a C++ link that only supplies object files. The driver accepts `-Wl,...` and repeated `-Xlinker ARG` options. Use `-###` to inspect a command without running it.

## Build the CMake example

Choose a fresh build directory when changing compilers. This example builds a C17 library and a C++20 executable that prints `42`.

```sh
cmake -G Ninja -S examples/consumer -B build/consumer \
  -DCMAKE_C_COMPILER="$PWD/build/install/bin/veyk" \
  -DCMAKE_CXX_COMPILER="$PWD/build/install/bin/veyk++"
cmake --build build/consumer
./build/consumer/consumer
```

## Enable the LLVM plugin

Use a matching LLVM 18 development package and Clang 18 installation. On Linux with versioned tools, run the following commands. If needed, set `LLVM_DIR` to the directory containing `LLVMConfig.cmake`.

```sh
export VEYK_CC=clang-18 VEYK_CXX=clang++-18
cmake -G Ninja -S . -B build/llvm -DCMAKE_BUILD_TYPE=Release -DVEYK_ENABLE_LLVM=ON
cmake --build build/llvm
ctest --test-dir build/llvm --output-on-failure --no-tests=error
./build/llvm/veyk -O2 --passes=reduce --opt-report tests/ir/reduction.c -o build/reduction
./build/reduction
```

The example prints `1535`. Diagnostics go to standard error. Use `--passes=none` for the default path, `--passes=fold,cfg` to select individual passes or `--passes=all --disable=unroll,inline` to exclude specific passes. The driver processes these options from left to right. The [plugin](../lib/Transforms/Plugin.cpp) defines the execution order.

## Check the bare-metal target

The supplied startup code and linker script target the QEMU virt machine with the RV64IMC instruction set and LP64 ABI. Set `VEYK_RV64_CC`, `VEYK_RV64_CXX` and `VEYK_LD` if the cross-capable Clang and LLD executables have versioned names.

```sh
veyk --target=riscv64-unknown-elf -O2 -T examples/rv64/virt.ld \
  examples/rv64/start.S examples/rv64/signature.c -o build/signature.elf
qemu-system-riscv64 -machine virt -m 128M -smp 1 -bios none \
  -display none -monitor none -serial stdio -kernel build/signature.elf
```

The expected UART output is `dc39d867`. To use the packaged toolchain, run `./docker/run.sh` instead. Once the image is available locally, `VEYK_OFFLINE=1 ./docker/run.sh` skips the image build.
