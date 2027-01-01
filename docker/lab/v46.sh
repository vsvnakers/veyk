#!/bin/sh
# A fresh installation and an idle host are recommended for paired measurements.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp -e CPU="${CPU:-0}" \
  -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  lab=/out/install/bin/veyk
  python3 -B software.py "$lab" /out/v46 build --v46
  echo "$CPU" >/out/v46/cpu.txt
  for pair in primary:4601 repeat:4602 confirm:4603; do
    taskset -c "$CPU" python3 -B software.py "$lab" /out/v46 "${pair%:*}" "${pair#*:}" --v46
  done
  python3 -B ../v46/evaluate.py /out/v46 > /out/v46/summary.json
'
