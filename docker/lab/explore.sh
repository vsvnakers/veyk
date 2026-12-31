#!/bin/sh
# Use a successful lab run. The smoke sweep has no ORFS dependency.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
test -s "$out/dot/simulation.json"
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
xls=$(awk '$1=="xls"{print $2}' "$out/images.txt")
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
mode=${2:-search}
case "$mode" in smoke|search) ;; *) exit 2 ;; esac
period=${PERIOD:-2.0}
buffer=${BUFFER:-1}
case "$buffer" in 0|1) ;; *) exit 2 ;; esac
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -e SEARCH="$mode" -e PERIOD="$period" -e BUFFER="$buffer" \
    -e LIMIT="${LIMIT:-4}" -e OBJECTIVE="${OBJECTIVE:-area}" \
    -v "$PWD:/src:ro" -v "$out:/out" "$@"
}
start=$(date +%s)
script=/src/docker/lab/search.py
run_lab "$native" python3 -B "$script" prepare "$mode"
run_lab --platform linux/amd64 "$xls" python3 -B "$script" lower
run_lab "$native" python3 -B "$script" simulate
if [ "$mode" = smoke ]; then exit 0; fi
printf 'orfs %s\nperiod %s\nbuffer %s\n' "$orfs" "$period" "$buffer" >"$out/search/config.txt"
run_lab --platform linux/amd64 --entrypoint /bin/bash "$orfs" -ec \
  'printf "%s\n" /out/search/*/s[123] | xargs -P2 -n1 bash /src/docker/lab/stream.sh' >"$out/search/eda.txt"
echo "elapsed_seconds $(($(date +%s) - start))" >>"$out/search/config.txt"
run_lab "$native" python3 -B "$script" rank
