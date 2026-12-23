#!/bin/bash
set -e
set -x

cd "$(dirname "$0")"

echo "Running tests..."
./run_in_canister.sh entrypoint.sh "$@" || {
    echo "❌ Tests failed"
    exit 1
}

echo "✅ All tests passed successfully!"
