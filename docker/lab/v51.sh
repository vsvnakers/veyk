#!/bin/sh
# Keep the same binaries and client batches for both sets of paired timings.
set -eu
out=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
native=$(awk '$1=="native"{print $2}' "$out/images.txt")
case "${2:-all}" in all|build|measure|pairs|alternate|recheck) ;; *) exit 2 ;; esac
docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -e CPU="${CPU:-0}" -e MODE="${2:-all}" -v "$PWD:/src:ro" -v "$out:/out" "$native" sh -ec '
  cd /src/benchmarks/v45
  driver=/out/install/bin/veyk
  if [ "$MODE" = recheck ]; then
    taskset -c "$CPU" python3 -B ../v51/recheck.py /out "$CPU"
  fi
  if [ "$MODE" = alternate ]; then
    python3 -B ../v50/build.py "$driver" /out/alternate --alternate --v51
    echo "$CPU" > /out/alternate/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v50/alternate.py /out/alternate > /out/alternate/pairs.json
  fi
  if [ "$MODE" = all ] || [ "$MODE" = build ]; then
    python3 -B ../v50/build.py "$driver" /out/v51 --v51
  fi
  if [ "$MODE" = all ] || [ "$MODE" = measure ]; then
    mkdir /out/confirm51
    cp /out/v51/sizes.csv /out/confirm51/
    ln -s ../v51/bin /out/confirm51/bin
    for dir in /out/v51 /out/confirm51; do
      seed=5100
      if [ "$dir" = /out/confirm51 ]; then seed=5110; fi
      echo "$CPU" > "$dir/cpu.txt"
      for run in primary repeat confirm; do
        seed=$((seed+1))
        taskset -c "$CPU" python3 -B software.py "$driver" "$dir" "$run" "$seed" --v51
      done
      python3 -B ../v46/evaluate.py "$dir" > "$dir/summary.json"
    done
  fi
  if [ "$MODE" = all ] || [ "$MODE" = pairs ]; then
    echo "$CPU" > /out/v51/pairs-cpu.txt
    taskset -c "$CPU" python3 -B ../v48/pairs.py /out/v51 > /out/v51/pairs.json
  fi
'
