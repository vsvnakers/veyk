#!/bin/sh
# Keep the same binaries and client batches for both sets of paired timings.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
case "${2:-all}" in all|build|measure|pairs) ;; *) exit 2 ;; esac
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e CPU="${CPU:-0}" -e MODE="${2:-all}" -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  driver=/out/install/bin/veyk
  if [ "$MODE" = all ] || [ "$MODE" = build ]; then
    python3 -B software.py "$driver" /out/v48 build --v48
  fi
  if [ "$MODE" = all ] || [ "$MODE" = measure ]; then
    mkdir /out/confirm48
    cp /out/v48/sizes.csv /out/confirm48/
    ln -s ../v48/bin /out/confirm48/bin
    for dir in /out/v48 /out/confirm48; do
      seed=4800
      if [ "$dir" = /out/confirm48 ]; then seed=4810; fi
      echo "$CPU" > "$dir/cpu.txt"
      for run in primary repeat confirm; do
        seed=$((seed+1))
        taskset -c "$CPU" python3 -B software.py "$driver" "$dir" "$run" "$seed" --v48
      done
      python3 -B ../v46/evaluate.py "$dir" > "$dir/summary.json"
    done
  fi
  if [ "$MODE" = all ] || [ "$MODE" = pairs ]; then
    echo "$CPU" > /out/v48/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v48/pairs.py /out/v48 > /out/v48/pairs.json
  fi
'
