class_name HitResolver
## Settles an open hit window: who is touched, what it does and who hears about it.

const CROWD_MS: float = 110.0  ## the longest pause for a blow on one of many: the long ones are for elites, bosses and finishers
const STRUCK_MS: float = 70.0  ## the longest for a hero who is struck


static func resolve(attacker: Fighter, window: Dictionary, targets: Array[Fighter]) -> void:
	var move: Dictionary = window["move"]
	var facing: Vector3 = attacker.facing()
	var id: String = attacker.form.id if attacker.form != null else ""
	for target: Fighter in targets:
		if target == attacker or window["touched"].has(target) or not target.alive():
			continue
		var there: Vector3 = target.stands_at()
		if absf(there.y - attacker.position.y) > float(move.get("tall", Fighter.HEIGHT_REACH)):
			continue
		if not HitShapes.touches(move["shape"], Fighter.flat(attacker.position), Fighter.flat(facing), target.near(Fighter.flat(attacker.position)), target.girth):
			continue
		if Fighter.land.parts(attacker.position, target.position):
			continue
		var away: Vector3 = target.position - attacker.position
		away.y = 0.0
		away = (away.normalized() * 0.6 + facing).normalized()
		var last: bool = attacker.form == null or window == attacker.form.windows[-1]
		var first: bool = window["touched"].is_empty()
		var hit: Dictionary = land(attacker, target, move, away, last, id, window["index"])
		if hit["result"] == "miss":
			continue
		window["touched"][target] = true
		if hit["result"] == "parry":
			return
		if hit["result"] != "dodge" and first and float(move["qi"]) == 0.0:
			attacker.gain_qi(Fighter.QI_LIGHT)


## A hit by the attacker's own form or missile: its build and its 内功 have a say.
static func land(attacker: Fighter, target: Fighter, move: Dictionary, away: Vector3, last: bool, id: String, window: int) -> Dictionary:
	var power: Power = attacker.power()
	power.pull = float(move.get("pull", 0.0))
	power.bleed = float(move.get("bleed", 0.0)) * Damage.BASE
	if move.has("hold"):
		power.hold = Power.Hold[str(move["hold"]["by"]).to_upper()]
		power.hold_ms = float(move["hold"]["ms"])
	if target.state == Fighter.Kind.HELD:
		power.damage *= float(move.get("airBonus" if target.hold == Power.Hold.AIR else "heldBonus", 1.0))
	if attacker.art != null:
		var before: float = power.damage
		attacker.art.hit_landing(target, move, power)
		if power.damage > before and before > 0.0:  # what a 内功 adds is 内劲
			var times: float = power.damage / before
			power.damage = before
			power.add_inner(times)
	if attacker.way_art != null:
		attacker.way_art.hit_landing(target, power, id)
	var signature: Signature = attacker.signature()
	if signature != null:
		signature.hit_landing(target, move, power, id)
	if attacker.kit != null and Signature.under_banner(attacker.position):
		power.damage *= Signature.BANNER_GAIN
	if attacker.feat_art != null:
		attacker.feat_art.season(power)
		attacker.passives.season(target, power)
	var hit: Dictionary = settle(attacker, target, move, away, last, power)
	if not hit["result"] in ["miss", "dodge", "parry"] and attacker.spend_swap():
		attacker.show_art("fresh", target.position, away, 0.9)
	if attacker.kit != null and not hit["result"] in ["miss", "dodge", "parry"]:
		attacker.kit.struck(attacker.style())
	_tell(attacker, target, hit, id, window)
	if attacker.way_art != null and not hit["result"] in ["miss", "dodge", "parry"]:
		attacker.way_art.hit_landed(hit, id)
		attacker.feat_art.hit_landed(hit, id)
		attacker.stone_art.hit_landed(hit, id)
		attacker.passives.hit_landed(hit)
	if signature != null and not hit["result"] in ["miss", "dodge", "parry"]:
		signature.hit_landed(hit, id)
	if attacker.art != null and not hit["result"] in ["miss", "dodge", "parry"]:
		attacker.art.hit_landed(hit)
	_mourn(attacker, hit)
	return hit


