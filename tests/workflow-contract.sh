#!/usr/bin/env bash
set -euo pipefail
build_env="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 -B "$build_env/tests/test_stock_workspace_layout.py"
python3 -B "$build_env/tests/test_stock_workflow.py"
python3 -B "$build_env/tests/test_runtime_zip_retirement.py"
echo 'PASS: stock-only workspace/component workflow contracts'
