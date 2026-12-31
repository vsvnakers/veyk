#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
export LIB="$base/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib"
stage=$1
shift
extract() {
  yosys -q -p "read_verilog -sv $1; hierarchy -top dot8; proc; opt; write_json $2"
}
case "$stage" in
  extract)
    extract reference.v ref.json
    for d in "$@"; do extract "$d/kernel.v" "$d/data.json"; done ;;
  map)
    yosys -q -p "read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB; write_verilog -noattr cells.v"
    for d in "$@"; do
      test -s "$d/proof.json"
      bash /src/docker/lab/stream.sh "$PWD/$d"
    done ;;
  route)
    for d in "$@"; do
      (cd "$d"
       cmp simulation.txt gates.txt
       sha256sum -c mapped.sha256
       openroad -no_init -no_splash -threads 4 -exit /src/docker/lab/route.tcl >route.log 2>&1
       tail -2 route.log)
    done ;;
  *) exit 2 ;;
esac
