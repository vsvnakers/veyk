#!/bin/sh
# Run in the offline container with the installed LLVM 18 tools.
set -eu
driver=$1
bench=$2
python3 -B benchmarks/v4/measure.py "$driver" "$bench"
python3 -B benchmarks/v4/coverage.py "$driver" "$bench"
python3 -B benchmarks/v4/verify.py "$bench"
