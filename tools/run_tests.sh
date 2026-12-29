#!/usr/bin/env bash
# Runs the unit tests without a window. Give test names to run only those, for example:
#   tools/run_tests.sh track_path lap_timer
# Set GODOT to the Godot 4.8 program if "godot" isn't on the path.
set -euo pipefail
godot="${GODOT:-godot}"
cd "$(dirname "${BASH_SOURCE[0]}")/../godot"
[ -d .godot/imported ] || "$godot" --headless --path . --import
chosen=(-gdir=res://tests/unit)
if [ $# -gt 0 ]; then
	chosen=(-gconfig= "-gtest=$(printf 'res://tests/unit/test_%s.gd,' "$@" | sed 's/,$//')")
fi
exec "$godot" --headless --path . -s addons/gut/gut_cmdln.gd "${chosen[@]}" -gexit
