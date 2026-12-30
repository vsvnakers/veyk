#!/bin/sh
set -eu
export VEYK_STAGE=v2
exec "$(dirname "$0")/run.sh" "$@"
