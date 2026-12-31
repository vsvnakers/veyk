#!/bin/sh
set -eu
export VEYK_STAGE=v4
exec "$(dirname "$0")/run.sh" "$@"
