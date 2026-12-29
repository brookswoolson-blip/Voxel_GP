#!/usr/bin/env bash
# Run the style check, installing the pinned gdtoolkit into a private environment the first time.
# Arguments are passed on, so "run_style.sh --fix" also reformats.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
venv="$here/.venv"
python="$venv/bin/python"
[ -d "$venv/Scripts" ] && python="$venv/Scripts/python.exe"
if ! "$python" -c "import gdtoolkit" 2>/dev/null; then
	"$(command -v python3 || command -v python)" -m venv "$venv" >&2
	[ -d "$venv/Scripts" ] && python="$venv/Scripts/python.exe"
	"$python" -m pip install --quiet --disable-pip-version-check -r "$here/requirements.txt" >&2
fi
exec "$python" "$here/check_style.py" "$@"
