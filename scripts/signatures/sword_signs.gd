## The signatures of the five sword styles.


static func make(rule: String) -> Signature:
	return {"rain": Rain, "cloud": Cloud, "stillness": Stillness, "script": Writing, "unhanded": Unhanded}[rule].new()


## 听雨: blows without a pause come quicker and quicker.
class Rain extends Signature:
	var _drops: int = 0
	var _left: float = 0.0
	var _count: int = 0

	func hit_landed(hit: Dictionary, _id: String) -> void:
		if not every("drop", 0.08):
			return
		if _drops == most() - 1:
			did()
		_drops = mini(_drops + 1, most())
		_left = num("lasts")
		_count += 1
		if chimes() and _drops >= most() and _count % 3 == 0:  # 双雨
			var at: Vector3 = (hit["target"] as Fighter).position
			who.show_art("again", at, hit["direction"], 1.0)
			around(at, 2.4, num("falls"))

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_drops = 0

	func pace() -> float:
		return 1.0 + num("pace") * _drops * might()

	func marks() -> int:
		return _drops

	func most() -> int:
		return 5

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0) if _drops > 0 else 0.0


## 裁云: everybody whom one arc touches makes the next arcs wider.
class Cloud extends Signature:
	var _layers: int = 0
	var _left: float = 0.0

	func hit_landed(hit: Dictionary, _id: String) -> void:
		var foe: Fighter = hit["target"]
		if every(foe, 0.25):
			if _layers == most() - 1:
				did()
			_layers = mini(_layers + 1, most())
			_left = num("lasts")
			if chimes() and _layers >= 3 and who.art != null:  # 瘴云
				for other: Fighter in near(foe.position, 2.5):
					if other != foe:
						who.art.lay(other, other.position - foe.position, 0.05, 1.0)

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		power.damage *= 1.0 + num("gain") * _layers * might()

	func shaped(move: Dictionary, _id: String) -> Dictionary:
		if _layers == 0 or not move["shape"]["type"] in ["arc", "circle"]:
			return move
		var made: Dictionary = move.duplicate()
		made["shape"] = move["shape"].duplicate()
		made["shape"]["radius"] = float(move["shape"]["radius"]) * (1.0 + num("wide") * _layers)
		return made

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_layers = 0

	func marks() -> int:
		return _layers

	func most() -> int:
		return 5

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0) if _layers > 0 else 0.0


## 孤影: whoever stands still gathers strength for the next blow. Its guards count as standing still.
class Stillness extends Signature:
	var _still: float = 0.0
	var _spent: FormClock
	var _bonus: float = 0.0

	func tick(delta: float) -> void:
		var waits: bool = held() and (who.state == Fighter.Kind.FREE and who.wish.length() < 0.1 or who.running_move().has("answer"))
		if waits:
			_still = minf(_still + delta / num("needs"), 1.0)
		elif who.form == null:
			_still = maxf(_still - delta * 0.6, 0.0)

	func form_started(form: FormClock) -> void:
		if form.move.has("answer") or _still < 0.15 or float(form.move["damage"]) < 0.5:
			return
		_spent = form
		_bonus = _still
		if _still >= 1.0:
			did()
			who.show_art("ready", who.position, who.facing(), 1.0)
			if chimes() and who.passives != null:  # 一念
				who.passives.sure += 1
		_still = 0.0

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if who.form != null and who.form == _spent:
			power.damage *= 1.0 + num("gain") * _bonus * might()
			power.posture *= 1.0 + num("gain") * _bonus * might()

	func stored() -> float:
		return _still


