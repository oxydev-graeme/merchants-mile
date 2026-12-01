#!/usr/bin/env bash
# Headless trading bots: compare strategies to find dominant routes. See tools/route_sim.gd.
# tools/route_sim.sh [--seeds=1,2,3] [--days=30] [--strategies=oracle,known,loop,random]
#                    [--gold=N] [--no-upgrade] [--day-only] [--max-leg=16] [--log=<strategy>]
cd "$(dirname "$0")/.."
godot --headless --path . res://tools/route_sim.tscn -- "$@" 2>&1 | grep -v -E "^(Godot Engine|$)"
