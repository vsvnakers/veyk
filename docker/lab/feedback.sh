#!/bin/sh
# Retime the routed V4.4 winner. CUTS, ISOLATE and budgets are independent.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/feedback-XXXXXXXX")
echo "Veyk output: $out"
git rev-parse HEAD >"$out/commit.txt"
git status --porcelain >"$out/worktree.txt"
native=$(docker image inspect --format '{{.Id}}' veyk-f5:4.19.0)
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
printf 'lean %s\norfs %s\n' "$native" "$orfs" >"$out/images.txt"
base=${1:-$PWD/benchmarks/reference/v44-linux-aarch64}
base=$(cd "$base" && pwd)
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" -v "$base:/baseline:ro" "$@"
}
native_stage() {
  run_lab "$native" python3 -B /src/tools/feedback/run.py "$@"
}
backend() {
  run_lab --platform linux/amd64 --entrypoint /bin/bash -e PERIOD=2.0 -e BUFFER=1 \
    -e KMP_AFFINITY=disabled -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 \
    -w "/out/$folder" "$orfs" /src/docker/lab/feedback-native.sh "$1" $cuts
}
round() {
  folder=$1
  cuts=$(native_stage prepare --out "/out/$folder" --baseline /baseline \
    --cuts "$2" --isolate "$3" --guard "${GUARD:-0.15}")
  if [ -n "$cuts" ]; then
    echo "Cuts ($folder): $cuts"
    backend extract
    native_stage prove --out "/out/$folder"
    backend map
    native_stage gate --out "/out/$folder"
    backend route
  fi
  native_stage select --out "/out/$folder" --growth "${GROWTH:-0.20}" --latency "${LATENCY:-3}"
}
case "${ISOLATE:-auto}" in
  auto)
    round loop "${CUTS:-mul,pair}" 0
    retry=$(native_stage retry)
    if [ -n "$retry" ]; then round isolated "$retry" 1; fi ;;
  0|1) round loop "${CUTS:-mul,pair}" "$ISOLATE" ;;
  *) exit 2 ;;
esac
native_stage final --growth "${GROWTH:-0.20}" --latency "${LATENCY:-3}"
