#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
if [ "${VEYK_REUSE_BASE:-0}" != 1 ]; then
  ./docker/v4.sh build
fi
mkdir -p build/lab/download
fetch() {
  file="build/lab/download/$1.tar.gz"
  if [ ! -f "$file" ]; then
    curl --fail --location --retry 3 "$2" -o "$file.part"
    mv "$file.part" "$file"
  fi
}
fetch alive https://codeload.github.com/AliveToolkit/alive2/tar.gz/2547695358b01758a01f4bdab2ced70178189074
fetch xls https://github.com/google/xls/releases/download/v0.0.0-11613-g193fab4ef/xls-v0.0.0-11613-g193fab4ef-linux-x64.tar.gz
docker build --platform linux/amd64 -t veyk-xls:193fab4 -f docker/lab/xls.Dockerfile build/lab/download
docker build -t veyk-lab:llvm18 -f docker/lab/Dockerfile build/lab/download
