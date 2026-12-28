## The signatures of the five styles of the bare hand.


static func make(rule: String) -> Signature:
	return {"quake": Quake, "lift": Lift, "wave": Wave, "points": Points, "cups": Cups}[rule].new()


## 撼岳: every fourth blow at the same enemy shakes its stance.
class Quake extends Signature:
	var _on: Fighter
	var _count: int = 0
	var _now: bool = false

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if target != _on:
			_on = target
			_count = 0
		_count += 1
		_now = _count >= most()
		if _now:
			_count = 0
			power.posture *= num("posture") * might()
			power.damage *= 1.0 + num("gain") * might()

	func hit_landed(hit: Dictionary, _id: String) -> void:
		if not _now:
			return
		_now = false
		did()
		var at: Vector3 = (hit["target"] as Fighter).position
		who.show_art("quake", at, hit["direction"], 1.3)
		around(at, 3.2 if chimes() else 2.6, num("wave") * might(), {}, "air.shove" if chimes() else WayArt.TOUCH, hit["target"])  # 山鸣

	func marks() -> int:
		return _count

	func most() -> int:
		return 4


## 抱石: 强 seizes an enemy, who then shields the hero. 强 again hurls it into the others.
class Lift extends Signature:
	var _with: Fighter
	var _left: float = 0.0

	func _has() -> bool:
		return _left > 0.0 and is_instance_valid(_with) and _with.alive()

	func strong(moves: Array, when: String) -> Array:
		return [style["id"] + ".hurl"] if _has() and when != "counter" else moves

	func hit_landed(hit: Dictionary, id: String) -> void:
		var foe: Fighter = hit["target"]
		if is_move(id, "1") and foe.alive():
			_with = foe
			_left = num("holds")
		elif is_move(id, "hurl") and foe == _with:
			_left = 0.0
			var way: Vector3 = who.heading()
			var others: Array[Fighter] = between(foe.position, foe.position + way * 5.5, 2.0)
			who.show_art("wave", foe.position, way, 1.8)
			if others.size() > 2:
				did()
			for other: Fighter in others:
				if other != foe:
					touch(other, way, num("hurled") * might(), {}, "air.shove")
				if chimes() and who.art != null:  # 掷病
					who.art.lay(other, way, 0.05, num("layers"))

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		if is_move(id, "hurl") and target.resist > 0.0:  # nobody lifts these: they lose their stance instead
			power.posture *= num("heavy")
			power.damage *= 1.0 + num("hurled") * 0.5

	func tick(delta: float) -> void:
		if not _has():
			_left = 0.0
			return
		_left -= delta
		if _with.mine and _with.state == Fighter.Kind.HELD:  # it goes where the hero goes
			var hands: Vector3 = who.position + who.facing() * 0.45
			_with.position = _with.position.lerp(Vector3(hands.x, _with.position.y, hands.z), 1.0 - exp(-14.0 * delta))
		if held():
			who.kit.ready(style)

	func harm() -> float:
		return num("shield") if _has() and held() else 1.0

	func stored() -> float:
		return _left / num("holds", 1.0) if _has() else 0.0


## 踏浪: every hit at somebody in the air keeps them there, and the next is stronger.
class Wave extends Signature:
	var _row: int = 0
	var _left: float = 0.0

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if target.state != Fighter.Kind.HELD or target.hold != Power.Hold.AIR:
			return
		_row = mini(_row + 1, most())
		_left = 2.0
		if _row == most():
			did()
		power.damage *= 1.0 + num("gain") * _row * might()
		power.hold = Power.Hold.AIR
		power.hold_ms = num("ms")
		if chimes():  # 御风
			who.gain_qi(num("breath"))
			who.kit.sooner(style, num("sooner"))

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_row = 0

	func marks() -> int:
		return _row

	func most() -> int:
		return 6


## 问脉: three points on every enemy: one for 攻, one for a blow right after a dash, one for a blow into its own.
class Points extends Signature:
	var _closed: Dictionary[Fighter, int] = {}
	var _on: Fighter
	var _full: bool = false

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		_on = target
		var now: int = _closed.get(target, 0)
		_full = part(id) in ["strong", "ultimate"] and now == 7
		if _full:
			_closed.erase(target)
			did()
			power.damage *= 1.0 + num("gain") * might()
			power.hold = Power.Hold.POINT
			power.hold_ms = num("ms")
			return
		if part(id) == "basic":
			now |= 1
		if who.kit.since_dash < 0.9:
			now |= 2
		if target.state in [Fighter.Kind.ATTACK, Fighter.Kind.BROKEN, Fighter.Kind.HELD]:
			now |= 4
		if now != _closed.get(target, 0):
			who.show_art("shed", target.position + Vector3(0, 1.2, 0), who.facing(), 0.5)
		_closed[target] = now

	func hit_landed(hit: Dictionary, _id: String) -> void:
		if not _full:
			return
		_full = false
		for foe: Fighter in _closed:  # the points of the others answer
			if is_instance_valid(foe) and foe.alive():
				line("thread", (hit["target"] as Fighter).position, foe.position)
		who.show_art("still", (hit["target"] as Fighter).position, hit["direction"], 1.0)
		if chimes():  # 回春
			who.heal(who.most_health * num("mends"))
			who.gain_qi(15.0)
			who.show_art("breathe", who.position, Vector3.UP, 1.5)

	func tick(_delta: float) -> void:
		for foe: Variant in _closed.keys():
			if not is_instance_valid(foe) or not (foe as Fighter).alive():
				_closed.erase(foe)

	func marks() -> int:
		if not is_instance_valid(_on):
			return 0
		var now: int = _closed.get(_on, 0)
		return (now & 1) + (now >> 1 & 1) + (now >> 2 & 1)

	func most() -> int:
		return 3


## 扶醉: every dash is a cup. A cup makes the blows harder, and lets one small blow slip past.
class Cups extends Signature:
	var _cups: int = 0
	var _left: float = 0.0
	var _answers: Array[Fighter] = []

	func dashed(_from: Vector3) -> void:
		if held() and every("cup", 1.0):
			_cups = mini(_cups + 1, most())
			_left = num("lasts")

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		power.damage *= 1.0 + num("gain") * _cups * might()

	func slips(from: Fighter, _move: Dictionary) -> bool:
		if _cups <= 0 or not held() or not every("slip", 0.5):
			return false
		_cups -= 1
		did()
		who.show_art("slip", who.position, who.facing(), 1.0)
		if chimes():  # 借力
			_answers.append(from)
		return true

	func tick(delta: float) -> void:
		for foe: Fighter in _answers:
			if is_instance_valid(foe) and foe != who:
				who.show_art("back", foe.position, foe.position - who.position, 1.4)
				touch(foe, foe.position - who.position, num("back") * might(), {}, "air.shove")
		_answers.clear()
		_left -= delta
		if _left <= 0.0 and _cups > 0:
			_cups -= 1
			_left = num("lasts")

	func marks() -> int:
		return _cups

	func most() -> int:
		return 3