## A hit that a 内功 adds. It has no say in this one, or a burst could burst again.
static func extra(attacker: Fighter, target: Fighter, id: String, away: Vector3, power: Power) -> void:
	var hit: Dictionary = settle(attacker, target, StyleData.find_move(id), away, false, power)
	_tell(attacker, target, hit, id, 0)
	_mourn(attacker, hit)


static func _tell(attacker: Fighter, target: Fighter, hit: Dictionary, id: String, window: int) -> void:
	if hit["result"] in ["miss", "dodge"]:
		return
	hit["id"] = id
	hit["window"] = window
	var report: Callable = attacker.report if attacker.report.is_valid() else target.report
	if report.is_valid():
		report.call(hit)


static func _mourn(attacker: Fighter, hit: Dictionary) -> void:
	if hit["result"] in ["fell", "finish"]:
		mourn(attacker, hit["target"])


## `attacker` has felled this one, here or in the game that keeps the enemies.
static func mourn(attacker: Fighter, target: Fighter) -> void:
	attacker.gain_qi(attacker.build.plus("qiOnKill"))
	if attacker.passives != null:
		attacker.passives.killed()
		attacker.stone_art.killed(target)
	if attacker.art != null:
		attacker.art.killed(target)
	if attacker.signature() != null:
		attacker.signature().killed(target)


## One touch, wherever it was seen. Returns the hit with its `result`.
static func settle(attacker: Fighter, target: Fighter, move: Dictionary, away: Vector3, last: bool, power: Power = Power.new()) -> Dictionary:
	var was_broken: bool = target.state == Fighter.Kind.BROKEN
	var iced: bool = target.state == Fighter.Kind.HELD and target.hold == Power.Hold.FROST
	target.meets(attacker, move, power)
	var hit: Dictionary = {
		"attacker": attacker, "target": target, "move": move, "direction": away, "family": attacker.family(), "power": power,
		"heavy": bool(move.get("heavy", false)), "at": target.position + Vector3(0, target.breast, 0), "last": last,
		"damage": Damage.health(move, was_broken, power, target.ward), "bite": 1.0 if was_broken else Damage.bite(power, target.ward),
		"result": target.receive(attacker, move, away, power),
	}
	hit["shattered"] = iced and hit["heavy"]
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
		if target is Foe and (target as Foe).rank() == "fodder" and not move.get("finisher", false):
			stop = minf(stop, CROWD_MS)
		attacker.clock.stop(stop, slowest, attacker.kit != null)
		target.clock.stop(minf(stop, STRUCK_MS) if target.kit != null else stop, slowest, target.kit != null)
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
## `family` is the weapon it was parried with; each has its own reward.
static func parry(attacker: Fighter, target: Fighter, hit: Dictionary = {}, family: String = target.family()) -> bool:
	var reward: Dictionary = StyleData.family(family)["parry"]
	hit.merge({"attacker": attacker, "target": target, "direction": (target.position - attacker.position).normalized(), "result": "parry"})
	hit["at"] = (attacker.position + target.position) * 0.5 + Vector3(0, 1.3, 0)
	attacker.clock.stop(110.0 if target.kit == null else 260.0)  # a moment to see it, and to answer
	target.clock.stop(70.0, FightClock.HEAVY, target.kit != null)
	hit["broke"] = attacker.was_parried(target, float(reward["posture"]))
	if not hit["broke"]:
		match str(reward["effect"]):
			"redirect":  # it stumbles past, with its back open
				attacker.push = (target.position - attacker.position).normalized() * 9.0
				attacker.reel(1000.0)
			"pin":
				attacker.be_held(Power.Hold.POINT, 900.0 * (1.0 - attacker.resist))
	Events.parried.emit(hit)
	if hit["broke"]:
		Events.posture_broken.emit(attacker)
	return hit["broke"]
