#!/bin/bash
set -e
set -x

echo "Installing dependencies..."
pip install -r requirements.txt
pip install --upgrade ic-basilisk

# Download CPython canister template if not present (CPython template mode is the default since v0.8.4)
BASILISK_VERSION=$(python -c "import basilisk; print(basilisk.__version__)")
TEMPLATE_DIR="$HOME/.config/basilisk/${BASILISK_VERSION}"
TEMPLATE_PATH="${TEMPLATE_DIR}/cpython_canister_template.wasm"
if [ ! -f "$TEMPLATE_PATH" ]; then
    echo "Downloading CPython canister template..."
    mkdir -p "$TEMPLATE_DIR"
    # Prefer the template attached to the installed Basilisk release (this is
    # where basilisk.find_template_wasm looks); fall back to the rolling CI asset.
    curl -fL "https://github.com/smart-social-contracts/basilisk/releases/download/v${BASILISK_VERSION}/cpython_canister_template.wasm" \
         -o "$TEMPLATE_PATH" || \
    curl -fL https://github.com/smart-social-contracts/basilisk/releases/download/cpython-wasm-3.13.0-ic1/cpython_canister_template.wasm \
         -o "$TEMPLATE_PATH"
    echo "Template downloaded: $(du -sh "$TEMPLATE_PATH" | cut -f1)"
fi

echo "Starting the local network..."
icp network start -d

echo "Deploying test canister..."
icp deploy --yes

echo "Topping up canister cycles..."
icp canister top-up test --amount 100t

echo "Running scaling suite..."
python -u entrypoint_scaling.py "$@"

echo "Stopping the local network..."
icp network stop
