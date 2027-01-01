#!/bin/sh
# Select contracts independently, always keeping translation verification on.
set -eu
tops=""
case "${SATURATE:-1}" in 0) ;; 1) tops="satmix satprod" ;; *) exit 2 ;; esac
case "${OVERFLOW:-1}" in 0) ;; 1) tops="$tops flagmix flagprod" ;; *) exit 2 ;; esac
[ -n "$tops" ] || exit 2
EXPLORE=0 exec "$(dirname "$0")/dag.sh" "$1" examples/hls/bounded.cpp "$tops"
