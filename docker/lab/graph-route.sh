#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
export LIB="$base/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib"
export VEYK_GRAPH=1 PERIOD=2.0
if [[ -n "${GRAPH_REPAIR:-}" ]]; then export REPAIR_PASSES="$GRAPH_REPAIR"; fi
yosys -q -p "read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB; write_verilog -noattr /out/cells.v"
for variant in "$@"; do
  (
    cd "/out/$variant"
    test -s proof.json
    sha256sum -c pipe.sha256
    printf 'set_driving_cell BUF_X1\nset_load 5\n' >abc.constr
    yosys -p "read_verilog pipe.v; synth -flatten -top veyk_pipe -noabc; dfflibmap -liberty $LIB; abc -liberty $LIB -constr abc.constr; delete t:\$scopeinfo; clean -purge; read_liberty -lib -ignore_miss_func $LIB; hilomap -hicell LOGIC1_X1 Z -locell LOGIC0_X1 Z; check -mapped -assert; stat -liberty $LIB; write_verilog -noattr -noexpr -nodec mapped.v" >synth.log
    sha256sum mapped.v >mapped.sha256
    openroad -no_init -no_splash -threads 4 -exit /src/docker/lab/route.tcl >route.log 2>&1
    echo "$variant"
    tail -2 route.log
  )
done
