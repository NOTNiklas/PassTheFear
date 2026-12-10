#!/usr/bin/env bash
# Imports the project headless and runs tests/run_tests.tscn (compile check + unit tests).
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/godot}"
cd "$ROOT"
timeout 600 "$GODOT" --headless --path . --import >/dev/null 2>&1
timeout 600 "$GODOT" --headless --path . res://tests/run_tests.tscn 2>&1 | grep -vE "^Godot Engine|^$"
exit ${PIPESTATUS[0]}
