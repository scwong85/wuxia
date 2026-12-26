extends InnerArt
## 流岚诀: an afterimage repeats part of each hit a moment later. Cancels come earlier; the data says how much.

const AFTER: float = 0.16

var _coming: Array[Dictionary] = []


func hit_landed(hit: Dictionary) -> void:
	_coming.append({"in": AFTER, "target": hit["target"], "direction": hit["direction"], "share": float(hit["move"]["damage"]) * float(rule["echo"])})


func tick(delta: float) -> void:
	for one: Dictionary in _coming.duplicate():
		one["in"] -= delta
		if one["in"] > 0.0:
			continue
		_coming.erase(one)
		if is_instance_valid(one["target"]) and one["target"].alive():
			who.show_art("echo", one["target"].position, one["direction"], 0.7)
			strike("echo", one["target"], one["direction"], one["share"])
