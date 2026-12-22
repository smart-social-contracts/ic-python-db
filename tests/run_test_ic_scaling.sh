#!/bin/bash
set -e
set -x

cd "$(dirname "$0")"

echo "Running the canister scaling suite..."
./run_in_canister.sh entrypoint_scaling.sh "$@" || {
    echo "❌ Scaling suite failed"
    exit 1
}

echo "✅ Scaling suite completed successfully!"
