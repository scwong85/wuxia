class_name FormClock
## Runs through one move: which hit windows are open and how far the dash has come.

var move: Dictionary
var id: String = ""
var ms: float = 0.0
var dash: float  ## metres, which soft aim may shorten
var windows: Array[Dictionary] = []


func _init(new_move: Dictionary) -> void:
	move = new_move
	dash = float(move["dash"]["metres"])
	var times: Array = move["hitWindowsMs"]
	for i: int in times.size():
		var hit: Dictionary = move
		if i == times.size() - 1 and move.has("final"):
			hit = move.duplicate()
			hit.merge(move["final"], true)
		windows.append({"from": float(times[i][0]), "to": float(times[i][1]), "move": hit, "touched": {}, "swung": false, "index": i})


## Moves on by `step` ms. Returns the windows that were open at any moment of it, even if the step jumps over one.
func advance(step: float) -> Array[Dictionary]:
	var before: float = ms
	ms += step
	var open: Array[Dictionary] = []
	for window: Dictionary in windows:
		if before < window["to"] and ms >= window["from"]:
			open.append(window)
	return open


## How much of the dash was covered between two times, in metres.
func dash_between(before: float, after: float) -> float:
	var from: float = float(move["dash"]["fromMs"])
	var to: float = float(move["dash"]["toMs"])
	return dash * (smoothstep(from, to, after) - smoothstep(from, to, before))


func over() -> bool:
	return ms >= float(move["lengthMs"])
