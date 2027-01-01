#!/bin/sh
# H3.5. Pass a signed.sh output containing the narrow wrap proof.
set -eu
bridge=$(cd "$1/narrow/mac" && pwd)
cd "$(dirname "$0")/../.."
for switch in "${COMPACT:=1}" "${MULTI_RC:=1}" "${VCD:=1}" "${SEARCH:=1}"; do
  case "$switch" in 0|1) ;; *) exit 2 ;; esac
done
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/pareto-XXXXXXXX")
echo "Veyk output: $out"
git rev-parse HEAD >"$out/commit.txt"
graph=$(docker image inspect --format '{{.Id}}' veyk-graph:46)
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
printf 'graph %s\norfs %s\n' "$graph" "$orfs" >"$out/images.txt"
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" -v "$bridge:/bridge:ro" "$@"
}
physical() {
  run_lab --platform linux/amd64 --entrypoint /bin/bash -e KMP_AFFINITY=disabled \
    -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 -e COMPACT="$COMPACT" \
    -e MULTI_RC="$MULTI_RC" -e VEYK_VCD="$activity" "$orfs" "$@"
}
run_lab "$graph" python3 -B /src/tools/graph/workload.py restore /out \
  --bridge /bridge --compact "$COMPACT"
ref="ref/s1i0 ref/s1i1 ref/s2i0 ref/s2i1"
extra=""
if [ "$COMPACT" = 1 ]; then extra="compact/s1i0 compact/s1i1 compact/s2i0 compact/s2i1"; fi
activity=0
physical /src/docker/lab/ihp.sh $extra
run_lab "$graph" python3 -B /src/tools/graph/workload.py capture /out \
  --compact "$COMPACT" --multiple "$MULTI_RC" --vcd "$VCD"
activity=$VCD
physical /src/docker/lab/scenarios.sh $ref $extra
run_lab "$graph" python3 -B /src/tools/graph/pareto.py /out --search "$SEARCH" \
  --compact "$COMPACT" --multiple "$MULTI_RC" --vcd "$VCD" \
  --area "${AREA_WEIGHT:-1}" --power "${POWER_WEIGHT:-1}" --speed "${SPEED_WEIGHT:-1}" \
  --max-area "${MAX_AREA:-0}" --max-mw "${MAX_MW:-0}" --min-mhz "${MIN_MHZ:-0}" \
  --latency "${LATENCY:-3}" --depth "${DEPTH:-both}" --isolate "${ISOLATE:-both}"
