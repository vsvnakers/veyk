#!/bin/sh
# F8 and optional H3.4. Each invocation gets a new output directory.
set -eu
cd "$(dirname "$0")/../.."
case "${MODE:-wrap}" in wrap) w=16 ;; wide) w=17 ;; *) exit 2 ;; esac
case "${ROUTE:-0}" in 0|1) ;; *) exit 2 ;; esac
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/mac-XXXXXXXX")
echo "Veyk output: $out"
top=mac$w
mkdir "$out/$top"
git rev-parse HEAD >"$out/commit.txt"
graph=$(docker image inspect --format '{{.Id}}' veyk-graph:46)
xls=$(docker image inspect --format '{{.Id}}' veyk-xls:193fab4)
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
printf 'native %s\nxls %s\norfs %s\n' "$graph" "$xls" "$orfs" >"$out/images.txt"
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" "$@"
}
echo "pub fn mac(v0: s8, v1: s8, v2: s16) -> s$w { (v0 as s$w) * (v1 as s$w) + (v2 as s$w) }" >"$out/$top/kernel.x"
run_lab --platform linux/amd64 -w "/out/$top" "$xls" sh -ec '
  ir_converter_main --top=mac kernel.x >raw.ir
  opt_main raw.ir >opt.ir
  codegen_main --generator=combinational --use_system_verilog=false --module_name=mac opt.ir >kernel.v'
variants=$(run_lab "$graph" python3 -B /src/tools/graph/mac.py "/out/$top" --width "$w" \
  --depth "${DEPTH:-both}" --isolate "${ISOLATE:-both}" --timing "${TIMING:-1}")
echo "Checked $variants"
if [ "${ROUTE:-0}" = 1 ]; then
  # mac.py emits only internally generated variant identifiers.
  run_lab --platform linux/amd64 --entrypoint /bin/bash -e KMP_AFFINITY=disabled \
    -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 "$orfs" /src/docker/lab/ihp.sh $variants
  run_lab "$graph" python3 -B /src/tools/graph/ppa.py "/out/$top" --corners "${CORNERS:-all}" \
    --area "${AREA_WEIGHT:-1}" --power "${POWER_WEIGHT:-1}" --speed "${SPEED_WEIGHT:-1}" \
    --max-area "${MAX_AREA:-0}" --max-mw "${MAX_MW:-0}" --min-mhz "${MIN_MHZ:-0}" \
    --latency "${LATENCY:-3}"
fi
