class_name Hornets
extends SetPiece
## A nest as big as a bucket over a camp of raiders who never look up. One stone is enough.
##   "nest": [x, high, z]   "gives", "gear"

const THROWS: Vector2 = Vector2(5.0, 17.0)  ## metres to the nest
const FLIES: float = 0.7
const STINGS: float = 9.0
const SHARE: float = 0.075  ## of their health each second
const HURTS: float = 0.02
const NEAR: float = 4.2

var thrown: bool = false
var _time: float = 0.0
var _flight: float = -1.0
var _from: Vector3
var _stone: Node3D = null
var _nest: Node3D = null
var _pole: Node3D = null
var _swarms: Array[Node3D] = []
var _next: float = 0.0


func _up_there() -> Vector3:
	var at: Array = _about["nest"]
	return place([at[0], at[2]]) + Vector3(0, float(at[1]), 0)


func tick(delta: float) -> void:
	if _nest == null:
		if _near(place([0, 0]), 45.0):
			_build()
		return
	_time += delta
	if _flight >= 0.0:
		_flight += delta
		var t: float = clampf(_flight / FLIES, 0.0, 1.0)
		_stone.position = _from.lerp(_up_there(), t) + Vector3(0, sin(PI * t) * 1.2, 0)
		if t >= 1.0:
			_flight = -1.0
			_stone.queue_free()
			_stone = null
			_fall()
	if thrown and _time < STINGS:
		_nest.position = _nest.position.move_toward(place([_about["nest"][0], _about["nest"][2]]) + Vector3(0, 0.25, 0), delta * 9.0)
		_sting(delta)
	elif thrown:
		for one: Node3D in _swarms:
			one.visible = false
		for foe: Foe in band().foes:
			foe.hushed = false
	else:
		_swarms[0].position = _up_there()
		_swarms[0].rotation.y += delta * 2.0
	if not spent() and bands() > 0 and band().gone and band().paid:
		finish(_about)


func at_hand() -> Dictionary:
	if _nest == null or thrown or _flight >= 0.0 or not band().here or band().foes.is_empty():
		return {}
	var far: float = Fighter.flat(_up_there() - _game.hero.position).length()
	if far < THROWS.x or far > THROWS.y:
		return {}
	return {"text": Words.say("Throw a stone at the nest"), "call": _throw}


func _throw() -> void:
	_flight = 0.0
	_from = _game.hero.position + Vector3(0, 1.5, 0)
	_game.hero.turn_to(_up_there() - _game.hero.position)
	_game.impact.sound.play("swing_pole", 0.0, 1.5)
	var paint: Brushwork = Brushwork.new()
	paint.boulder(0.1, 0.16)
	_stone = CellarRoom.made_of(paint)
	_game.scenery.add_child(_stone)
	_stone.position = _from


func _fall() -> void:
	thrown = true
	_time = 0.0
	_game.impact.sound.play("break", 0.0, 0.8)
	band().alarm = 8.0
	_say("first", "", "Nobody looked at you. They were busy.")


func _sting(delta: float) -> void:
	_next -= delta
	var bites: bool = _next <= 0.0
	if bites:
		_next = 0.75
	var those: Array[Foe] = band().foes.filter(func(foe: Foe) -> bool: return foe.alive())
	for i: int in _swarms.size():
		var goal: Vector3 = those[i % those.size()].position + Vector3(0, 1.5, 0) if not those.is_empty() else _nest.position
		_swarms[i].visible = true
		_swarms[i].position = _swarms[i].position.lerp(goal, clampf(delta * 5.0, 0.0, 1.0))
		_swarms[i].rotation = Vector3(sin(_time * 5.0 + i) * 0.5, _time * 7.0, cos(_time * 4.0 + i) * 0.5)
	for foe: Foe in those:
		foe.hushed = true
		if bites:
			Shoots.hurt(_game, foe, SHARE, Vector3(sin(_time * 5.0), 0, cos(_time * 3.0)))
	if bites and _game.hero.position.distance_to(_nest.position) < NEAR:
		strike_hero((_game.hero.position - _nest.position).normalized() * Vector3(1, 0, 1), HURTS)
		_say("you", "", "They had nothing against you either. It was nothing personal.")


func signs() -> Array[Dictionary]:
	if _nest == null or thrown or spent() or _up_there().distance_to(_game.hero.position) > 20.0:
		return []
	return [{"at": _up_there() + Vector3(0, 1.0, 0), "seal": "蜂", "ink": PaperTheme.INK, "text": "A hornets' nest"}]


func _build() -> void:
	var paint: Brushwork = Brushwork.new()
	for i: int in 5:
		var a: float = -0.5 + i * 0.22
		paint._cone(Vector3(0, a, 0), [0.14, 0.34, 0.42, 0.38, 0.24][i], Vector3(0, a + 0.22, 0), [0.34, 0.42, 0.38, 0.24, 0.07][i], Color("b79a6c").darkened(0.1 * (i % 2)), 10)
	paint._cone(Vector3(0, 0.5, 0), 0.05, Vector3(0, 1.1, 0), 0.03, Brushwork.WOOD, 5)
	paint.box(Vector3(-0.09, -0.3, 0.36), Vector3(0.09, -0.14, 0.44), Color("2b221a"), 0.3)
	_nest = CellarRoom.made_of(paint)
	_game.scenery.add_child(_nest)
	_nest.position = _up_there()
	# The stalk that it hangs from leans over the camp.
	var stalk: Brushwork = Brushwork.new()
	var last: Vector3 = Vector3(0, -0.1, -4.2)
	for i: int in range(1, 9):
		var t: float = i / 8.0
		var next: Vector3 = Vector3(0, (float(_about["nest"][1]) + 1.1) * sin(t * PI * 0.5), -4.2 + 4.6 * t * t)
		stalk._cone(last, 0.15 - 0.012 * i, next, 0.14 - 0.012 * i, Brushwork.CANE_OLD.darkened(0.06 * (i % 2)), 6)
		if i > 4:
			stalk._spray(next, i * 2.1, 1.2, Brushwork.CANE_LEAF)
		last = next
	_pole = CellarRoom.made_of(stalk)
	(_pole as MeshInstance3D).material_override = Ink.material("canes")
	_game.scenery.add_child(_pole)
	_pole.position = _up_there() * Vector3(1, 0, 1)
	for i: int in 6:
		var dots: Brushwork = Brushwork.new()
		for k: int in 16:
			var at: Vector3 = Vector3(sin(k * 2.4), sin(k * 1.7) * 0.8, cos(k * 2.4)) * (0.45 + 0.03 * k)
			dots.box(at - Vector3(0.022, 0.02, 0.04), at + Vector3(0.022, 0.02, 0.04), Color("d99a26") if k % 2 == 0 else Color("2c2620"), 0.0)
		var swarm: Node3D = CellarRoom.made_of(dots)
		_game.scenery.add_child(swarm)
		swarm.position = _up_there()
		swarm.visible = i == 0
		_swarms.append(swarm)


func leave() -> void:
	for one: Node3D in _swarms + [_nest, _pole, _stone]:
		if one != null:
			one.queue_free()
	_swarms.clear()
	_nest = null
	_pole = null
	_stone = null
	_flight = -1.0