## 行草: 攻 writes a dot, 强 a stroke, a dash a hook. Every three make a sign.
class Writing extends Signature:
	var _signs: Array[String] = []
	var _left: float = 0.0
	var _due: String = ""

	func form_started(form: FormClock) -> void:
		match part(form.id):
			"basic":
				_write("dot")
			"strong", "ultimate":
				if every("stroke", 1.0):
					_write("stroke")

	func dashed(_from: Vector3) -> void:
		if held() and every("hook", 1.0):
			_write("hook")

	func _write(what: String) -> void:
		_signs.append(what)
		_left = num("lasts")
		if _signs.size() < 3:
			return
		_due = "whole" if _signs.has("hook") and _signs.has("stroke") and _signs.has("dot") else "pull" if _signs.has("hook") else "line" if _signs.has("stroke") else "dot"
		_signs.clear()
		if who.state == Fighter.Kind.DODGE:
			_finish(who.position)

	func hit_landed(hit: Dictionary, _id: String) -> void:
		if _due != "":
			_finish((hit["target"] as Fighter).position, hit["target"])

	func _finish(at: Vector3, target: Fighter = null) -> void:
		var what: String = _due
		_due = ""
		match what:
			"dot":
				if target != null:
					who.show_art("again", at, who.facing(), 1.0)
					touch(target, target.position - who.position, num("dot") * might())
			"line":
				who.show_art("curtain", who.position, who.facing(), 4.0)
				for foe: Fighter in between(who.position, who.position + who.facing() * 6.0, 0.9):
					touch(foe, who.facing(), num("line") * might())
			"pull":
				who.show_art("pull", who.position, who.facing(), 2.6)
				around(who.position, 4.5, num("hook") * might(), {"pull": 1.6})
			"whole":  # 永
				did()
				who.show_art("sweep", who.position, who.facing(), 4.0)
				who.show_art("quake", who.position, who.facing(), 2.0)
				around(who.position, 4.5, num("whole") * might(), {}, "air.shove")
				if chimes():  # 静写
					who.heal(who.most_health * num("mends"))
					who.kit.sooner(style, num("sooner"))
					who.show_art("breathe", who.position, Vector3.UP, 1.6)

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_signs.clear()

	func marks() -> int:
		return _signs.size()

	func most() -> int:
		return 3


## 离手: 强 throws the sword, which stays where it lands. The hands go on without it, and 强 calls it back.
class Unhanded extends Signature:
	var _at: Vector3 = Vector3.INF
	var _in: float = -1.0
	var _left: float = 0.0
	var _flown: bool = false

	func away() -> bool:
		return _at != Vector3.INF

	func chain(moves: Array) -> Array:
		return style["arts"]["more"]["basic"] if away() else moves

	func strong(moves: Array, when: String) -> Array:
		if when == "counter" or not away():
			return moves
		return [style["id"] + ".recall"]

	func form_started(form: FormClock) -> void:
		if is_move(form.id, "1") and not away():
			_in = float(form.move["hitWindowsMs"][-1][1]) / 1000.0
		elif is_move(form.id, "recall") and away():
			var row: Array[Fighter] = between(_at, who.position, 1.1)
			for foe: Fighter in row:
				touch(foe, who.position - foe.position, num("returns") * might(), {}, "air.shove")
			if row.size() >= 2:
				did()
			line("line", _at, who.position)
			who.show_art("mark:slit", _at, who.position - _at, 0.9)
			_take_back()

	func _take_back() -> void:
		lift("Sword", _at)
		_at = Vector3.INF
		if held():
			who.show_weapon()

	func dashed(_from: Vector3) -> void:
		if away() and held() and who.position.distance_to(_at) < 5.0 and (_at - who.position).normalized().dot(who.heading()) > 0.6:
			who.show_art("sweep", _at, who.facing(), 2.6)
			around(_at, 2.6, num("picked") * might())
			_take_back()

	## In its 绝 the sword is out of the hand from the first blow to the last.
	func _let_go() -> void:
		var form: FormClock = who.form
		var out: bool = held() and form != null and who.part_of(form.id) == "ultimate" and form.ms > float(form.move["hitWindowsMs"][0][0]) and form.ms < float(form.move["hitWindowsMs"][-1][0]) - 60.0
		if out != _flown:
			_flown = out
			if out:
				who.wield("")
			elif held() and not away():
				who.show_weapon()

	func tick(delta: float) -> void:
		_let_go()
		if _in > 0.0:
			_in -= delta
			if _in <= 0.0:
				var goal: Vector3 = who.position + who.heading() * 4.0
				for foe: Fighter in between(who.position, goal, 1.0):
					goal = foe.position + who.heading() * 0.8
				_at = goal
				_left = num("stays")
				plant("Sword", _at, _left)
				if held():
					who.wield("")
		if not away():
			return
		if held():
			who.kit.ready(style)
		_left -= delta
		if chimes() and every("pull", 0.8):  # 剑冢
			who.show_art("pull", _at, Vector3.UP, 2.2)
			around(_at, 4.0, 0.12, {"pull": 1.2})
		if _left <= 0.0:
			_take_back()

	func stored() -> float:
		return _left / num("stays", 1.0) if away() else 0.0

	func clear() -> void:
		super()
		_in = -1.0
		if away():
			_take_back()
