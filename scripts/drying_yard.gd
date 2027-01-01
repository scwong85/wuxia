class_name DryingYard
extends SetPiece
## White sheets on lines with the sun behind them, and a shadow on each. Most of them are shirts. Some are men with a knife. Whoever strikes
## through the paper first has them at a loss; whoever walks past is jumped.
##   "sheets": [[x, z], ...]   "men": [index, ...] in the order of the bands, one enemy each   "gives", "gear"

const WIDE: float = 1.25
const SEES: float = 30.0
const JUMPS: float = 2.3
const STRIKES: float = 3.1
const HURTS: float = 0.07
const PAPER: Color = Color("f7f4ea")
const SHADOW: Color = Color("8f9298")

var found: int = 0  ## whom the hero has seen through
var jumped: int = 0
var _sheets: Array[Node3D] = []
var _shadows: Array[Node3D] = []
var _torn: Array[bool] = []
var _time: float = 0.0


func on() -> bool:
	return not spent()


func tick(delta: float) -> void:
	for i: int in bands():
		band(i).absent = not band(i).here and not _is_out(i)
	if not on() and _sheets.is_empty():
		return
	if _sheets.is_empty():
		if _near(place([0, 0]), SEES + 12.0):
			_hang()
		return
	_time += delta
	for i: int in _sheets.size():
		_sheets[i].rotation.x = sin(_time * 1.3 + i * 0.9) * 0.05 if not _torn[i] else 0.0
		_shadows[i].position.x = sin(_time * 1.3 + i * 0.9) * 0.05 if _man(i) < 0 else sin(_time * 0.7 + i) * 0.16
	if not on():
		return
	if _near(place([0, 0]), 13.0):
		_say("near", "", _about["near"])
	for i: int in _sheets.size():
		if not _torn[i] and _man(i) >= 0 and _game.hero.alive() and _game.hero.position.distance_to(_at(i)) < JUMPS and _game.hero.leap == null:
			_jump(i)
	if range(bands()).all(func(i: int) -> bool: return _is_out(i) and band(i).paid):
		finish(_about)


func _at(i: int) -> Vector3:
	return place(_about["sheets"][i])


func _man(i: int) -> int:
	return _about["men"].map(func(one: Variant) -> int: return int(one)).find(i)


func _is_out(which: int) -> bool:
	return not _torn.is_empty() and _torn[int(_about["men"][which])] or spent()


func did(what: String) -> void:
	if not on() or not what in ["strike", "strong", "ultimate", "chain"]:
		return
	for i: int in _sheets.size():
		var way: Vector3 = _at(i) - _game.hero.position
		if _torn[i] or way.length() > STRIKES or _game.hero.facing().dot(way.normalized()) < 0.3:
			continue
		_tear(i)
		_game.impact.sound.play("swing_blade", 0.0, 1.5)
		if _man(i) >= 0:
			found += 1
			_come_out(i, true)
			_say("found", "", "There was a yell behind the paper, and then a man came through it, with the sheet around his neck like a bib.")
		else:
			_say("shirt", "", "It was a shirt.")
		return


## Nobody is hurt by it who strikes first. The others get a knife.
func _jump(i: int) -> void:
	_tear(i)
	jumped += 1
	_come_out(i, false)
	_game.impact.sound.play("burst", 0.0, 1.3)
	var way: Vector3 = _game.hero.position - _at(i)
	strike_hero(way.normalized() if way.length() > 0.05 else Vector3.BACK, HURTS)
	_say("jumped", "", "He came out of the paper as if it had been a door.")


func _tear(i: int) -> void:
	_torn[i] = true
	_shadows[i].visible = false
	var sheet: Node3D = _sheets[i].get_node("sheet")
	var fall: Tween = sheet.create_tween()
	fall.tween_property(sheet, "scale", Vector3(1, 0.06, 1), 0.35).set_ease(Tween.EASE_IN)


func _come_out(i: int, seen: bool) -> void:
	var all: Band = band(_man(i))
	all.absent = false
	while not all.here:
		var foe: Foe = all.gather()
		if foe != null:
			foe.quiet = true
			_game.add_foe(foe)
			foe.position = _at(i) + Vector3(0, 0, -0.4)
			if seen:
				foe.health *= 0.5
				foe.enter()
				foe.break_open()
	all.notice()


func signs() -> Array[Dictionary]:
	return []


func _hang() -> void:
	for i: int in _about["sheets"].size():
		var frame: Brushwork = Brushwork.new()
		for side: float in [-1.0, 1.0]:
			frame.box(Vector3(side * (WIDE + 0.1) - 0.05, 0, -0.05), Vector3(side * (WIDE + 0.1) + 0.05, 2.5, 0.05), Brushwork.WOOD)
		frame._cone(Vector3(-WIDE - 0.1, 2.42, 0), 0.025, Vector3(WIDE + 0.1, 2.42, 0), 0.025, Brushwork.WOOD, 4)
		var node: MeshInstance3D = CellarRoom.made_of(frame)
		_game.scenery.add_child(node)
		node.position = _at(i)
		var paper: Brushwork = Brushwork.new()
		paper.box(Vector3(-WIDE, 0.25, -0.015), Vector3(WIDE, 2.4, 0.015), PAPER)
		var sheet: MeshInstance3D = CellarRoom.made_of(paper)
		sheet.name = "sheet"
		node.add_child(sheet)
		var dark: MeshInstance3D = CellarRoom.made_of(_man_shape() if _man(i) >= 0 else _shirt_shape(i))
		node.add_child(dark)
		_sheets.append(node)
		_shadows.append(dark)
		_torn.append(spent())
		if spent():
			sheet.scale.y = 0.06
			dark.visible = false


static func _shirt_shape(i: int) -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	var low: float = 0.75 + 0.14 * (i % 3)
	paint.box(Vector3(-0.36, low, 0.02), Vector3(0.36, 2.0, 0.03), SHADOW, 0.0)
	paint.box(Vector3(-0.85, 1.62, 0.02), Vector3(0.85, 1.98, 0.03), SHADOW, 0.0)
	return paint


## Two legs, a head, and something long in one hand.
static func _man_shape() -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.27, 0.95, 0.02), Vector3(0.27, 1.72, 0.03), SHADOW, 0.0)
	paint.box(Vector3(-0.25, 0.28, 0.02), Vector3(-0.05, 0.95, 0.03), SHADOW, 0.0)
	paint.box(Vector3(0.07, 0.28, 0.02), Vector3(0.27, 0.95, 0.03), SHADOW, 0.0)
	paint.box(Vector3(-0.15, 1.76, 0.02), Vector3(0.15, 2.08, 0.03), SHADOW, 0.0)
	paint.box(Vector3(0.27, 1.45, 0.02), Vector3(0.66, 1.62, 0.03), SHADOW, 0.0)
	paint.box(Vector3(0.58, 1.5, 0.02), Vector3(0.68, 2.28, 0.03), SHADOW.darkened(0.25), 0.0)
	return paint


func leave() -> void:
	for one: Node3D in _sheets:
		one.queue_free()
	_sheets.clear()
	_shadows.clear()
	_torn.clear()
