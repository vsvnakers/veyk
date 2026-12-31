#!/bin/sh
# From any directory: ./docker/run.sh [all|test|bench|build]
set -eu
cd "$(dirname "$0")/.."
mode=${1:-all}
case "$mode" in
  build|test|bench|all) ;;
  *) echo 'usage: run.sh [all|test|bench|build]' >&2; exit 2 ;;
esac
stage=${VEYK_STAGE:-v1}
case "$stage" in
  v1) image=${VEYK_IMAGE:-veyk-v1:ubuntu24} ;;
  v2) image=${VEYK_IMAGE:-veyk-v2:llvm18} ;;
  v3|v4) image=${VEYK_IMAGE:-veyk-v3:llvm18} ;;
  *) echo 'VEYK_STAGE must be v1, v2, v3 or v4' >&2; exit 2 ;;
esac
if [ "${VEYK_OFFLINE:-0}" != 1 ]; then
  image_stage=$stage
  if [ "$stage" = v4 ]; then image_stage=v3; fi
  docker build --target "${image_stage}" -t "$image" -f docker/Dockerfile docker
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
  -e HOME=/tmp -e VEYK_STAGE="$stage" -e VEYK_REPEAT="${VEYK_REPEAT:-5}" \
  -v "$PWD:/src:ro" -v "$out:/out" "$id" /bin/sh /src/docker/check.sh "$mode"
