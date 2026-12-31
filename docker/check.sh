#!/bin/sh
set -eu
cd /src
cmake -S . -B /tmp/build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DVEYK_ENABLE_LLVM=ON -DVEYK_TEST_RV64=ON -DVEYK_TEST_PROFILE=ON
cmake --build /tmp/build --parallel 4
ctest --test-dir /tmp/build --parallel 4 --no-tests=error --output-on-failure
cmake --install /tmp/build --prefix /tmp/install
driver=/tmp/install/bin/veyk
"$driver" doctor
"$driver" -O2 --passes=reduce tests/ir/reduction.c -o /tmp/reduction
/tmp/reduction
"$driver" --target=riscv64-unknown-elf -O2 -T examples/rv64/virt.ld \
  examples/rv64/start.S examples/rv64/signature.c -o /tmp/signature.elf
timeout 15 qemu-system-riscv64 -machine virt -m 128M -smp 1 -bios none \
  -display none -monitor none -serial stdio -kernel /tmp/signature.elf > /tmp/uart.txt
grep -Fx dc39d867 /tmp/uart.txt
