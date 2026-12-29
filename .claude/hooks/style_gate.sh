#!/usr/bin/env bash
# Runs when Claude is about to finish. It reformats the GDScript, then checks every style rule.
# Exit code 2 stops Claude from finishing and hands it the list of problems to fix.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if report="$("$root/tools/style/run_style.sh" --fix 2>&1)"; then
	exit 0
fi
{
	echo "The GDScript in godot/ does not meet the style rules in CLAUDE.md. Fix these, then finish:"
	echo "$report" | tail -n 80
} >&2
exit 2
