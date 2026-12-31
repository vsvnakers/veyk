#!/bin/sh
set -eu
cd /src
dpkg-query -W > /out/packages.tsv
llvm=OFF
benchmark=benchmarks/compare.py
extra=--rv64
profile=OFF
if [ "${VEYK_STAGE:-v1}" != v1 ]; then
  llvm=ON
  export CC=clang-18
  benchmark=benchmarks/matrix.py
  extra=--stage=$VEYK_STAGE
  if [ "$VEYK_STAGE" = v3 ] || [ "$VEYK_STAGE" = v4 ]; then
    profile=ON
  fi
fi
cmake -S . -B /tmp/veyk -G Ninja -DCMAKE_BUILD_TYPE=Release -DVEYK_TEST_RV64=ON -DVEYK_ENABLE_LLVM="$llvm" -DVEYK_TEST_PROFILE="$profile"
cmake --build /tmp/veyk --parallel 4
cmake --install /tmp/veyk --prefix /out/install
driver=/out/install/bin/veyk
"$driver" doctor > /out/doctor.txt
cat /out/doctor.txt
if [ "$llvm" = ON ]; then
  passes=all
  if [ "$VEYK_STAGE" != v4 ]; then passes=$VEYK_STAGE; fi
  "$driver" -O2 --passes="$passes" --opt-report -S -emit-llvm benchmarks/branches.c \
    -o /out/branches.ll 2> /out/branches.log
  grep -q '^veyk-opt ' /out/branches.log
  opt-18 -passes=verify -disable-output /out/branches.ll
  "$driver" -O2 --passes="$passes" -DGATHER benchmarks/reduction.c -o /out/gather
  /out/gather > /out/gather.txt
fi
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
  python3 -B "$benchmark" --veyk /tmp/veyk/veyk --out /tmp/bench $extra --repeat "$VEYK_REPEAT"
  if [ "$llvm" = ON ]; then
    if [ "$VEYK_REPEAT" -gt 1 ]; then
      python3 -B benchmarks/replay.py /tmp/bench /tmp/bench/replay.csv
      python3 -B benchmarks/batch.py /tmp/bench /tmp/bench/batch.csv
    fi
    python3 -B benchmarks/audit.py /tmp/bench
    if [ "$VEYK_STAGE" = v4 ]; then
      sh benchmarks/v4/check.sh /tmp/veyk/veyk /tmp/bench
    fi
    if [ "$profile" = ON ]; then
      python3 -B benchmarks/v3/projects.py /tmp/veyk/veyk /tmp/bench/projects "$VEYK_STAGE"
      python3 -B benchmarks/v3/probes.py /tmp/bench
      python3 -B benchmarks/v3/feedback.py /tmp/bench
      python3 -B benchmarks/v3/verify.py /tmp/bench
      if [ "$VEYK_STAGE" = v4 ]; then
        python3 -B benchmarks/v41/library.py /tmp/veyk/veyk /tmp/bench/v41
        python3 -B benchmarks/v41/paired.py /tmp/veyk/veyk /tmp/bench
        python3 -B benchmarks/v41/scales.py /tmp/bench --veyk /tmp/veyk/veyk
        python3 -B benchmarks/v41/scales.py /tmp/bench --veyk /tmp/veyk/veyk --gather
        python3 -B benchmarks/v41/symbols.py /tmp/bench
        python3 -B benchmarks/v41/verify.py /tmp/bench
        python3 -B benchmarks/v42/holdout.py /tmp/bench --measure
        python3 -B benchmarks/v42/windows.py /tmp/bench --measure
        if [ "$VEYK_REPEAT" -gt 1 ]; then
          python3 -B benchmarks/v41/replay.py /tmp/bench /tmp/bench/v41/replay.csv
          python3 -B benchmarks/v41/verify.py /tmp/bench --replay
        fi
      fi
    fi
  fi
fi
