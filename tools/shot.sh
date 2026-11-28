#!/usr/bin/env bash
# Take an in-game screenshot. Usage: tools/shot.sh name [game args...]
# Example: tools/shot.sh night --seed=777 --hour=22 --offset=12,0 --mobs=4
# Saves screenshots/<name>.png. Opens a window briefly (needs a display).
cd "$(dirname "$0")/.." && mkdir -p screenshots
name="$1"; shift
timeout 60 godot --path . -- "$@" --shot="$PWD/screenshots/$name.png" 2>&1 | grep -E "screenshot|ERROR|SCRIPT" 
