#!/bin/sh
# From any directory: ./docker/run.sh [all|test|bench|build]
set -eu
cd "$(dirname "$0")/.."
mode=${1:-all}
case "$mode" in
  build|test|bench|all) ;;
  *) echo 'usage: run.sh [all|test|bench|build]' >&2; exit 2 ;;
esac
image=${VEYK_IMAGE:-veyk-v1:ubuntu24}
if [ "${VEYK_OFFLINE:-0}" != 1 ]; then
  docker build -t "$image" -f docker/Dockerfile docker
fi
id=$(docker image inspect --format '{{.Id}}' "$image")
[ "$mode" != build ] || exit 0
mkdir -p build/docker
out=$(mktemp -d "$PWD/build/docker/run-XXXXXXXX")
echo "Veyk output: $out"
printf '%s\n' "$id" > "$out/image.txt"
if command -v git >/dev/null && git rev-parse --verify HEAD > /dev/null 2>&1; then
  git rev-parse HEAD > "$out/commit.txt"
  git status --porcelain > "$out/worktree.txt"
fi
docker run --rm --network none --user "$(id -u):$(id -g)" \
  -e HOME=/tmp -e VEYK_REPEAT="${VEYK_REPEAT:-5}" \
  -v "$PWD:/src:ro" -v "$out:/out" "$id" /bin/sh /src/docker/check.sh "$mode"
