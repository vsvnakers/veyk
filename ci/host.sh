#!/bin/bash
# Keep build and installation directories separate even on a shared runner.
set -euo pipefail
preset=$1
prefix="$RUNNER_TEMP/veyk-$preset"
cmake --preset "$preset"
cmake --build --preset "$preset"
if ! ctest --preset "$preset" --no-tests=error --parallel 4; then
  failures="build/$preset/Testing/Temporary/LastTestsFailed.log"
  if [ -f "$failures" ]; then
    while IFS=: read -r number name; do
      echo "::error title=CTest $preset failure::$name"
    done < "$failures"
  fi
  exit 1
fi
cmake --install "build/$preset" --prefix "$prefix"
"$prefix/bin/veyk" doctor
"$prefix/bin/veyk" -std=c++20 examples/hello.cpp -o "$prefix/hello"
"$prefix/hello"
