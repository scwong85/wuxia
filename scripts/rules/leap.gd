class_name Leap
extends RefCounted
## One bound through the air: an arc between two places that takes a fixed time.

const REACH: float = 8.5  ## metres on the ground plan
const CLIMB: float = 7.0  ## how much higher it can end
const COST: float = 12.0  ## 真气
const MORE: float = 4.0  ## what each further leap in the same chain adds

var from: Vector3
var to: Vector3
var seconds: float
var high: float
var time: float = 0.0


static func between(start: Vector3, end: Vector3) -> Leap:
	var made: Leap = Leap.new()
	made.from = start
	made.to = end
	var far: float = Vector2(end.x - start.x, end.z - start.z).length()
	made.seconds = clampf(0.36 + far * 0.042 + maxf(end.y - start.y, 0.0) * 0.03, 0.4, 0.95)
	made.high = 0.7 + far * 0.13 + maxf(end.y - start.y, 0.0) * 0.25
	return made


## Dropping from an edge. Nobody is hurt by it.
static func fall(start: Vector3, floor_height: float, speed: Vector3 = Vector3.ZERO) -> Leap:
	var made: Leap = Leap.new()
	made.from = start
	made.seconds = clampf(sqrt(maxf(start.y - floor_height, 0.1) * 0.11), 0.16, 1.2)
	made.to = Vector3(start.x, floor_height, start.z) + speed * made.seconds
	made.high = 0.0
	return made


## Straight down onto the place it was heading for.
static func dive(start: Vector3, end: Vector3, time_left: float) -> Leap:
	var made: Leap = Leap.new()
	made.from = start
	made.to = end
	made.seconds = time_left
	made.high = 0.0
	return made


## Moves on and returns the new place.
func advance(delta: float) -> Vector3:
	time = minf(time + delta, seconds)
	return at(time)


func at(moment: float) -> Vector3:
	var t: float = clampf(moment / seconds, 0.0, 1.0)
	var here: Vector3 = from.lerp(to, t)
	if high <= 0.0:
		here.y = lerpf(from.y, to.y, t * t)
	else:
		here.y += 4.0 * high * t * (1.0 - t)
	return here


func over() -> bool:
	return time >= seconds


func share() -> float:
	return time / seconds
