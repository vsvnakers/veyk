#!/bin/sh
# Keep the same binaries and client batches for both sets of paired timings.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
case "${2:-all}" in all|build|measure) ;; *) exit 2 ;; esac
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e CPU="${CPU:-0}" -e MODE="${2:-all}" -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  driver=/out/install/bin/veyk
  if [ "$MODE" != measure ]; then
    python3 -B software.py "$driver" /out/v47 build --v47
  fi
  if [ "$MODE" != build ]; then
    mkdir /out/confirm47
    cp /out/v47/sizes.csv /out/confirm47/
    ln -s ../v47/bin /out/confirm47/bin
    for dir in /out/v47 /out/confirm47; do
      seed=4700
      if [ "$dir" = /out/confirm47 ]; then seed=4710; fi
      echo "$CPU" > "$dir/cpu.txt"
      for run in primary repeat confirm; do
        seed=$((seed+1))
        taskset -c "$CPU" python3 -B software.py "$driver" "$dir" "$run" "$seed" --v47
      done
      python3 -B ../v46/evaluate.py "$dir" > "$dir/summary.json"
    done
  fi
'
