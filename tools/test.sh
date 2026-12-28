#!/usr/bin/env bash
# Runs test files in parallel, one Godot process each. Usage: tools/test.sh [name filter ...]
# A file may take 180 s: the balance files need 40 s here and up to twice that on GitHub's machines.
# --fixed-fps lets simulated time run faster than the clock while physics stays at 60 Hz.
set -uo pipefail
cd "$(dirname "$0")/.."
filters=("${@:-test_}")
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
files=()
for file in tests/unit/test_*.gd tests/integration/test_*.gd; do
	for filter in "${filters[@]}"; do [[ "$file" == *"$filter"* ]] && files+=("$file") && break; done
done
run_one() {
	local log="$2/$(basename "$1").log"
	timeout "${TEST_TIMEOUT:-180}" "${GODOT:-godot}" --headless --fixed-fps 60 -s addons/gut/gut_cmdln.gd -gconfig= -gtest="res://$1" -gexit >"$log" 2>&1
	local ended=$?
	# GUT can exit 0 when a script fails to parse, so the log decides.
	if grep -q "All tests passed" "$log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
		echo "PASS $1 ($(grep -E '^Asserts' "$log" | awk '{print $2}') asserts)"
	else
		echo "FAIL $1"
		[[ $ended == 124 ]] && echo "ran out of time after ${TEST_TIMEOUT:-180} s"
		# Script errors say more than whatever failed because of them.
		if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
			grep -E "SCRIPT ERROR|Parse Error" -A2 "$log" | grep -v "^--" | awk '!seen[$0]++' | head -24
		else
			grep -E "^- test_|Failed\]|^ +at line|Totals|^Tests|^Passing" "$log" | tail -"${TEST_TAIL:-45}"
		fi
		return 1
	fi
}
export -f run_one
printf '%s\n' "${files[@]}" | xargs -P "${JOBS:-$(nproc)}" -I{} bash -c 'run_one "$1" "$2"' _ {} "$work"
