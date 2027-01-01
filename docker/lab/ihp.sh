#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/yosys/bin:$base/tools/install/OpenROAD/bin:$PATH"
lib=$base/flow/platforms/ihp-sg13g2/lib/sg13g2_stdcell
export LIB=${lib}_typ_1p20V_25C.lib
yosys -q -p "read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch $LIB; write_verilog -noattr /out/cells.v"
for variant in "$@"; do
  (
    cd "/out/$variant"
    test -s proof.json
    sha256sum -c pipe.sha256
    echo "$variant"
    printf 'set_driving_cell sg13g2_buf_1\nset_load 10\n' >abc.constr
    yosys -p "read_verilog pipe.v; synth -flatten -top veyk_pipe -noabc; dfflibmap -liberty $LIB; abc -liberty $LIB -constr abc.constr; delete t:\$scopeinfo; clean -purge; read_liberty -lib -ignore_miss_func $LIB; hilomap -hicell sg13g2_tiehi L_HI -locell sg13g2_tielo L_LO; check -mapped -assert; stat -liberty $LIB; write_verilog -noattr -noexpr -nodec mapped.v" >synth.log
    openroad -no_init -no_splash -threads 4 -exit /src/docker/lab/ihp.tcl >route.log 2>&1
    for corner in slow_1p08V_125C typ_1p20V_25C fast_1p32V_m40C; do
      LIB=${lib}_$corner.lib MEASURE=1 openroad -no_init -no_splash -threads 4 -exit \
        /src/docker/lab/ihp.tcl >"$corner.log" 2>&1
      sha256sum "${lib}_$corner.lib" >"$corner.sha256"
      grep -E '^worst slack|^Total ' "$corner.log" | tail -3
    done
    sha256sum pipe.v mapped.v routed.v routed.spef drc.rpt route.log synth.log \
      *_*C.log *_*C.sha256 >analysis.sha256
  )
done
