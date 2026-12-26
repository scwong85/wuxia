class_name HitResolver
## Settles an open hit window: who is touched, what it does and who hears about it.


## `report(hit)` hears of every hit and parry, so the other games can be told.
static func resolve(attacker: Fighter, window: Dictionary, targets: Array[Fighter], report: Callable = Callable()) -> void:
	var move: Dictionary = window["move"]
	var facing: Vector3 = attacker.facing()
	var id: String = attacker.form.id if attacker.form != null else ""
	for target: Fighter in targets:
		if target == attacker or window["touched"].has(target) or not target.alive():
			continue
		if not HitShapes.touches(move["shape"], Fighter.flat(attacker.position), Fighter.flat(facing), Fighter.flat(target.position), Fighter.RADIUS):
			continue
		var away: Vector3 = target.position - attacker.position
		away.y = 0.0
		away = (away.normalized() * 0.6 + facing).normalized()
		var last: bool = attacker.form == null or window == attacker.form.windows[-1]
		var hit: Dictionary = settle(attacker, target, move, away, last)
		if hit["result"] == "miss":
			continue
		window["touched"][target] = true
		if hit["result"] == "dodge":
			continue
		hit["id"] = id
		hit["window"] = window["index"]
		if report.is_valid():
			report.call(hit)
		if hit["result"] == "parry":
			return


## One touch, wherever it was seen. Returns the hit with its `result`.
static func settle(attacker: Fighter, target: Fighter, move: Dictionary, away: Vector3, last: bool) -> Dictionary:
	var hit: Dictionary = {
		"attacker": attacker, "target": target, "move": move, "direction": away, "family": attacker.family(),
		"heavy": bool(move.get("heavy", false)), "at": target.position + Vector3(0, 1.15, 0), "last": last,
		"result": target.receive(attacker, move, away),
	}
	match hit["result"]:
		"miss", "dodge":
			return hit
		"parry":
			parry(attacker, target, hit)
			return hit
	# The quick hits inside a flurry flow on; only its last hit bites.
	if last:
		var stop: float = StyleData.hit_stop(move, attacker.family())
		var slowest: float = FightClock.HEAVY if hit["heavy"] else FightClock.LIGHT
		attacker.clock.stop(stop, slowest)
		target.clock.stop(stop, slowest)
	Events.hit_landed.emit(hit)
	match hit["result"]:
		"break":
			Events.posture_broken.emit(target)
		"finish":
			Events.finished.emit(hit)
			Events.felled.emit(target)
		"fell":
			Events.felled.emit(target)
	return hit


## `target` turned the blow of `attacker` away. True when that broke the attacker's posture.
static func parry(attacker: Fighter, target: Fighter, hit: Dictionary = {}) -> bool:
	hit.merge({"attacker": attacker, "target": target, "direction": (target.position - attacker.position).normalized(), "result": "parry"})
	hit["at"] = (attacker.position + target.position) * 0.5 + Vector3(0, 1.3, 0)
	attacker.clock.stop(110.0)
	target.clock.stop(70.0)
	hit["broke"] = attacker.was_parried(target)
	Events.parried.emit(hit)
	if hit["broke"]:
		Events.posture_broken.emit(attacker)
	return hit["broke"]
