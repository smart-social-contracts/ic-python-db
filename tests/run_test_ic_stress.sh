#!/bin/bash
set -e
set -x

cd "$(dirname "$0")"

echo "Running IC stress tests..."
./run_in_canister.sh entrypoint_stress.sh stress || {
    echo "❌ IC stress tests failed"
    exit 1
}

echo "✅ IC stress tests completed successfully!"
