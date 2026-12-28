## The signatures of the five styles of the short weapon.


static func make(rule: String) -> Signature:
	return {"back": Back, "shadow": Shadow, "fan": Fan, "beat": Beat, "hook": Hook}[rule].new()


## 藏锋: blows from behind are harder and leave a wound.
class Back extends Signature:
	func _behind(target: Fighter) -> bool:
		var way: Vector3 = who.position - target.position
		way.y = 0.0
		return target.state in [Fighter.Kind.BROKEN, Fighter.Kind.HELD] or way.normalized().dot(target.facing()) < 0.25

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if not _behind(target):
			return
		if every("deed", 1.0):
			did()
		power.damage *= 1.0 + num("gain") * might()
		power.bleed = maxf(power.bleed, num("bleed") * Damage.BASE * power.damage)
		if chimes() and every("pull", 1.5):  # 噬影
			who.show_art("pull", target.position, Vector3.UP, 2.4)
			around(target.position, 4.0, num("drags"), {"pull": 1.5}, WayArt.TOUCH, target)
			who.gain_qi(6.0)
			who.kit.sooner(style, 0.5)

	func stored() -> float:
		return 1.0 if near(who.position, 2.5).any(_behind) else 0.0


## 留影: a dash leaves a shadow, which enemies take for the hero. 强 goes back to it and cuts everybody between.
class Shadow extends Signature:
	var _at: Vector3
	var _left: float = 0.0

	func dashed(from: Vector3) -> void:
		if held():
			_leave_one(from)

	func _leave_one(at: Vector3) -> void:
		_at = at
		_left = num("lasts")
		if every("lure", 4.0):
			who.show_art("decoy", at, who.facing(), 1.0)
		else:
			who.show_art("slip", at, who.facing(), 0.8)

	func form_started(form: FormClock) -> void:
		if part(form.id) != "strong" or _left <= 0.0 or not every("home", 0.8) or absf(_at.y - who.position.y) > 0.5:
			return
		var from: Vector3 = who.position
		var row: Array[Fighter] = between(from, _at, 1.2)
		if row.size() >= 2:
			did()
		who.show_art("pass", from, (_at - from).normalized(), minf(from.distance_to(_at), 4.0))
		var aimed: Fighter = _nearest(_at)
		who.position = _at if aimed == null or aimed.position.distance_to(_at) < 2.6 else aimed.position + (_at - aimed.position).normalized() * 1.3
		if aimed != null:
			who.turn_to(aimed.position - who.position)
		who.show_art("slip", who.position, who.facing(), 1.0)
		for foe: Fighter in row:
			touch(foe, _at - from, num("cuts") * might())
		_left = 0.0
		if chimes():  # 双影
			for end: Vector3 in [from, _at]:
				who.show_art("sweep", end, who.facing(), 2.4)
				around(end, 2.4, num("both") * might())
			_leave_one(from)

	func _nearest(at: Vector3) -> Fighter:
		var best: Fighter
		for foe: Fighter in near(at, 6.0):
			if best == null or foe.position.distance_to(at) < best.position.distance_to(at):
				best = foe
		return best

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if _left > 0.0:
			power.damage *= 1.0 + num("gain") * might()

	func tick(delta: float) -> void:
		_left = maxf(_left - delta, 0.0)

	func stored() -> float:
		return _left / num("lasts", 1.0)

	func clear() -> void:
		super()
		_left = 0.0


## 听松: 强 opens and shuts the fan. Open it reaches further and turns a small blow away, shut it breaks a stance.
class Fan extends Signature:
	var open: bool = true

	func form_started(form: FormClock) -> void:
		if part(form.id) == "strong" and every("turn", 1.2):
			open = not open
			who.show_art("ready" if open else "firm", who.position, who.facing(), 0.8)

	func shaped(move: Dictionary, id: String) -> Dictionary:
		if not open or part(id) != "basic" or not move["shape"].has("radius"):
			return move
		var made: Dictionary = move.duplicate()
		made["shape"] = move["shape"].duplicate()
		made["shape"]["radius"] = float(move["shape"]["radius"]) * num("wide")
		return made

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if open:
			return
		power.posture *= 1.0 + num("posture") * might()
		power.damage *= 1.0 + num("gain") * might()
		if chimes():  # 雪压松
			power.chill += num("chill")

	func turns() -> bool:
		if not open or not held() or not every("turned", num("rests")):
			return false
		did()
		who.show_art("turned", who.position, who.facing(), 1.0)
		return true

	func marks() -> int:
		return 1 if open else 0

	func most() -> int:
		return 1

	func stored() -> float:
		return 0.0 if open and _apart.has("turned") else 1.0


