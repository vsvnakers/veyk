#!/bin/sh
# Keep the same binaries and client batches for both sets of paired timings.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
case "${2:-all}" in all|build|measure|pairs|alternate) ;; *) exit 2 ;; esac
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e CPU="${CPU:-0}" -e COST="${COST:-on}" -e MODE="${2:-all}" -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  driver=/out/install/bin/veyk
  if [ "$MODE" = alternate ]; then
    python3 -B ../v50/build.py "$driver" /out/alternate --alternate
    echo "$CPU" > /out/alternate/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v50/alternate.py /out/alternate > /out/alternate/pairs.json
  fi
  if [ "$MODE" = all ] || [ "$MODE" = build ]; then
    python3 -B ../v50/build.py "$driver" /out/v50
  fi
  if [ "$MODE" = all ] || [ "$MODE" = measure ]; then
    mkdir /out/confirm50
    cp /out/v50/sizes.csv /out/confirm50/
    ln -s ../v50/bin /out/confirm50/bin
    for dir in /out/v50 /out/confirm50; do
      seed=5000
      if [ "$dir" = /out/confirm50 ]; then seed=5010; fi
      echo "$CPU" > "$dir/cpu.txt"
      for run in primary repeat confirm; do
        seed=$((seed+1))
        taskset -c "$CPU" python3 -B software.py "$driver" "$dir" "$run" "$seed" --v50
      done
      python3 -B ../v46/evaluate.py "$dir" > "$dir/summary.json"
    done
  fi
  if [ "$MODE" = all ] || [ "$MODE" = pairs ]; then
    echo "$CPU" > /out/v50/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v48/pairs.py /out/v50 > /out/v50/pairs.json
  fi
'
