## The signatures of the five styles of the hidden weapon.


static func make(rule: String) -> Signature:
	return {"catch": Catch, "ties": Ties, "far": Far, "board": Board, "mist": Mist}[rule].new()


## 流萤: a knife that comes back to the hand makes the next ones stronger.
class Catch extends Signature:
	var _knives: int = 0
	var _left: float = 0.0

	func caught() -> void:
		if _knives == most() - 1:
			did()
		_knives = mini(_knives + 1, most())
		_left = num("lasts")

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		power.damage *= 1.0 + num("gain") * _knives * might()

	func hit_landed(hit: Dictionary, _id: String) -> void:
		if chimes() and _knives >= 3 and every("fire", 0.45):  # 流火
			var at: Vector3 = (hit["target"] as Fighter).position
			who.show_art("burst", at, hit["direction"], 1.8)
			around(at, 2.2, num("fire") * might(), {"bleed": num("burns")})

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_knives = 0

	func marks() -> int:
		return _knives

	func most() -> int:
		return 4

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0) if _knives > 0 else 0.0


## 牵丝: whoever was touched hangs on the same thread for a while, and feels a part of what the others feel.
class Ties extends Signature:
	var _tied: Dictionary[Fighter, float] = {}

	func hit_landed(hit: Dictionary, _id: String) -> void:
		var foe: Fighter = hit["target"]
		if foe.alive():
			if not _tied.has(foe) and _tied.size() == 2:
				did()
			_tied[foe] = num("lasts")
		if not every(foe, 0.2):
			return
		var strength: float = float(hit["move"]["damage"]) * num("share") * might()
		for other: Fighter in _tied.keys():
			if other == foe or not is_instance_valid(other) or not other.alive():
				continue
			line("thread", foe.position, other.position)
			touch(other, foe.position - other.position, strength, {"pull": 0.5})
			if chimes() and who.art != null and every([other], 0.6):  # 病丝
				who.art.lay(other, foe.position - other.position, 0.03, 1.0)
		if _tied.size() == 1 and foe.alive():  # nobody else hangs on it: the thread cuts into the one
			touch(foe, foe.position - who.position, strength * num("alone"))

	func tick(delta: float) -> void:
		for foe: Variant in _tied.keys():
			_tied[foe] -= delta
			if not is_instance_valid(foe) or _tied[foe] <= 0.0 or not (foe as Fighter).alive():
				_tied.erase(foe)

	func marks() -> int:
		return mini(_tied.size(), most())

	func most() -> int:
		return 5


