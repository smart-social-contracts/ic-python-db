# Agent rules

- **Size:** max 102 files and 12,470 lines of code in the whole repo. Files are all files in git. Lines are code and tests, without blank lines, comments, lockfiles and generated files.
- **Tests:** `cd tests && ./run_test.sh`; from the root, `python -m pytest tests/src/tests/test_context.py tests/src/tests/test_hooks.py tests/test_check_release_tag.py --no-cov` and `./run_linters.sh`. The canister tests are in `.github/workflows/test_ic.yml`.
