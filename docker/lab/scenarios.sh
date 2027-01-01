#!/bin/bash
set -euo pipefail
base=/OpenROAD-flow-scripts
export PATH="$base/tools/install/OpenROAD/bin:$PATH" MEASURE=1
lib=$base/flow/platforms/ihp-sg13g2/lib/sg13g2_stdcell
views=(nom)
if [[ "$MULTI_RC" = 1 ]]; then views=(low nom high); fi
for path in "$@"; do
  (
    cd "/out/$path"
    sha256sum -c --status analysis.sha256
    for corner in slow_1p08V_125C typ_1p20V_25C fast_1p32V_m40C; do
      sha256sum -c --status "$corner.sha256"
      for rc in "${views[@]}"; do
        LIB=${lib}_$corner.lib VEYK_RC="$rc" openroad -no_init -no_splash -threads 2 \
          -exit /src/docker/lab/ihp.tcl >"$rc-$corner.log" 2>&1
      done
    done
    sha256sum routed.v sobel.hex *.spef *-*.log >scenarios.sha256
    if [[ "$VEYK_VCD" = 1 ]]; then sha256sum trace.vcd >>scenarios.sha256; fi
    echo "Measured $path"
  )
done
