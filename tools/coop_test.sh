#!/usr/bin/env bash
# Four copies of the game fight the same enemies through a real relay, with 100 ms of delay and 5 % lost messages, and
# must agree on which enemies died. Rounds: relay, direct (WebRTC), trial (they travel to a real fight), run (a journey through rooms), world (bands that roam an area), keeper (the game that keeps the enemies freezes,
# then is killed). Usage: [AREA=shallows] tools/coop_test.sh [round ...]. Needs Node.js and `npm ci` in server/relay.
set -uo pipefail
cd "$(dirname "$0")/.."
work="$(mktemp -d)"
port=$((20000 + RANDOM % 20000))
pids=()
trap 'kill -9 "${pids[@]}" 2>/dev/null; wait 2>/dev/null; [[ -n "${KEEP:-}" ]] && cp -r "$work" "$KEEP"; rm -rf "$work"' EXIT
PORT=$port node server/relay/server.js >"$work/relay.log" 2>&1 &
pids+=($!)

copy() {  # round, number, options
	"${GODOT:-godot}" --headless --max-fps 60 --quit-after 6000 -- auto=1 attack=1 players=4 seconds=22 lag=100 loss=5 \
		relay=ws://127.0.0.1:$port "${@:3}" >"$work/$1$2.log" 2>&1 &
	pids+=($!)
}

# Until every game that is left has told its result three times: the bots rest by then, and the last results agree. A busy
# computer may need longer to start four games, so this waits as long as it takes, but not for ever.
results() {  # round, first game that counts
	for _ in $(seq 70); do
		local ready=1
		for i in $(seq "$2" 4); do
			[[ $(grep -c '^ARENA_RESULT ' "$work/$1$i.log") -ge 3 ]] || ready=0
		done
		[[ $ready == 1 ]] && break
		sleep 1
	done
	sleep 2
}

play() {
	local round=$1 direct=1 count=4 room="" bad=0
	[[ $round == direct ]] || direct=0
	local scene=arena; [[ $round == trial ]] && scene=trial
	local more=()
	[[ $round == run || $round == world ]] && scene=journey
	[[ $round == world ]] && more=(area="${AREA:-grove}" ground=7 xp=4900)
	copy "$round" 1 "${more[@]}" scene=$scene fight=raid host=1 direct=$direct
	local keeper=$!
	for _ in $(seq 60); do
		room="$(sed -n 's/^PARTY_ROOM //p' "$work/${round}1.log")"
		[[ -n $room ]] && break
		sleep 0.25
	done
	for i in 2 3 4; do copy "$round" $i "${more[@]}" scene=$scene room="$room" direct=$direct; done
	if [[ $round == keeper ]]; then
		sleep 16 && kill -STOP $keeper  # like a hidden browser tab
		sleep 6 && kill -CONT $keeper   # it comes back and has to follow
		sleep 4 && kill -9 $keeper
	fi
	results "$round" $([[ $round == keeper ]] && echo 2 || echo 1)
	kill -9 "${pids[@]:1}" 2>/dev/null  # or they go on beside the next round and starve it
	wait "${pids[@]:1}" 2>/dev/null
	pids=("${pids[0]}")
	node tools/coop_check.mjs "$round" "$work/$round"[1-4].log || bad=1
	grep -hE "SCRIPT ERROR|signal 11" -A3 "$work/$round"*.log | head -12 | grep . && bad=1
	return $bad
}

rounds=("$@")
[[ $# == 0 ]] && rounds=(relay direct trial run world keeper)
bad=0
# One after another: twelve copies at once would starve each other of time.
for round in "${rounds[@]}"; do play "$round" || bad=1; done
exit $bad
