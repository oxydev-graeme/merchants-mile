#!/usr/bin/env bash
# Run the headless release suites, including the real scene and indoor interactions.
# Exit code 0 = everything passed.
cd "$(dirname "$0")/.."
filter() { grep -v -E "^(Godot Engine|$)"; }
echo "== unit tests"; timeout 900 godot --headless --path . res://tests/test_runner.tscn 2>&1 | filter; a=${PIPESTATUS[0]}
echo "== smoke test"; timeout 300 godot --headless --path . res://tests/smoke_test.tscn 2>&1 | filter; b=${PIPESTATUS[0]}
echo "== merchant legacies"; timeout 360 godot --headless --path . res://tests/legacy_test.tscn 2>&1 | filter; c=${PIPESTATUS[0]}
[ "$a" = 0 ] && [ "$b" = 0 ] && [ "$c" = 0 ] || exit 1

# Godot can exit successfully after a failed GDScript assertion.
for scene in interiors village country country_controls economy_balance release_update sprite_audit alpine first_mile; do
  echo "== $scene"
  log=$(timeout 180 godot --headless --path . "res://tests/$scene.tscn" 2>&1)
  status=$?
  printf '%s\n' "$log" | filter
  if [ "$status" != 0 ] || grep -q 'SCRIPT ERROR' <<<"$log"; then exit 1; fi
done
