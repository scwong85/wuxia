class_name HitResolver
## Settles an open hit window: who is touched, what it does and who hears about it.


static func resolve(attacker: Fighter, window: Dictionary, targets: Array[Fighter]) -> void:
	var move: Dictionary = window["move"]
	var facing: Vector3 = attacker.facing()
	for target: Fighter in targets:
		if target == attacker or window["touched"].has(target) or not target.alive():
			continue
		if not HitShapes.touches(move["shape"], Fighter.flat(attacker.position), Fighter.flat(facing), Fighter.flat(target.position), Fighter.RADIUS):
			continue
		var away: Vector3 = target.position - attacker.position
		away.y = 0.0
		away = (away.normalized() * 0.6 + facing).normalized()
		var result: String = target.receive(attacker, move, away)
		if result == "miss":
			continue
		window["touched"][target] = true
		if result == "dodge":
			continue
		var stop: float = StyleData.hit_stop(move, attacker.family())
		var hit: Dictionary = {
			"attacker": attacker, "target": target, "move": move, "direction": away, "family": attacker.family(),
			"heavy": bool(move.get("heavy", false)), "at": target.position + Vector3(0, 1.15, 0), "result": result,
			"last": attacker.form == null or window == attacker.form.windows[-1],
		}
		if result == "parry":
			hit["at"] = (attacker.position + target.position) * 0.5 + Vector3(0, 1.3, 0)
			attacker.clock.stop(110.0)
			target.clock.stop(70.0)
			var broke: bool = attacker.was_parried(target)
			Events.parried.emit(hit)
			if broke:
				Events.posture_broken.emit(attacker)
			return
		# The quick hits inside a flurry flow on; only its last hit bites.
		if hit["last"]:
			var slowest: float = FightClock.HEAVY if hit["heavy"] else FightClock.LIGHT
			attacker.clock.stop(stop, slowest)
			target.clock.stop(stop, slowest)
		Events.hit_landed.emit(hit)
		match result:
			"break":
				Events.posture_broken.emit(target)
			"finish":
				Events.finished.emit(hit)
				Events.felled.emit(target)
			"fell":
				Events.felled.emit(target)
