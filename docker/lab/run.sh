#!/bin/sh
# Native compiler, isolated x86-64 XLS, then native RTL simulation.
set -eu
cd "$(dirname "$0")/../.."
if [ "${VEYK_OFFLINE:-0}" != 1 ]; then
  ./docker/lab/build.sh
fi
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/run-XXXXXXXX")
echo "Veyk output: $out"
native=$(docker image inspect --format '{{.Id}}' veyk-lab:llvm18)
xls=$(docker image inspect --format '{{.Id}}' veyk-xls:193fab4)
printf 'native %s\nxls %s\n' "$native" "$xls" >"$out/images.txt"
if git rev-parse --verify HEAD > /dev/null 2>&1; then
  git rev-parse HEAD >"$out/commit.txt"
  git status --porcelain >"$out/worktree.txt"
fi
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" "$@"
}
run_lab "$native" sh /src/docker/lab/native.sh
run_lab --platform linux/amd64 -w /out/dot "$xls" \
  python3 -B /src/tests/lab/xls.py /src/tools/lab/veyk-lab.py
run_lab -w /out/dot "$native" python3 -B /src/tests/lab/dot.py
./docker/lab/explore.sh "$out" smoke
