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
    python3 -B software.py "$driver" /out/v49 build --v49
  fi
  if [ "$MODE" = all ] || [ "$MODE" = measure ]; then
    mkdir /out/confirm49
    cp /out/v49/sizes.csv /out/confirm49/
    ln -s ../v49/bin /out/confirm49/bin
    for dir in /out/v49 /out/confirm49; do
      seed=4900
      if [ "$dir" = /out/confirm49 ]; then seed=4910; fi
      echo "$CPU" > "$dir/cpu.txt"
      for run in primary repeat confirm; do
        seed=$((seed+1))
        taskset -c "$CPU" python3 -B software.py "$driver" "$dir" "$run" "$seed" --v49
      done
      python3 -B ../v46/evaluate.py "$dir" > "$dir/summary.json"
    done
  fi
  if [ "$MODE" = all ] || [ "$MODE" = pairs ]; then
    echo "$CPU" > /out/v49/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v48/pairs.py /out/v49 > /out/v49/pairs.json
  fi
'
