#!/usr/bin/env bash
# Records the proof scene as numbered pictures, on a machine without a screen.
# Usage: tools/film.sh <empty folder> [frames] [scene options, such as auto=1 count=30]
set -euo pipefail
cd "$(dirname "$0")/.."
folder="$1"; frames="${2:-120}"; shift; shift || true
mkdir -p "$folder"
timeout 110 xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT:-godot}" --write-movie "$folder/f.png" --fixed-fps "${FPS:-30}" \
	--quit-after "$frames" -- "$@" 2>&1 | grep -E "ERROR|WARNING: [^C]|PROOF" -A3 || true
ls "$folder" | grep -c png
