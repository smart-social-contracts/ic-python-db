#!/bin/bash
# Run one IC suite (entrypoint.sh, entrypoint_stress.sh, ...) on a local icp-cli network.
# Usage: ./run_in_canister.sh <entrypoint> [args...]
#
# The canister is built from a copy of tests/ with ic_python_db inside src/, so the
# package is part of the canister's sources. The copy is its own icp project, so its
# network stops and goes away with it.
set -e

ENTRYPOINT=$1
shift
HERE=$(cd "$(dirname "$0")" && pwd)
WORKDIR=$(mktemp -d)

cleanup() {
    (cd "$WORKDIR" && icp network stop >/dev/null 2>&1) || true
    rm -rf "$WORKDIR"
}
trap cleanup EXIT

cp -r "$HERE/src" "$HERE/icp.yaml" "$HERE"/entrypoint*.sh "$HERE"/entrypoint*.py "$HERE/../requirements.txt" "$WORKDIR/"
rm -rf "$WORKDIR/src/ic_python_db"
cp -r "$HERE/../ic_python_db" "$WORKDIR/src/ic_python_db"

cd "$WORKDIR"
"./$ENTRYPOINT" "$@"
