#!/bin/sh
set -eu
cd /src
dpkg-query -W >/out/packages.tsv
cmake -S . -B /tmp/b -G Ninja -DCMAKE_BUILD_TYPE=Release -DVEYK_ENABLE_LLVM=ON \
  -DVEYK_TEST_RV64=ON -DVEYK_TEST_PROFILE=ON -DVEYK_ENABLE_LAB=ON
cmake --build /tmp/b --parallel 4
ctest --test-dir /tmp/b --output-on-failure --parallel 4 --no-tests=error --output-log /out/ctest.log
cmake --install /tmp/b --prefix /out/install
driver=/out/install/bin/veyk
"$driver" verify examples/formal/scale.ll --pass=algebra --out=/out/proof
sed 's/mul i32 %x, 8/mul i32 %x, 9/' examples/formal/scale.ll > /tmp/bad.ll
if "$driver" verify examples/formal/scale.ll --against=/tmp/bad.ll --out=/out/negative; then
  exit 1
fi
test -s /out/negative/counterexample.txt
test ! -e /out/negative/verified.ll
"$driver" hls examples/hls/dot8.cpp --top=dot8 --emit=dslx --narrow --out=/out/dot
(cd /out/dot && python3 -B /src/tests/lab/dot.py /out/install/bin/veyk-model)
"$driver" verify examples/formal/window.ll --pass=prefix --out=/out/window
if [ "$(uname -m)" = aarch64 ]; then
  python3 -B benchmarks/v43/gather.py /out/gather --veyk "$driver"
fi
