#!/bin/bash
set -e
set -x

cd "$(dirname "$0")"

echo "Running benchmarks..."
./run_in_canister.sh entrypoint_benchmark.sh || {
    echo "❌ Benchmarks failed"
    exit 1
}

echo "✅ Benchmarks completed successfully!"
