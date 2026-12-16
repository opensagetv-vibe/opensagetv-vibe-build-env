#!/usr/bin/env bash
set -euo pipefail
python3 "${BASH_SOURCE[0]%/*}/workspace.py" > /dev/null
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$ROOT/scripts/component-dev.sh" "$ROOT" "${1:-help}" "${@:2}"
