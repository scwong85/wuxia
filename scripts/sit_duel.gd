class_name SitDuel
extends SetPiece
## Whoever moves first loses. The hero sits opposite Gu Chi until the sun is down. The hands may not do anything, the eyes may: each look tells
## a piece, and the time waits for it. Whoever strikes or dashes all the same is tapped on the wrist and sits down again. It cannot be lost.
##   "seat": where the hero sits   "him": where he sits   "if": when it goes on   "looks": [[button, text], ...]
##   "times": [[second, key, who, text], ...]   "raiders": second in which they come   "falls": the second of his blow   "until"   "ends"

const REACH: float = 2.6
const LOOKS_FOR: float = 6.5  ## seconds that the time waits for a look
const BACK: float = 4.0  ## seconds that a move costs
const AGAIN: float = 1.3
const RESTLESS: float = 0.7  ## seconds that the stick may be pushed before it counts
const LEAF: float = 7.0  ## the last one takes so long to come down
const NOON: Color = Color(1, 1, 1)
const LATE: Color = Color(1.0, 0.87, 0.70)
const DUSK: Color = Color(0.72, 0.66, 0.80)
const MEN: Array = [[-1.1, 27, "Sabre"], [0.1, 41, "Sabre"], [1.2, 63, "Sword"]]

var sitting: bool = false
var moved: int = 0
var looked: int = 0
var _time: float = 0.0
var _holds: float = 0.0
var _since: float = 9.0
var _pushed: float = 0.0
var _told: Dictionary[String, bool] = {}
var _me: Person = null
var _things: Array[Node3D] = []
var _sword: Node3D = null
var _wasp: Node3D = null
var _leaf: Node3D = null
var _men: Array[Person] = []
var _flying: float = -1.0
var _splashes: int = 0


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


func tick(delta: float) -> void:
	if _things.is_empty():
		if not _near(place([0, 0]), 45.0):
			return
		_build()
	_sword.visible = not Story.all_hold(["flag:sat_dusk", "!flag:gudeng_learned"], _game.record)
	if not sitting:
		return
	_game.hero.position = place(_about["seat"])
	_game.hero.push = Vector3.ZERO
	_me.tick(delta)
	if _game.rests():
		return
	_since += delta
	_pushed = _pushed + delta if _game.hero.wish.length() > 0.5 else 0.0
	if _pushed > RESTLESS:
		_pushed = 0.0
		_move()
	_fly_off(delta)
	if _holds > 0.0:
		_holds -= delta
	else:
		_time += delta
	for one: Array in _about["times"]:
		if _time >= float(one[0]) and not _told.has(one[1]):
			_told[one[1]] = true
			_game.hud.caption(World.person(one[2])["name"] if one[2] != "" else "", one[3], true)
	_buzz()
	_send_raiders(delta)
	_let_leaf_fall()
	if _time >= float(_about["until"]):
		_rise()
		finish({"gives": _about["ends"]})


