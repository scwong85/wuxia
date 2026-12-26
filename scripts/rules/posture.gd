class_name Posture
## 架势. It fills when a fighter is hit or parried, drains after a quiet moment and breaks when full.

const QUIET: float = 1.6
const DRAIN: float = 16.0

var most: float
var value: float = 0.0
var _quiet: float = 0.0


func _init(size: float = 100.0) -> void:
	most = size


## True when this breaks it. The bar then starts over.
func add(amount: float) -> bool:
	value += maxf(amount, 0.0)
	_quiet = QUIET
	if value < most:
		return false
	value = 0.0
	return true


func recover(delta: float) -> void:
	var over: float = delta - _quiet
	_quiet = maxf(_quiet - delta, 0.0)
	if over > 0.0:
		value = maxf(value - over * DRAIN, 0.0)
