#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
case $(docker image inspect --format '{{.Architecture}}' veyk-lab:llvm18) in
  arm64) target=linux_aarch64; sum=f19136d56bc3a5dc9af21edc88e64256c192d3f42c3e872dbeb30e392d7ad206 ;;
  amd64) target=linux; sum=6fe3ce97a58f44e2b3567d455b994eacec5bfe9ae7774f2a573444480ba813fe ;;
  *) exit 2 ;;
esac
mkdir -p build/lab/download
name=lean-4.19.0-$target
archive=build/lab/download/$name.tar.zst
if [ ! -f "$archive" ]; then
  curl -fsSL --retry 3 "https://github.com/leanprover/lean4/releases/download/v4.19.0/$name.tar.zst" -o "$archive.part"
  mv "$archive.part" "$archive"
fi
echo "$sum  $archive" | shasum -a 256 -c -
dir=$(mktemp -d "$PWD/build/lab/lean-XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
mkdir "$dir/lean"
if [ "$#" = 1 ] && [ "$1" = dag ]; then
  zstd -dc "$archive" | tar xf - --strip-components=1 -C "$dir/lean" \
    "$name/bin/cadical" "$name/lib/lean/Std"
  docker build --network none -t veyk-graph:50 -f docker/lab/dag.Dockerfile "$dir"
  exit
fi
test "$#" = 0
zstd -dc "$archive" | tar xf - --strip-components=1 -C "$dir/lean" \
  "$name/LICENSE" "$name/LICENSES" "$name/bin/lean" "$name/lib/lean/Init" \
  "$name/lib/lean/Init.olean" "$name/lib/lean/libleanshared.so" "$name/lib/lean/libleanshared_1.so" "$name/lib/lean/libInit_shared.so"
docker build --network none -t veyk-f5:4.19.0 -f docker/lab/lean.Dockerfile "$dir"
