class_name Guide
## Leads a fighter who is moved by another game. Its place arrives only now and then, so this keeps it walking in
## between and closes the gap gently.

const AHEAD: float = 0.25  ## seconds it keeps walking on without news
const JUMP: float = 5.0  ## metres that are too far to slide

var place: Vector3 = Vector3.ZERO
var heading: Vector3 = Vector3(0, 0, 1)
var pace: Vector3 = Vector3.ZERO  ## metres per second
var calm: float = 0.0  ## seconds in which it leaves the fighter alone, after a blow this game saw first
var _age: float = 0.0


func hear(new_place: Vector3, new_heading: Vector3, new_pace: Vector3) -> void:
	place = new_place
	if new_heading.length_squared() > 0.01:
		heading = new_heading
	pace = new_pace
	_age = 0.0


func steer(who: Fighter, delta: float) -> void:
	_age += delta
	calm = maxf(calm - delta, 0.0)
	who.wish = (pace / Fighter.SPEED).limit_length(1.0)
	var gap: Vector3 = place + pace * minf(_age, AHEAD) - who.position
	if who.leap != null:
		return
	if gap.length() > JUMP:
		who.position += gap
		return
	if calm > 0.0:
		return
	var free: bool = who.state == Fighter.Kind.FREE
	who.position += gap * (1.0 - exp(-delta * (10.0 if free else 4.0)))
	if free and who.wish.length() <= 0.1:
		who.face(heading)
