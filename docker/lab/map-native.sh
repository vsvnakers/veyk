#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
export LIB="$base/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib"
yosys -V
openroad -version
for design in plain dot; do
  cd "/out/$design"
  yosys -p "read_verilog -sv kernel.v; synth -top dot8 -noabc; abc -liberty $LIB; clean; stat -liberty $LIB; write_verilog -noattr -noexpr -nodec mapped.v" >synth.log
  openroad -no_init -no_splash -threads 1 -exit /src/docker/lab/timing.tcl >timing.log
  echo "$design"
  grep 'Chip area' synth.log
  grep 'worst slack' timing.log
done
