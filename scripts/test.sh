#!/usr/bin/env bash
# Runs every test headless. Usage: GODOT_BIN=/path/to/godot scripts/test.sh [extra gdUnit4 args]
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GODOT_BIN:?Set GODOT_BIN to a Godot 4.7.1 binary}"
"$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
./addons/gdUnit4/runtest.sh --godot_binary "$GODOT_BIN" --headless --ignoreHeadlessMode -a res://test "$@"
