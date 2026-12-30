#!/bin/sh
set -eu
cd /src
dpkg-query -W > /out/packages.tsv
cmake -S . -B /tmp/veyk -G Ninja -DCMAKE_BUILD_TYPE=Release -DVEYK_TEST_RV64=ON
cmake --build /tmp/veyk --parallel 4
cmake --install /tmp/veyk --prefix /out/install
driver=/out/install/bin/veyk
"$driver" doctor > /out/doctor.txt
cat /out/doctor.txt
if [ "$1" != bench ]; then
  ctest --test-dir /tmp/veyk --output-on-failure --parallel 4 --no-tests=error \
      --output-log /out/ctest.log --output-junit /out/ctest.xml
fi
# Keep a runnable sample and its disassembly alongside the test logs.
"$driver" --target=riscv64-unknown-elf -O2 -T examples/rv64/virt.ld \
  examples/rv64/start.S examples/rv64/signature.c -o /out/signature.elf
riscv64-unknown-elf-objdump -d /out/signature.elf > /out/signature.asm
timeout 15 qemu-system-riscv64 -machine virt -smp 1 -m 128M -bios none \
  -display none -monitor none -serial stdio -kernel /out/signature.elf > /out/uart.txt
grep -Fx dc39d867 /out/uart.txt
if [ "$1" != test ]; then
  # Avoid measuring writes to a macOS/VM bind mount. Keep raw logs on failure.
  trap 'if [ -d /tmp/bench ]; then cp -R /tmp/bench /out/; fi' EXIT
  python3 -B benchmarks/compare.py --veyk /tmp/veyk/veyk --out /tmp/bench --rv64 --repeat "$VEYK_REPEAT"
fi
