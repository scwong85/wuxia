#!/usr/bin/env bash
# What the website build does in a browser after the tests, to be run before a pull request: it stops at any warning.
# Usage: CHROME=/path/to/chrome tools/before_merge.sh   (needs playwright and `npm ci` in server/relay)
set -euo pipefail
cd "$(dirname "$0")/.."
tools/web.sh >/dev/null
for check in "web_check.mjs --scene proof --seconds 10 --width 640" "web_check.mjs --scene arena --seconds 20 --width 640" web_coop.mjs \
		"web_check.mjs --scene journey --seconds 15 --phone" first_steps.mjs pwa_test.mjs "carry_test.mjs build/hero.json ${GODOT:-godot}"; do
	echo "== $check"
	# shellcheck disable=SC2086
	node tools/$check | tail -n 2
done
echo "ALL PASS"
