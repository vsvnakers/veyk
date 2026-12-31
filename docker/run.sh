#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
image=veyk-check:llvm18
if [ "${VEYK_OFFLINE:-0}" != 1 ]; then
  docker build -t "$image" -f docker/Dockerfile docker
fi
exec docker run --rm --network none --user "$(id -u):$(id -g)" \
  -e HOME=/tmp -v "$PWD:/src:ro" "$image" sh /src/docker/check.sh
