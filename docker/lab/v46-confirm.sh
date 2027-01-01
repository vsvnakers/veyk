#!/bin/sh
# Reuse the exact same binaries and virtual CPU with a second set of orders.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  mkdir /out/confirm46
  cp /out/v46/sizes.csv /out/v46/cpu.txt /out/confirm46/
  ln -s ../v46/bin /out/confirm46/bin
  cpu=$(cat /out/confirm46/cpu.txt)
  for pair in primary:4611 repeat:4612 confirm:4613; do
    taskset -c "$cpu" python3 -B software.py /out/install/bin/veyk /out/confirm46 "${pair%:*}" "${pair#*:}" --v46
  done
  python3 -B ../v46/evaluate.py /out/confirm46 > /out/confirm46/summary.json
'