## 并蒂: a press in time with the last blow makes the next ones quicker.
class Beat extends Signature:
	var _pace: int = 0
	var _in_time: bool = false
	var _by_hand: bool = false
	var _left: float = 0.0
	var _count: int = 0

	func pressed(action: String, by_hand: bool) -> void:
		if action != "light" or who.form == null:
			return
		_by_hand = by_hand
		var gate: float = float(who.form.move["cancelFromMs"])
		_in_time = by_hand and who.form.ms > gate - 170.0 and who.form.ms < gate + 130.0

	func form_started(form: FormClock) -> void:
		if part(form.id) != "basic":
			return
		if _in_time:
			who.show_art("mark:flower", who.position + who.facing() * 1.1, who.facing(), 0.45 + 0.13 * _pace)
			if _pace == most() - 1:
				did()
			_pace = mini(_pace + 1, most())
		elif not _by_hand:
			_pace = mini(_pace, 2) if _pace > 0 else 1  # a held button keeps a slow beat
		else:
			_pace = maxi(_pace - 1, 0)
		_in_time = false
		_left = 1.2

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		power.damage *= 1.0 + num("gain") * _pace * might()
		if chimes() and _pace >= 4 and who.passives != null and every("seen", 0.05):  # 同心
			_count += 1
			if _count % 5 == 0:
				who.passives.sure += 1

	func hit_taken(_lost: float, _from: Fighter) -> void:
		_pace = maxi(_pace - 2, 0)

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0 and _pace > 0:
			_pace -= 1
			_left = 0.3

	func pace() -> float:
		return 1.0 + num("pace") * _pace

	func marks() -> int:
		return _pace

	func most() -> int:
		return 6


## 系舟: 强 throws a hook. A light enemy comes to the hero, the hero goes to a heavy one, and the rope makes the next blows harder.
class Hook extends Signature:
	var _on: Fighter
	var _blows: int = 0
	var _left: float = 0.0

	func _tied() -> bool:
		return _left > 0.0 and is_instance_valid(_on) and _on.alive()

	func hit_landed(hit: Dictionary, id: String) -> void:
		if is_move(id, "1") or is_move(id, "3"):
			_on = hit["target"]
			_blows = most()
			_left = num("lasts")
			var gap: float = _on.position.distance_to(who.position)
			line("rope", who.position, _on.position)
			if _on.resist >= 0.5 and gap > 1.8:
				who.push = (_on.position - who.position).normalized() * sqrt(gap - 1.2) * 7.0

	func form_started(form: FormClock) -> void:
		if part(form.id) == "ultimate":  # a rope to everybody it is about to pull
			for foe: Fighter in near(who.position, float(form.move["shape"].get("radius", 6.0))).slice(0, 8):
				line("rope", who.position, foe.position)

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		if not _tied() or target != _on or is_move(id, "1"):
			return
		if _blows > 0 and every("blow", 0.12):
			_blows -= 1
			power.damage *= 1.0 + num("gain") * might()
			power.posture *= 1.0 + num("gain") * might()

	func killed(target: Fighter) -> void:
		if target == _on and _left > 0.0:
			_left = 0.0
			did()
			if chimes():  # 渡血
				who.kit.ready(style)
				who.heal(who.most_health * num("mends"))
				around(target.position, 4.5, num("next"), {"pull": 1.5})

	func tick(delta: float) -> void:
		_left -= delta

	func marks() -> int:
		return _blows if _tied() else 0

	func most() -> int:
		return 4

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0) if _tied() else 0.0
