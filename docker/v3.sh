#!/bin/sh
set -eu
export VEYK_STAGE=v3
exec "$(dirname "$0")/run.sh" "$@"
