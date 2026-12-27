class_name InputBuffer
## Remembers button presses for a moment, so pressing slightly too early still works.

const KEEP: float = 0.15

var _presses: Array[Dictionary] = []


func press(action: String, now: float) -> void:
	# Mashing one button counts as one press; different buttons queue up, such as swap then attack.
	_presses = _presses.filter(func(old: Dictionary) -> bool: return old["action"] != action)
	_presses.append({"action": action, "at": now})


## The oldest press that `allowed(action)` accepts, or "". It is then used up.
func take(now: float, allowed: Callable) -> String:
	_presses = _presses.filter(func(old: Dictionary) -> bool: return now - float(old["at"]) <= KEEP + 0.0001)
	for i: int in _presses.size():
		var action: String = _presses[i]["action"]
		if allowed.call(action):
			_presses.remove_at(i)
			return action
	return ""


func is_empty() -> bool:
	return _presses.is_empty()


func clear() -> void:
	_presses.clear()
