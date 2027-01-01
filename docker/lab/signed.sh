#!/bin/sh
# Rebuild the C++ -> DSLX -> XLS -> Verilog chain for each requested contract.
set -eu
lab=$(cd "$1" && pwd)
cd "$(dirname "$0")/../.."
mkdir -p build/lab
out=$(mktemp -d "$PWD/build/lab/signed-XXXXXXXX")
echo "Veyk output: $out"
git rev-parse HEAD >"$out/commit.txt"
native=$(awk '$1=="native"{print $2}' "$lab/images.txt")
xls=$(awk '$1=="xls"{print $2}' "$lab/images.txt")
graph=$(docker image inspect --format '{{.Id}}' veyk-graph:46)
printf 'native %s\nxls %s\ngraph %s\n' "$native" "$xls" "$graph" >"$out/images.txt"
run_lab() {
  docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
    -v "$PWD:/src:ro" -v "$out:/out" -v "$lab/install:/install:ro" "$@"
}
case "${NARROW:-both}" in
  0) modes=full ;; 1) modes=narrow ;; both) modes="full narrow" ;; *) exit 2 ;;
esac
tops=""
for option in "${WRAP:-1}" "${SATURATE:-1}" "${OVERFLOW:-1}"; do
  case "$option" in 0|1) ;; *) exit 2 ;; esac
done
if [ "${WRAP:-1}" = 1 ]; then tops=mac; fi
if [ "${SATURATE:-1}" = 1 ]; then tops="$tops saturate"; fi
if [ "${OVERFLOW:-1}" = 1 ]; then tops="$tops overflowed"; fi
test -n "$tops"
for mode in $modes; do
  flag=""
  if [ "$mode" = narrow ]; then flag=--narrow; fi
  for top in $tops; do
    d="/out/$mode/$top"
    run_lab "$native" /install/bin/veyk hls /src/examples/hls/signed.cpp --signed-mac \
      --top="$top" $flag --emit=dslx --out="$d"
    cp examples/hls/signed.cpp "$out/$mode/$top/source.cpp"
    run_lab --platform linux/amd64 -w "$d" -e TOP="$top" "$xls" sh -ec '
      ir_converter_main --top="$TOP" kernel.x >raw.ir
      opt_main raw.ir >opt.ir
      codegen_main --generator=combinational --use_system_verilog=false --module_name="$TOP" opt.ir >kernel.v'
  done
  run_lab "$graph" python3 -B /src/tools/graph/bridge.py "/out/$mode" --tops $tops
done
run_lab "$native" sh -ec '
  for change in "s/signed char/unsigned char/g" "s/a \* b/b * b/g" "s/const int/const short/g"; do
    sed "$change" /src/examples/hls/signed.cpp >/tmp/bad.cpp
    if /install/bin/veyk-model signed /tmp/bad.cpp mac >/dev/null 2>&1; then exit 1; fi
  done'
