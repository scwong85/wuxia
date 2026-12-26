class_name FightClock
## One fighter's own time. Hit-stop slows it almost to nothing, and nobody else's.

const SLOW: float = 0.03

var stop_left: float = 0.0  ## seconds


## Two stops at once do not add up, or a crowd would freeze the attacker.
func stop(ms: float) -> void:
	stop_left = maxf(stop_left, ms / 1000.0)


## Turns real time into this fighter's time.
func take(delta: float) -> float:
	var stopped: float = minf(stop_left, delta)
	stop_left -= stopped
	return stopped * SLOW + (delta - stopped)
