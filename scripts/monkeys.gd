class_name Monkeys
extends SetPiece
## Three monkeys on a rock. One takes a medicine and is up again before anybody has moved. Put something that shines on the ground, and it swaps.
## Whoever goes for them with a weapon gets stones on the head.
##   "rock": [[x, high, z], ...] where they sit   "put": [x, z]   "price"   "took": the line for it   "gives"

const SEES: float = 8.0
const FAR: float = 11.0
const REACH: float = 2.8
const WARNS: float = 0.95
const WIDE: float = 1.3
const HURTS: float = 0.04

var thrown: int = 0
var _apes: Array[Node3D] = []
var _time: float = 0.0
var _trip: float = -1.0  ## seconds into a way down and up again
var _goal: Vector3
var _swaps: bool = false
var _stones: Array[Dictionary] = []  ## {"at", "left", "node"}
var _danger: Danger
var _coin: Node3D = null


## The medicine that they have, or "". It stays with them when the hero leaves.
func has_it() -> String:
	return _game.zone.my.get("monkeys", "")


func tick(delta: float) -> void:
	if _apes.is_empty():
		if _near(place([0, 0]), 40.0):
			_build()
		return
	_time += delta
	for i: int in _apes.size():
		var seat: Vector3 = _seat(i)
		if i == 0 and _trip >= 0.0:
			continue
		_apes[i].position = seat + Vector3(0, absf(sin(_time * 2.0 + i * 2.1)) * 0.05, 0)
		var way: Vector3 = _game.hero.position - seat
		_apes[i].rotation.y = lerp_angle(_apes[i].rotation.y, atan2(way.x, way.z), delta * 3.0)
		_apes[i].rotation.z = sin(_time * 0.9 + i) * 0.12
	if _trip >= 0.0:
		_go(delta)
	elif not spent() and has_it() == "" and not _game.in_fight() and _game.hero.alive() and _game.hero.position.distance_to(place([0, 0])) < SEES and not _game.remedy().is_empty():
		_trip = 0.0
		_swaps = false
	_throw_on(delta)


func _seat(i: int) -> Vector3:
	var at: Array = _about["rock"][i]
	return high_place(at[0], at[1], at[2])


## Down, and up again.
func _go(delta: float) -> void:
	var before: float = _trip
	_trip += delta / 0.75
	_goal = place(_about["put"]) if _swaps else _game.hero.position if _trip < 1.0 else _goal
	var t: float = _trip if _trip < 1.0 else 2.0 - _trip
	_apes[0].position = _seat(0).lerp(_goal, clampf(t, 0.0, 1.0)) + Vector3(0, sin(PI * clampf(t, 0.0, 1.0)) * 1.3, 0)
	var way: Vector3 = (_goal - _seat(0)) * (1.0 if _trip < 1.0 else -1.0)
	_apes[0].rotation.y = atan2(way.x, way.z)
	if before < 1.0 and _trip >= 1.0:
		if _swaps:
			_give_back()
		else:
			_steal()
	if _trip >= 2.0:
		_trip = -1.0


func _steal() -> void:
	var it: Dictionary = _game.remedy()
	if it.is_empty():
		return
	Craft.give(_game.record, it["id"], -1)
	_game.zone.my["monkeys"] = it["id"]
	_game.impact.sound.play("swap", 0.0, 1.5)
	_say("took", "", _about["took"])
	_game.hud.toast(Words.say("The monkey has your %s.") % Craft.about(it["id"])["name"], PaperTheme.SEAL, 5.0)
	_game.save()


