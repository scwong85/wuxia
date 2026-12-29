class_name FightClock
## One fighter's own time. Hit-stop slows it for a moment and eases back to full speed, and it touches nobody
## else's time. A light hit only drags; a heavy one nearly stands still.

const LIGHT: float = 0.4  ## speed at the start of a light hit's stop
const HEAVY: float = 0.05

const LATELY: float = 0.2  ## seconds of stops that a hero bears in a row
const RESTS: float = 0.12  ## how much of that comes back each second

static var strength: float = 1.0  ## for the whole game: 0 turns hit-stop off

var stop_left: float = 0.0  ## seconds
var _tired: float = 0.0  ## seconds of stops not long ago
var _length: float = 0.0
var _slowest: float = 1.0


## Stops do not add up, or a crowd would freeze the attacker: only a longer one replaces the running one.
## With `tires`, one after the other gets shorter too: in a crowd a row of them looks like slow motion.
func stop(ms: float, slowest: float = HEAVY, tires: bool = false) -> void:
	var wanted: float = ms * strength / 1000.0
	if tires:
		wanted = minf(wanted, stop_left + maxf(LATELY * maxf(strength, 1.0) - _tired, 0.0))
	if wanted <= stop_left:
		return
	_tired += wanted - stop_left
	stop_left = wanted
	_length = wanted
	_slowest = slowest


## Turns real time into this fighter's time. The result does not depend on the frame rate.
func take(delta: float) -> float:
	_tired = maxf(_tired - RESTS * delta, 0.0)
	var stopped: float = minf(stop_left, delta)
	if stopped <= 0.0:
		return delta
	var from: float = 1.0 - stop_left / _length
	stop_left -= stopped
	var to: float = 1.0 - stop_left / _length
	# Speed grows with the square of the time gone by, so this is its integral.
	var eased: float = _length * (1.0 - _slowest) * (to ** 3 - from ** 3) / 3.0
	return stopped * _slowest + eased + (delta - stopped)
