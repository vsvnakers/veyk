#!/bin/sh
# Optional pre-layout experiment on a successful lab run directory.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
test -f "$out/dot/simulation.json"
native=$(awk '$1 == "native" {print $2}' "$out/images.txt")
xls=$(awk '$1 == "xls" {print $2}' "$out/images.txt")
orfs=openroad/orfs@sha256:4910de467a12326a2d78e0d8b8960fd75ffe5515f94bb51903cbeabf6c30da1b
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" "$@"
}
run_lab "$native" /out/install/bin/veyk hls /src/examples/hls/dot8.cpp \
  --top=dot8 --emit=dslx --out=/out/plain
cp "$out/dot/vectors.txt" "$out/plain/"
run_lab --platform linux/amd64 -w /out/plain "$xls" \
  python3 -B /src/tests/lab/xls.py /src/tools/lab/veyk-lab.py
run_lab -w /out/plain "$native" python3 -B /src/tests/lab/dot.py
run_lab --platform linux/amd64 --entrypoint /bin/bash "$orfs" /src/docker/lab/map-native.sh
