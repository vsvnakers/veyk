#!/bin/sh
# Input is a lab installation. Optionally pass a C++ source and its top name.
set -eu
lab=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
out=$(mktemp -d "$PWD/build/lab/graph-XXXXXXXX")
echo "Veyk output: $out"
git rev-parse HEAD > "$out/commit.txt"
git status --porcelain > "$out/worktree.txt"
native=$(docker image inspect --format '{{.Id}}' veyk-graph:46)
xls=$(awk '$1=="xls"{print $2}' "$lab/images.txt")
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
printf 'native %s\nxls %s\norfs %s\n' "$native" "$xls" "$orfs" >"$out/images.txt"
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" -v "$lab/install:/install:ro" "$@"
}
flow() {
  run_lab "$native" python3 -B /src/tools/graph/flow.py "$1" "/out/$top" \
    --mode "${CUTS:-auto}" --latency "${LATENCY:-5}" --guard "${GUARD:-0.20}" \
    --growth "${GROWTH:-0.60}" --isolate "${ISOLATE:-1}" --late "${LATE:-0}" \
    --weighted "${WEIGHTED:-1}"
}
case "$#" in
  1) tops="blend delta dot8 accumulate" ;;
  3) tops=$3
     case "$tops" in ''|[0-9]*|*[!A-Za-z0-9_]*) exit 2 ;; esac ;;
  *) exit 2 ;;
esac
case "${ROUTE:-0}" in 0|1) ;; *) exit 2 ;; esac
case "${JOINT:-0}" in
  0) ;;
  1)
    seed=${SEED:-s2}
    case "$seed" in s[1-6]) ;; *) exit 2 ;; esac
    if [ "${ROUTE:-0}" != 1 ] || [ "${CUTS:-auto}" = off ]; then
      echo "JOINT requires ROUTE=1 and enabled cuts" >&2
      exit 2
    fi ;;
  *) exit 2 ;;
esac
route() {
  run_lab --platform linux/amd64 --entrypoint /bin/bash -e KMP_AFFINITY=disabled \
    -e KMP_TOPOLOGY_METHOD=flat -e OMP_NUM_THREADS=4 -e GRAPH_REPAIR="$passes" \
    -e VEYK_PATHS="${JOINT:-0}" "$orfs" /src/docker/lab/graph-route.sh "$@"
}
for top in $tops; do
  source=${2:-examples/hls/$top.cpp}
  passes=${REPAIR_PASSES:-}
  case "$passes" in *[!0-9]*|0) exit 2 ;; esac
  test -f "$source"
  run_lab -v "$PWD/$source:/input.cpp:ro" "$native" /install/bin/veyk hls /input.cpp \
    --top="$top" --emit=dslx --out="/out/$top"
  case "${CERTIFY:-xls}" in
    lean)
      run_lab --platform linux/amd64 "$xls" python3 -B /src/tools/graph/lower.py "/out/$top" ir
      run_lab "$native" python3 -B /src/tools/graph/certificate.py "/out/$top"
      run_lab --platform linux/amd64 "$xls" python3 -B /src/tools/graph/lower.py "/out/$top" emit ;;
    xls)
      run_lab --platform linux/amd64 "$xls" python3 -B -c \
        'import pathlib,runpy,sys; runpy.run_path("/src/tools/lab/veyk-lab.py")["xls"](pathlib.Path(sys.argv[1]))' "/out/$top" ;;
    *) exit 2 ;;
  esac
  flow build
  printf 'top %s\nsource %s\nrepair_passes %s\n' "$top" "$source" "${passes:-default}" >"$out/$top/config.txt"
  if [ "${JOINT:-0}" = 1 ]; then
    test -s "$out/$top/$seed/proof.json"
    route "$top/$seed"
    variants=$(run_lab "$native" python3 -B /src/tools/graph/joint.py prepare "/out/$top" \
      --seed "$seed" --control "${CONTROL:-1}" --count "${PATH_COUNT:-32}" --alternate "${ALTERNATE:-0}" \
      --latency "${LATENCY:-5}" --guard "${GUARD:-0.20}")
    # prepare prints only validated top/variant identifiers, separated by spaces.
    if [ -n "$variants" ]; then route $variants; fi
    run_lab "$native" python3 -B /src/tools/graph/joint.py finish "/out/$top" --growth "${GROWTH:-0.30}"
  elif [ "${ROUTE:-0}" = 1 ]; then
    while :; do
      variant=$(flow next)
      [ -n "$variant" ] || break
      route "$variant"
      flow record
    done
    cat "$out/$top/result.json"
  fi
done
