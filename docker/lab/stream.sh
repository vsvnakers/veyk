#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
export LIB="$base/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib"
yosys -V
openroad -version
for design in "$@"; do
  cd "$design"
  test "$(sha256sum kernel.v | cut -d' ' -f1)" = "$(cat rtl.sha256)"
  printf '%s\n' "$PERIOD" >period.txt
  grep -q '^PASS count=10225 ' simulation.txt
  yosys -p "read_verilog -formal -sv kernel.v; prep -top dot8 -flatten; async2sync; chformal -lower; sat -verify -prove-asserts -seq 3 -timeout 60" >formal.log
  grep -q 'Import proof for assert' formal.log
  grep -q 'SAT proof finished - no model found: SUCCESS' formal.log
  constraints=
  if [ "${BUFFER:-0}" = 1 ]; then
    printf 'set_driving_cell BUF_X1\nset_load 5\n' >abc.constr
    constraints="-constr abc.constr"
  fi
  yosys -p "read_verilog -sv kernel.v; synth -flatten -top dot8 -noabc; dfflibmap -liberty $LIB; abc -liberty $LIB $constraints; delete t:\$scopeinfo; clean -purge; read_liberty -lib -ignore_miss_func $LIB; hilomap -hicell LOGIC1_X1 Z -locell LOGIC0_X1 Z; check -mapped -assert; stat -liberty $LIB; write_verilog -noattr -noexpr -nodec mapped.v" >synth.log
  openroad -no_init -no_splash -threads 1 -exit /src/docker/lab/stream.tcl >timing.log 2>&1
  sha256sum mapped.v >mapped.sha256
  echo "$design"
  grep 'Chip area' synth.log
  grep 'worst slack' timing.log
done
