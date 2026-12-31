#!/bin/sh
# Run separately from the physical flow. Input is an installed lab run.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  software() {
    python3 -B software.py /out/install/bin/veyk /out/software "$@"
  }
  software build
  software primary 4501
  software repeat 4502
  python3 -B summary.py /out/software > /out/software/summary.json
'
