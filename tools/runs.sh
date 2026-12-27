#!/usr/bin/env bash
# Lets the bot play whole runs with a new hero and prints what came of them.
# Usage: tools/runs.sh "school=qingyan seed=7" "school=wudeng seed=8 tier=2" ...
cd "$(dirname "$0")/.."
one() {
	timeout 110 "${GODOT:-godot}" --headless --fixed-fps 60 --quit-after ${FRAMES:-40000} -- scene=journey auto=1 $1 2>&1 \
		| grep -E "RUN_RESULT|SCRIPT ERROR|signal 11|^ERROR" -A3 | grep -v "leaked\|resources still\|cleanup\|clear (core" | grep RUN_RESULT -A"$((${LINES_EACH:-1} - 1))" | grep . | sed "s/^/$1: /" || echo "$1: no result"
}
export -f one
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'one "$1"' _ {}
