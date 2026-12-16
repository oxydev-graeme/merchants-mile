#!/usr/bin/env bash
# Run the headless unit tests, then the smoke test (real scene, simulated play).
# Exit code 0 = everything passed.
cd "$(dirname "$0")/.."
filter() { grep -v -E "^(Godot Engine|$)"; }
echo "== unit tests"; timeout 900 godot --headless --path . res://tests/test_runner.tscn 2>&1 | filter; a=${PIPESTATUS[0]}
echo "== smoke test"; timeout 300 godot --headless --path . res://tests/smoke_test.tscn 2>&1 | filter; b=${PIPESTATUS[0]}
echo "== merchant legacies"; timeout 360 godot --headless --path . res://tests/legacy_test.tscn 2>&1 | filter; c=${PIPESTATUS[0]}
[ "$a" = 0 ] && [ "$b" = 0 ] && [ "$c" = 0 ]
