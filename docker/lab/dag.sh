#!/bin/sh
# F10 and H4. The optional source argument is relative to the checkout.
set -eu
lab=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
source=${2:-examples/hls/graphs.cpp}
tops=${3:-filter dotpair butterfly polynomial}
case "${NARROW:-both}" in
  both) modes="narrow full" ;; 1) modes=narrow ;; 0) modes=full ;; *) exit 2 ;;
esac
for switch in "${EXPLORE:=1}" "${ROUTE:=0}" "${COMPACT:=0}" "${NET_EQ:=0}"; do
  case "$switch" in 0|1) ;; *) exit 2 ;; esac
done
if [ "$ROUTE" = 1 ] && [ "$EXPLORE" = 0 ]; then exit 2; fi
if [ "$NET_EQ" = 1 ] && [ "$ROUTE" != 1 ]; then exit 2; fi
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/dag-XXXXXXXX")
echo "Veyk output: $out"
git rev-parse HEAD >"$out/commit.txt"
native=$(awk '$1=="native"{print $2}' "$lab/images.txt")
xls=$(awk '$1=="xls"{print $2}' "$lab/images.txt")
graph=$(docker image inspect --format '{{.Id}}' veyk-graph:50)
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
printf 'native %s\nxls %s\ngraph %s\norfs %s\n' "$native" "$xls" "$graph" "$orfs" >"$out/images.txt"
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$dir:/out" -v "$lab/install:/install:ro" "$@"
}
search() {
  run_lab "$graph" python3 -B /src/tools/graph/explore.py "$1" "/out/$top" \
    --depth "${DEPTH:-3}" --cap "${CAP:-24}" --isolate "${ISOLATE:-both}" \
    --weighted "${WEIGHTED:-1}" --max-bits "${MAX_BITS:-0}" --routes "${ROUTES:-3}" \
    --area "${AREA_WEIGHT:-1}" --power "${POWER_WEIGHT:-1}" --speed "${SPEED_WEIGHT:-1}" \
    --max-area "${MAX_AREA:-0}" --max-mw "${MAX_MW:-0}" --min-mhz "${MIN_MHZ:-0}" \
    --latency "${LATENCY:-4}" --net-equiv "$NET_EQ"
}
for mode in $modes; do
  dir="$out/$mode"
  mkdir "$dir"
  flag=""
  if [ "$mode" = narrow ]; then flag=--narrow; fi
  for top in $tops; do
    case "$top" in ''|[0-9]*|*[!A-Za-z0-9_]*) exit 2 ;; esac
    run_lab "$native" /install/bin/veyk hls "/src/$source" --top="$top" \
      --signed-graph $flag --emit=dslx --out="/out/$top"
    cp "$source" "$dir/$top/source.cpp"
    run_lab --platform linux/amd64 -w "/out/$top" -e TOP="$top" "$xls" sh -ec '
      ir_converter_main --top="$TOP" kernel.x >raw.ir
      opt_main raw.ir >opt.ir
      codegen_main --generator=combinational --use_system_verilog=false --module_name="$TOP" opt.ir >kernel.v'
    if [ "$EXPLORE" = 0 ]; then
      run_lab "$graph" python3 -B /src/tools/graph/dag.py "/out/$top"
      continue
    fi
    search prove
    candidates=$(search list)
    echo "Qualified $candidates"
    if [ "$ROUTE" = 1 ]; then
      run_lab --platform linux/amd64 --entrypoint /bin/bash -e KMP_AFFINITY=disabled \
        -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 -e COMPACT="$COMPACT" \
        "$orfs" /src/docker/lab/ihp.sh $candidates
      search finish
    fi
  done
done
