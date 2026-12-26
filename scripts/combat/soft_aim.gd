class_name SoftAim
## Turns an attack gently towards the nearest target in the direction the player aims.

const REACH: float = 4.5
const CONE: float = 50.0  ## degrees to each side in which a target counts
const TURN: float = 35.0  ## the most it corrects


## {"facing": Vector2, "distance": metres to the chosen target, or INF}
static func pick(from: Vector2, aim: Vector2, targets: PackedVector2Array, reach: float = REACH) -> Dictionary:
	aim = aim.normalized()
	var best: float = INF
	var found: Dictionary = {"facing": aim, "distance": INF}
	for target: Vector2 in targets:
		var way: Vector2 = target - from
		var off: float = absf(rad_to_deg(aim.angle_to(way)))
		if way.length() > reach or way.length() < 0.01 or off > CONE:
			continue
		# A target straight ahead beats one that is slightly nearer but off to the side.
		var cost: float = way.length() + off * 0.03
		if cost < best:
			best = cost
			var turn: float = clampf(aim.angle_to(way), -deg_to_rad(TURN), deg_to_rad(TURN))
			found = {"facing": aim.rotated(turn), "distance": way.length()}
	return found
