class_name FightClock
## One fighter's own time. Hit-stop slows it for a moment and eases back to full speed, and it touches nobody
## else's time. A light hit only drags; a heavy one nearly stands still.

const LIGHT: float = 0.4  ## speed at the start of a light hit's stop
const HEAVY: float = 0.05

static var strength: float = 1.0  ## for the whole game: 0 turns hit-stop off

var stop_left: float = 0.0  ## seconds
var _length: float = 0.0
var _slowest: float = 1.0


## Stops do not add up, or a crowd would freeze the attacker: only a longer one replaces the running one.
func stop(ms: float, slowest: float = HEAVY) -> void:
	var wanted: float = ms * strength / 1000.0
	if wanted <= stop_left:
		return
	stop_left = wanted
	_length = wanted
	_slowest = slowest


## Turns real time into this fighter's time. The result does not depend on the frame rate.
func take(delta: float) -> float:
	var stopped: float = minf(stop_left, delta)
	if stopped <= 0.0:
		return delta
	var from: float = 1.0 - stop_left / _length
	stop_left -= stopped
	var to: float = 1.0 - stop_left / _length
	# Speed grows with the square of the time gone by, so this is its integral.
	var eased: float = _length * (1.0 - _slowest) * (to ** 3 - from ** 3) / 3.0
	return stopped * _slowest + eased + (delta - stopped)
