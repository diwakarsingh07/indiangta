#!/usr/bin/env bash
# Engine-free gate for a pull request: data + manifest.
# Pass --strict to fail on warnings (CI).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
python3 tools/validate_data.py "$@"