## 归雁: an arrow gains with every metre.
class Far extends Signature:
	func hit_landing(target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		var metres: float = clampf(target.position.distance_to(who.position) - 2.0, 0.0, 9.0)
		power.damage *= 1.0 + num("gain") * metres * might()
		if metres >= 5.0 and part(id) == "strong":
			if every("deed", 0.8):
				did()
			if chimes() and who.passives != null and every("sure", num("apart")):  # 穿云一隙
				who.passives.sure += 1

	func stored() -> float:
		var best: float = 0.0
		for foe: Fighter in near(who.position, 12.0):
			best = maxf(best, clampf((foe.position.distance_to(who.position) - 2.0) / 9.0, 0.0, 1.0))
		return best


## 落子: every hit leaves a stone on the ground. 强 closes the line around them, as in 围棋.
class Board extends Signature:
	var _stones: Array[Dictionary] = []

	func hit_landed(hit: Dictionary, id: String) -> void:
		if part(id) == "basic" and every("stone", 0.15):
			_put((hit["target"] as Fighter).position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.4)

	func dashed(from: Vector3) -> void:
		if held():
			_put(from)

	func _put(at: Vector3) -> void:
		if _stones.size() >= most():
			_stones.pop_front()
		if not _stones.is_empty():
			line("chalk", _stones[-1]["at"], at)
		_stones.append({"at": at, "left": num("stays")})
		plant("Stone", at, num("stays"))

	func form_started(form: FormClock) -> void:
		if not part(form.id) in ["strong", "ultimate"] or _stones.size() < 3 or not every("close", 1.0):
			return
		var count: int = _stones.size()
		var corners: PackedVector2Array = []
		for one: Dictionary in _stones:
			corners.append(Fighter.flat(one["at"]))
			lift("Stone", one["at"])
			who.show_art("again", one["at"], Vector3.UP, 0.7)
		_stones.clear()
		var ring: PackedVector2Array = Geometry2D.convex_hull(corners)
		for i: int in ring.size() - 1:
			line("line", Vector3(ring[i].x, who.position.y, ring[i].y), Vector3(ring[i + 1].x, who.position.y, ring[i + 1].y))
		var taken: int = 0
		for foe: Fighter in who.foes.duplicate():
			if foe.alive() and _inside(Fighter.flat(foe.position), ring):
				taken += 1
				who.show_art("shatter", foe.position, Vector3.UP, 1.0)
				touch(foe, foe.position - who.position, (num("base") + num("stone") * count) * might(), {"hold": num("ms"), "by": "point"})
				if chimes():  # 镇盘
					touch(foe, foe.position - who.position, num("weight"), {}, "air.shove")
		if taken >= 2:
			did()
		if chimes():
			who.shield = maxf(who.shield, num("shield"))
			who.show_art("quake", who.position, who.facing(), 1.8)

	static func _inside(at: Vector2, line: PackedVector2Array) -> bool:
		if line.size() >= 3 and Geometry2D.is_point_in_polygon(at, line):
			return true
		for i: int in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]).distance_to(at) < 1.1:
				return true
		return false

	func tick(delta: float) -> void:
		for one: Dictionary in _stones.duplicate():
			one["left"] -= delta
			if one["left"] <= 0.0:
				_stones.erase(one)

	func marks() -> int:
		return _stones.size()

	func most() -> int:
		return 9

	func clear() -> void:
		super()
		_stones.clear()


## 夜雾: 强 leaves a cloud. Whoever stands in it strikes weakly, and the cloud takes on what the 内功 is made of.
class Mist extends Signature:
	const REACH: float = 3.2

	var _at: Vector3
	var _left: float = 0.0

	func form_started(form: FormClock) -> void:
		if not part(form.id) in ["strong", "ultimate"] or not every("cloud", 1.5):
			return
		_at = who.position + who.heading() * 3.5
		for foe: Fighter in between(who.position, who.position + who.heading() * 7.0, 1.4):
			_at = foe.position
			break
		_left = num("lasts")

	func killed(target: Fighter) -> void:
		if _left > 0.0 and target.position.distance_to(_at) < REACH + 1.0:
			did()

	func tick(delta: float) -> void:
		if _left <= 0.0:
			return
		_left -= delta
		if not every("breath", 0.7):
			return
		who.show_art("fog", _at, Vector3.UP, REACH)
		var more: Dictionary = {"venom": 1.0, "feeble": num("blinds")}
		match who.build.inner:
			"hantan":
				more["chill"] = 0.8
			"chiyao":
				more["bleed"] = 0.35
			"guixu":
				more["pull"] = 0.5
		for foe: Fighter in near(_at, REACH):
			if who.build.inner == "chenke" and who.art != null:
				who.art.lay(foe, foe.position - _at, num("grain") * might(), 1.0)
			else:
				touch(foe, foe.position - _at, num("grain") * might(), more)
		if chimes() and who.position.distance_to(_at) < REACH + 0.5:  # 吐纳
			who.heal(who.most_health * num("mends"))
			who.gain_qi(3.0)
			who.show_art("breathe", who.position, Vector3.UP, 1.0)

	func harm() -> float:
		return num("hides", 1.0) if _left > 0.0 and who.position.distance_to(_at) < REACH + 0.5 else 1.0

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0)

	func clear() -> void:
		super()
		_left = 0.0
