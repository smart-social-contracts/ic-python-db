#!/bin/bash

set -e
set -x

echo "Installing dependencies..."
pip install -r requirements.txt
pip install --upgrade ic-basilisk

# Download CPython canister template if not present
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

# The same list as run_test.sh: every module there runs here too, in a canister.
# A module listed here must also be imported by src/main.py.
TEST_IDS=('example_1' 'example_2' 'entity' 'mixins' 'properties' 'alias_and_properties' 'relationships' 'enhanced_relations' 'serialization' 'namespaces' 'migrations' 'database' 'audit' 'auto_register' 'schema' 'indexed_fields' 'relation_view' 'paging' 'identity' 'sorted' 'index_keys' 'index_repair')

# Upgrade the canister to the same wasm and fail unless the upgrade ran. icp
# deploy skips a wasm that is already installed unless the mode is upgrade. The
# boot time is set when main.py runs, which a real upgrade does again.
upgrade_canister() {
  BOOT_BEFORE=$(icp canister call test boot_time '()')
  icp deploy --mode upgrade --yes
  BOOT_AFTER=$(icp canister call test boot_time '()')
  if [ "$BOOT_BEFORE" == "$BOOT_AFTER" ]; then
    echo "ERROR: the canister was not upgraded (boot time $BOOT_BEFORE before and after)"
    exit 1
  fi
}

if [ $# -gt 0 ]; then
  TEST_IDS=("$@")
  echo "Running specific tests: ${TEST_IDS[@]}"
fi

# Loop through each test identifier
for TEST_ID in "${TEST_IDS[@]}"; do
  echo "Testing test_${TEST_ID} module..."

  echo "Starting the local network..."
  icp network start -d

  echo "Deploying test canister..."
  icp deploy --yes

  TEST_RESULT=$(icp canister call test run_test '("'"${TEST_ID}"'", "", "")')
  if [ "$TEST_RESULT" != '(0 : int)' ]; then
    echo "Error: test_${TEST_ID}.run() function returned unexpected result: $TEST_RESULT"
    icp network stop
    exit 1
  else
    echo "test_${TEST_ID}.run() function test passed!"

    echo "Testing upgrade persistence check..."

    echo "Getting database dump before upgrade..."
    BEFORE_UPGRADE=$(icp canister call test dump_json '()')

    echo "Upgrading canister..."
    upgrade_canister

    echo "Getting database dump after upgrade..."
    AFTER_UPGRADE=$(icp canister call test dump_json '()')

    if [ "$BEFORE_UPGRADE" != "$AFTER_UPGRADE" ]; then
      echo "ERROR: Database content changed after upgrade!"
      echo "Before: $BEFORE_UPGRADE"
      echo "After: $AFTER_UPGRADE"
      exit 1
    else
      echo "Upgrade persistence test passed! Database content maintained across upgrade."
    fi

  fi

  echo "Stopping the local network..."
  icp network stop
done

echo "Testing specific upgrade persistence check..."
echo "Starting the local network..."
icp network start -d

echo "Deploying test canister..."
icp deploy --yes

TEST_ID="upgrade_before"
TEST_RESULT=$(icp canister call test run_test '("'"${TEST_ID}"'", "", "")')
if [ "$TEST_RESULT" != '(0 : int)' ]; then
  echo "Error: test_${TEST_ID}.run() function returned unexpected result: $TEST_RESULT"
  icp network stop
  exit 1
fi

echo "Getting database dump before upgrade..."
BEFORE_UPGRADE=$(icp canister call test dump_json '()')

echo "Testing upgrade persistence check..."
echo "Upgrading canister..."
upgrade_canister

echo "Getting database dump after upgrade..."
AFTER_UPGRADE=$(icp canister call test dump_json '()')

echo "Before: $BEFORE_UPGRADE"
echo "After: $AFTER_UPGRADE"

if [ "$BEFORE_UPGRADE" != "$AFTER_UPGRADE" ]; then
  echo "ERROR: Database content changed after upgrade!"
  exit 1
fi

TEST_ID="upgrade_after"
TEST_RESULT=$(icp canister call test run_test '("'"${TEST_ID}"'", "", "")')
if [ "$TEST_RESULT" != '(0 : int)' ]; then
  echo "Error: test_${TEST_ID}.run() function returned unexpected result: $TEST_RESULT"
  exit 1
fi

echo "Upgrade persistence test passed! Database logic consistent across upgrade."

echo "Stopping the local network..."
icp network stop

echo "All done!"
