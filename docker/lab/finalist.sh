#!/bin/sh
# Rerun the winner with the opposite ABC policy, inject a stall bug, then route.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
dir="$out/search"
winner=$(cat "$dir/winner.txt")
case "$winner" in base/s[123]|tree/s[123]|slim/s[123]|both/s[123]) ;; *) exit 2 ;; esac
orfs=$(awk '$1=="orfs"{print $2}' "$dir/config.txt")
period=$(awk '$1=="period"{print $2}' "$dir/config.txt")
buffer=$(awk '$1=="buffer"{print $2}' "$dir/config.txt")
test "$orfs" = openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
case "$buffer" in 0) alt=1 ;; 1) alt=0 ;; *) exit 2 ;; esac
docker run --rm --network none --platform linux/amd64 --user "$(id -u):$(id -g)" \
  -e HOME=/tmp -e PERIOD="$period" -e BUFFER="$alt" -e KMP_AFFINITY=disabled \
  -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 -v "$PWD:/src:ro" \
  -v "$dir:/out" -w "/out/$winner" --entrypoint /bin/bash "$orfs" -ec '
  base=/OpenROAD-flow-scripts
  export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
  export LIB="$base/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib"
  sha256sum -c mapped.sha256
  mkdir /out/control
  cp kernel.v rtl.sha256 simulation.txt /out/control
  bash /src/docker/lab/stream.sh /out/control
  sed "s/if (advance) begin/begin/" kernel.v > /out/control/broken.v
  yosys -p "read_verilog -formal -sv /out/control/broken.v; prep -top dot8 -flatten; async2sync; chformal -lower; sat -prove-asserts -seq 3 -timeout 60 -show-inputs -dump_vcd /out/control/bug.vcd" > /out/control/negative.log
  grep -q "model found: FAIL" /out/control/negative.log
  test -s /out/control/bug.vcd
  openroad -no_init -no_splash -threads 4 -exit /src/docker/lab/route.tcl >route.log 2>&1
  test -s routed.spef
'
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out" "$native" python3 -B /src/docker/lab/search.py feedback