func at_hand() -> Dictionary:
	if sitting:
		if looked >= _about["looks"].size() or _holds > 0.0 or _since < AGAIN:
			return {}
		return {"text": Words.say(_about["looks"][looked][0]), "call": _look}
	if not on() or _things.is_empty() or place(_about["seat"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Sit down"), "call": _sit}


func _look() -> void:
	_game.hud.caption("", _about["looks"][looked][1], true)
	looked += 1
	_holds = LOOKS_FOR
	_moved_on(["xp:15"])


func _moved_on(effects: Array) -> void:
	_game._after_talk(_game.record.story.act(effects, _game.record))


## The hero has pressed something after all.
func resisted(action: String) -> void:
	if sitting and action in ["light", "strong", "ultimate", "dodge", "swap"] and _since >= AGAIN and not _game.rests():
		_move()


func _move() -> void:
	_since = 0.0
	moved += 1
	if _time < float(_about["raiders"]) or _flying >= 0.0:
		_time = maxf(_time - BACK, 0.0)
	_game.impact.sound.play("parry", -4.0, 0.8)
	_game.camera.kick(Vector3.DOWN, 0.2)
	_me.flash_white()
	if moved == 1:
		_game.hud.caption("", _about["taps"], true)
	else:
		_game.hud.caption(World.person("guchi")["name"], "Again.", true)


func _sit() -> void:
	sitting = true
	_time = 0.0
	_since = 0.0
	_game.hero.position = place(_about["seat"])
	_game.hero.turn_to(place(_about["him"]) - _game.hero.position)
	_me = Person.new("Hero")
	_game.scenery.add_child(_me)
	_me.dress(_game.hero.appearance, _game.hero.shown, _game.hero.tint)
	_me.position = place(_about["seat"])
	var way: Vector3 = place(_about["him"]) - _me.position
	_me.rotation.y = atan2(way.x, way.z)
	_me.live("sit_floor")
	_game.hero.visible = false
	_moved_on(["scene:mat_sit"])


func _rise() -> void:
	sitting = false
	if _me != null:
		_me.queue_free()
		_me = null
		_game.hero.visible = true
	for one: Person in _men:
		one.queue_free()
	_men.clear()
	_flying = -1.0


# --- What happens around the two

func _buzz() -> void:
	var at: float = float(_about["wasp"])
	_wasp.visible = _time > at - 4.0 and _time < at + 9.0
	if not _wasp.visible:
		return
	var nose: Vector3 = _me.position + Vector3(0, 0.86, 0) + _me.facing() * 0.17
	var far: float = clampf(absf(_time - at - 2.5) - 2.5, 0.0, 4.0)
	_wasp.position = nose + Vector3(sin(_time * 7.0), 0.4 + sin(_time * 11.0) * 0.3, cos(_time * 5.0)) * far * 0.4
	_wasp.rotation.y = _time * (3.0 if far > 0.0 else 0.4)


## They come along the bridge, behind the hero.
func _send_raiders(delta: float) -> void:
	var at: float = _time - float(_about["raiders"])
	if at < 0.0 or _splashes >= 3 or _flying >= 0.0 and _men.is_empty():
		return
	if _men.is_empty():
		for one: Array in MEN:
			var man: Person = Person.new("Hero", one[2])
			_game.scenery.add_child(man)
			man.dress(Appearance.stranger(one[1]), {}, Color("#6d5b4c"))
			man.position = place([-11.5, one[0]])
			man.rotation.y = PI * 0.5
			man.play("walk", 0.0, 0.7)
			_men.append(man)
	for i: int in _men.size():
		_men[i].tick(delta)
		if _flying < 0.0 and _men[i].position.x < place(_about["seat"]).x - 2.0 - 0.5 * i:
			_men[i].position.x += delta * 0.85
	if _flying < 0.0 and _time >= float(_about["falls"]):
		_flying = 0.0
		_game.impact.sound.play("contact_pole", 2.0, 1.7)
		_game.camera.kick(Vector3.DOWN, 0.5)
		for man: Person in _men:
			man.flash_white()
			man.play("broken", 0.05)


func _fly_off(delta: float) -> void:
	if _flying < 0.0 or _men.is_empty():
		return
	_flying += delta
	for i: int in _men.size():
		var time: float = _flying - i * 0.22
		if time <= 0.0:
			continue
		if time < delta * 1.5:
			_game.impact.sound.play("body_heavy", 1.0, 0.9 + i * 0.1)
		_men[i].position += Vector3(-2.0, 5.5 - 13.0 * time, [-5.0, 5.0, 4.0][i]) * delta
		_men[i].rotation.z += delta * 3.0
	if _flying > 3.0 + _splashes * 0.45:
		_game.impact.sound.play("splash", -9.0, 0.8 + 0.1 * _splashes)
		_splashes += 1
	if _splashes >= 3:
		for man: Person in _men:
			man.queue_free()
		_men.clear()


func _let_leaf_fall() -> void:
	var left: float = float(_about["until"]) - _time
	_leaf.visible = left < LEAF
	var middle_of: Vector3 = (place(_about["seat"]) + place(_about["him"])) * 0.5
	var high: float = maxf(left - 1.6, 0.0) / LEAF
	_leaf.position = middle_of + Vector3(sin(_time * 2.2) * high * 1.6, 0.05 + high * 5.0, cos(_time * 1.9) * high * 1.3)
	_leaf.rotation = Vector3(sin(_time * 3.0) * high, _time * 1.5 * minf(high * 6.0, 1.0), 0)


## From noon to dusk, and for as long as he teaches it stays that way near the bridge.
func shade() -> Color:
	if sitting:
		var share: float = _time / float(_about["until"])
		return NOON.lerp(LATE, smoothstep(0.1, 0.7, share)).lerp(DUSK, smoothstep(0.7, 1.0, share))
	if Story.all_hold(["flag:sat_dusk", "!flag:bridge_done"], _game.record):
		return DUSK.lerp(NOON, smoothstep(24.0, 60.0, _game.hero.position.distance_to(place([0, 0]))))
	return Color.WHITE


func keeps_still() -> bool:
	return sitting


func busy() -> bool:
	return sitting


func back() -> float:
	return -1.0


func status() -> String:
	return Words.say("Do nothing. You can look. You can't touch")


func signs() -> Array[Dictionary]:
	if on() and not sitting and not _things.is_empty():
		return [{"at": place(_about["seat"]) + Vector3(0, 1.5, 0), "seal": "坐", "ink": PaperTheme.SEAL, "text": "The straw mat"}]
	return []


func _build() -> void:
	for at: Array in [_about["seat"], _about["him"]]:
		var mat: Brushwork = Brushwork.new()
		mat._cone(Vector3.ZERO, 0.56, Vector3(0, 0.07, 0), 0.52, Color("b39a62"), 12)
		mat._cone(Vector3(0, 0.07, 0), 0.34, Vector3(0, 0.085, 0), 0.30, Color("8f7a4c"), 10)
		_put(mat, place(at))
	var sword: MeshInstance3D = MeshInstance3D.new()
	sword.mesh = Person.weapon_mesh("Sword")
	sword.material_override = Ink.material("ink")
	_sword = sword
	_game.scenery.add_child(sword)
	_things.append(sword)
	sword.position = place(_about["him"]) + Vector3(-0.34, 0.36, -0.42)
	sword.rotation = Vector3(PI * 0.5, 0, 0)
	var wasp: Brushwork = Brushwork.new()
	wasp._cone(Vector3(0, 0, -0.06), 0.006, Vector3(0, 0, 0), 0.03, Color("d99a26"), 6)
	wasp._cone(Vector3(0, 0, 0), 0.03, Vector3(0, 0, 0.05), 0.018, Color("2c2620"), 6)
	wasp.box(Vector3(-0.07, 0.02, -0.03), Vector3(0.07, 0.026, 0.0), Color("e9e4d6"), 0.2)
	_wasp = _put(wasp, place([0, 0]))
	_wasp.visible = false
	var leaf: Brushwork = Brushwork.new()
	leaf._blade([Vector3(0, 0, -0.17), Vector3(0.05, 0.01, 0), Vector3(0, 0, 0.19), Vector3(-0.05, 0.01, 0)], Color("93a64a"), Color("c0b560"))
	_leaf = _put(leaf, place([0, 0]))
	_leaf.visible = false


func _put(paint: Brushwork, at: Vector3) -> Node3D:
	var made: Node3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(made)
	made.position = at
	_things.append(made)
	return made


func looks_at(scene: String) -> Vector3:
	return place([0, 0]) if scene in ["bridge_him", "mat_sit", "sundown", "war", "lone", "closing"] else Vector3.INF


func leave() -> void:
	_rise()
	for one: Node3D in _things:
		one.queue_free()
	_things.clear()