func at_hand() -> Dictionary:
	if has_it() == "" or spent() or _trip >= 0.0 or _game.in_fight() or place(_about["put"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Put down something shiny"), "call": _put_down}


func _put_down() -> void:
	_game.record.silver -= mini(int(_about["price"]), _game.record.silver)
	var paint: Brushwork = Brushwork.new()
	paint._cone(Vector3.ZERO, 0.13, Vector3(0, 0.06, 0), 0.10, Color("e6e3da"), 8)
	_coin = CellarRoom.made_of(paint)
	_game.scenery.add_child(_coin)
	_coin.position = place(_about["put"])
	_game.impact.sound.play("parry", -8.0, 2.0)
	_swaps = true
	_trip = 0.0


func _give_back() -> void:
	_coin.queue_free()
	_coin = null
	Craft.give(_game.record, has_it(), 1)
	_game.zone.my["monkeys"] = ""
	_game.impact.sound.play("swap", 0.0, 1.3)
	finish(_about)


func did(what: String) -> void:
	if what in ["strike", "strong"] and not spent() and _trip < 0.0 and has_it() != "" and not _apes.is_empty() and _stones.is_empty() and _game.hero.position.distance_to(place([0, 0])) < FAR:
		thrown += 1
		for i: int in 3:
			var stone: Brushwork = Brushwork.new()
			stone.boulder(0.14, 0.22)
			var node: Node3D = CellarRoom.made_of(stone)
			_game.scenery.add_child(node)
			var off: Vector3 = Vector3(0, 0, 0) if i == 0 else Vector3([0, 1.6, -1.5][i], 0, [0, 0.9, -1.0][i])
			_stones.append({"at": _game.hero.position + off, "left": WARNS + i * 0.16, "node": node, "from": _seat(i)})


func _throw_on(delta: float) -> void:
	var shown: Array[Dictionary] = []
	for one: Dictionary in _stones.duplicate():
		one["left"] -= delta
		var share: float = clampf(1.0 - one["left"] / WARNS, 0.0, 1.0)
		(one["node"] as Node3D).position = (one["from"] as Vector3).lerp(one["at"], share) + Vector3(0, sin(PI * share) * 2.0, 0)
		shown.append({"at": one["at"], "wide": WIDE, "share": share})
		if one["left"] <= 0.0:
			(one["node"] as Node3D).queue_free()
			_stones.erase(one)
			_game.impact.sound.play("contact_pole", -6.0, 1.5)
			if Fighter.flat(_game.hero.position - one["at"]).length() < WIDE and _game.hero.leap == null:
				strike_hero(((one["at"] as Vector3) - one["from"]).normalized() * Vector3(1, 0, 1), HURTS)
	_danger.show_all(shown)


func signs() -> Array[Dictionary]:
	if has_it() == "" or spent() or _apes.is_empty():
		return []
	return [{"at": place(_about["put"]) + Vector3(0, 1.3, 0), "seal": "换", "ink": PaperTheme.INK, "text": "Put down something shiny"}]


func _build() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in _about["rock"].size():
		var ape: Node3D = ape_of([Color("7d6548"), Color("6b5540"), Color("8a7356")][i % 3], [1.0, 1.12, 0.82][i % 3])
		_game.scenery.add_child(ape)
		ape.position = _seat(i)
		_apes.append(ape)


## A monkey sitting on its heels, with its tail around the corner.
static func ape_of(fur: Color, size: float) -> Node3D:
	var paint: Brushwork = Brushwork.new()
	var skin: Color = Color("d9a184")
	paint._cone(Vector3(0, 0.02, -0.02), 0.2, Vector3(0, 0.24, 0.0), 0.19, fur, 9)
	paint._cone(Vector3(0, 0.24, 0.0), 0.19, Vector3(0, 0.46, 0.04), 0.11, fur, 9)
	paint._cone(Vector3(0, 0.12, 0.15), 0.09, Vector3(0, 0.36, 0.15), 0.06, fur.lightened(0.3), 7)
	paint._cone(Vector3(0, 0.44, 0.06), 0.12, Vector3(0, 0.56, 0.07), 0.155, fur, 9)  # the head
	paint._cone(Vector3(0, 0.56, 0.07), 0.155, Vector3(0, 0.69, 0.05), 0.08, fur, 9)
	paint._cone(Vector3(0, 0.54, 0.16), 0.11, Vector3(0, 0.545, 0.235), 0.07, skin, 8)  # the face
	paint._cone(Vector3(0, 0.515, 0.2), 0.065, Vector3(0, 0.51, 0.275), 0.04, skin.darkened(0.08), 7)
	for side: float in [-1.0, 1.0]:
		paint._cone(Vector3(side * 0.045, 0.57, 0.23), 0.02, Vector3(side * 0.045, 0.57, 0.25), 0.015, Color("241c16"), 6)
		paint._cone(Vector3(side * 0.14, 0.58, 0.06), 0.045, Vector3(side * 0.19, 0.59, 0.06), 0.04, skin, 7)
		paint._cone(Vector3(side * 0.14, 0.4, 0.05), 0.055, Vector3(side * 0.2, 0.2, 0.16), 0.042, fur.darkened(0.08), 6)  # arms on the knees
		paint._cone(Vector3(side * 0.2, 0.2, 0.16), 0.042, Vector3(side * 0.13, 0.22, 0.28), 0.035, fur.darkened(0.08), 6)
		paint._cone(Vector3(side * 0.13, 0.06, 0.06), 0.09, Vector3(side * 0.17, 0.2, 0.24), 0.06, fur, 7)  # legs drawn up
		paint._cone(Vector3(side * 0.17, 0.2, 0.24), 0.05, Vector3(side * 0.15, 0.02, 0.25), 0.04, fur.darkened(0.1), 6)
		paint.box(Vector3(side * 0.15 - 0.045, 0.0, 0.22), Vector3(side * 0.15 + 0.045, 0.045, 0.36), skin.darkened(0.15), 0.4)
	var last: Vector3 = Vector3(0, 0.06, -0.18)
	for i: int in 5:
		var next: Vector3 = last + Vector3(0.05 * i, 0.03 * i * i * 0.5, -0.09 + 0.03 * i)
		paint._cone(last, 0.034 - 0.003 * i, next, 0.031 - 0.003 * i, fur.darkened(0.12), 5)
		last = next
	var made: Node3D = CellarRoom.made_of(paint)
	made.scale = Vector3.ONE * size * 1.25
	return made


func leave() -> void:
	for one: Node3D in _apes:
		one.queue_free()
	for one: Dictionary in _stones:
		(one["node"] as Node3D).queue_free()
	if _coin != null:
		_coin.queue_free()
		_coin = null
	if not _apes.is_empty():
		_danger.queue_free()
	_apes.clear()
	_stones.clear()
	_trip = -1.0
