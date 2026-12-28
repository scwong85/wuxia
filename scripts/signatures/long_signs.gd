## The signatures of the five styles of the long weapon.


static func make(rule: String) -> Signature:
	return {"row": Row, "gate": Gate, "leaves": Leaves, "falling": Falling, "banner": Banner}[rule].new()


## 破阵: each further enemy on one thrust is hit harder.
class Row extends Signature:
	var _form: FormClock
	var _seen: Array[Fighter] = []

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if who.form != _form:
			_form = who.form
			_seen.clear()
		if not _seen.has(target):
			_seen.append(target)
			if _seen.size() == 3:
				did()
		var place: int = mini(_seen.find(target), 4)
		power.damage *= 1.0 + num("gain") * place * might() + (num("alone") if _seen.size() == 1 else 0.0)

	func hit_landed(hit: Dictionary, _id: String) -> void:
		var foe: Fighter = hit["target"]
		if chimes() and hit["last"] and (_seen.size() > 1 or hit["heavy"]) and every("fire", 0.5):  # 火阵
			who.show_art("burst", foe.position, hit["direction"], 2.0)
			around(foe.position, 2.2, num("fire") * might(), {"bleed": num("burns")})

	func marks() -> int:
		return mini(_seen.size(), 5) if who.form != null and who.form == _form else 0

	func most() -> int:
		return 5


## 铁闩: 强 leaves a gate in front of the hero. Whoever comes through it is stopped.
class Gate extends Signature:
	var _at: Vector3
	var _left: float = 0.0

	func form_started(form: FormClock) -> void:
		if part(form.id) == "strong":
			_at = who.position + who.heading() * 1.4
			_left = num("stands")
			who.show_art("firm", _at, who.facing(), 1.0)
			plant("Spear", _at, _left)
			var side: Vector3 = who.heading().cross(Vector3.UP).normalized() * float(num("reach")) * 0.6
			line("beam", _at - side, _at + side)

	func tick(delta: float) -> void:
		if _left <= 0.0:
			return
		_left -= delta
		for foe: Fighter in near(_at, num("reach")):
			var charges: bool = foe.state == Fighter.Kind.ATTACK
			if (charges or foe.wish.length() > 0.1) and every(foe, 0.9):
				if charges:
					did()
				who.show_art("shove", foe.position, foe.position - who.position, 1.1)
				touch(foe, foe.position - who.position, num("stops") * might(), {}, "air.shove")
				if chimes():  # 山门
					who.show_art("wave", _at, who.facing(), 1.6)
					around(foe.position, 2.4, num("wave"), {}, WayArt.TOUCH, foe)

	func harm() -> float:
		return num("shield") if _left > 0.0 and who.position.distance_to(_at) < 2.8 else 1.0

	func steady() -> bool:
		return chimes() and _left > 0.0 and who.position.distance_to(_at) < 2.8

	func stored() -> float:
		return clampf(_left / num("stands", 1.0), 0.0, 1.0)

	func clear() -> void:
		super()
		_left = 0.0


## 扫叶: enemies that are swept away knock over whom they hit.
class Leaves extends Signature:
	func hit_landed(hit: Dictionary, _id: String) -> void:
		if hit["heavy"] or hit["last"] and float(hit["move"]["knockback"]) >= 1.0:
			_sweep(hit["target"], hit["direction"], num("knocks") * might())

	func _sweep(foe: Fighter, way: Vector3, strength: float) -> void:
		if not every(foe, 0.6):
			return
		var hurt: int = 0
		for other: Fighter in between(foe.position, foe.position + way * 2.6, 1.3):
			if other != foe:
				hurt += 1
				touch(other, way, strength, {}, "air.shove")
		if hurt > 0:
			who.show_art("spill", foe.position, way, 1.6)
		if hurt >= 2:
			did()

	func hit_taken(lost: float, _from: Fighter) -> void:
		if chimes() and lost > 0.0 and every("back", 2.0):  # 风回叶
			who.show_art("sweep", who.position, who.facing(), 3.4)
			around(who.position, 3.6, num("back") * might(), {}, "air.shove")


## 坠星: a landing that hits somebody makes the next one come sooner and harder.
class Falling extends Signature:
	var _row: int = 0
	var _left: float = 0.0
	var _landed: FormClock

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		if part(id) in ["strong", "ultimate"]:
			power.damage *= 1.0 + num("gain") * _row * might()

	func hit_landed(hit: Dictionary, id: String) -> void:
		if part(id) != "strong" or who.form == null or who.form == _landed:
			return
		_landed = who.form
		if every("row", 1.2):
			_row = mini(_row + 1, most())
			if _row == most():
				did()
		_left = num("lasts")
		who.kit.sooner(style, num("sooner"))
		if chimes():  # 霜坠
			var at: Vector3 = (hit["target"] as Fighter).position
			who.show_art("frost", at, Vector3.UP, 2.6)
			around(at, 3.4, 0.08, {"chill": num("chill")})

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_row = 0

	func marks() -> int:
		return _row

	func most() -> int:
		return 3

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0) if _row > 0 else 0.0


## 立旗: 强 and 绝 plant a banner. Inside its circle every hero hits harder and loses less.
class Banner extends Signature:
	var _mine: Dictionary = {}

	func form_started(form: FormClock) -> void:
		if not part(form.id) in ["strong", "ultimate"] or not every("plant", 2.0):
			return
		if not _mine.is_empty():
			banners.erase(_mine)
			lift("Banner", _mine["at"])
		raise_banner(who.position, num("stands"))
		_mine = banners[-1]
		plant("Banner", who.position, num("stands"))

	func killed(target: Fighter) -> void:
		if not _stands() or (_mine["at"] as Vector3).distance_to(target.position) > BANNER_REACH + 1.5:
			return
		did()
		if chimes():  # 血旗
			_mine["left"] = minf(float(_mine["left"]) + num("longer"), 12.0)
			who.heal(who.most_health * num("mends"))
			who.show_art("whet", who.position, who.facing(), 1.2)

	func _stands() -> bool:
		return not _mine.is_empty() and float(_mine["left"]) > 0.0

	func tick(_delta: float) -> void:
		if _stands() and every("ring", 1.0):
			who.show_art("banner", _mine["at"], Vector3.UP, minf(float(_mine["left"]), 1.0))

	func stored() -> float:
		return clampf(float(_mine["left"]) / num("stands", 1.0), 0.0, 1.0) if _stands() else 0.0

	func clear() -> void:
		super()
		banners.erase(_mine)
		_mine = {}
