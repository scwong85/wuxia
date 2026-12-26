#!/usr/bin/env bash
# Lets the bot fight every encounter and prints how long it took. Simulated time runs as fast as the machine allows.
# Usage: tools/trials.sh [skill] [players the fight is scaled for] [encounter ...]
set -uo pipefail
cd "$(dirname "$0")/.."
skill="${1:-0.75}"; scale="${2:-1}"; shift 2 2>/dev/null || shift $#
fights=("$@")
[[ $# == 0 ]] && fights=($(python3 -c "import json; print(*json.load(open('data/encounters.json')))"))
one() {
	timeout 80 "${GODOT:-godot}" --headless --fixed-fps 60 --quit-after 14000 -- scene=trial auto=1 fight="$1" skill="$2" scale="$3" ${EXTRA:-} 2>&1 \
		| grep -E "TRIAL_RESULT|SCRIPT ERROR|signal 11" -A2 | head -"${LINES_EACH:-1}" | grep . || echo "$1: no result"
}
export -f one
printf '%s\n' "${fights[@]}" | xargs -P 4 -I{} bash -c 'one "$1" "$2" "$3"' _ {} "$skill" "$scale"
