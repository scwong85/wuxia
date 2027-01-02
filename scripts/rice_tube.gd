class_name RiceTube
extends SetPiece
## Rice in a piece of bamboo, in the fire. It hisses and it ticks, and then it goes pop, and that is supper. Before that it is raw, and a
## moment later it is charcoal.
##   "man": [x, z, look]   "fire": [x, z]   "who"   "lines": {"on", "raw", "burnt"}   "gives"

const REACH: float = 2.6
const WINDOW: float = 1.5
const SOONEST: float = 5.0
const LATEST: float = 9.5

var cooking: bool = false
var failed: int = 0
var _time: float = 0.0
var _pops: float = 0.0
var _popped: bool = false
var _tick: float = 0.0
var _man: Person = null
var _fire: Node3D = null
var _tube: Node3D = null
var _steam: Node3D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func tick(delta: float) -> void:
	if _man == null:
		if _near(place([0, 0]), 30.0):
			_build()
		return
	_man.tick(delta)
	_fire.scale = Vector3(1.0, 1.0 + 0.12 * sin(_game.now * 0.011) + 0.07 * sin(_game.now * 0.023), 1.0)
	if not cooking:
		return
	_time += delta
	_tick -= delta
	if _tick <= 0.0 and not _popped:  # it ticks faster and faster
		_tick = lerpf(1.0, 0.22, clampf(_time / _pops, 0.0, 1.0))
		_game.impact.sound.play("dry", -14.0, 1.8)
	_tube.rotation.z = PI * 0.5 + sin(_game.now * 0.05) * 0.02 * clampf(_time / _pops, 0.0, 1.0)
	if not _popped and _time >= _pops:
		_popped = true
		_game.impact.sound.play("break", 3.0, 1.7)
		_game.camera.kick(Vector3.UP, 0.15)
	_steam.visible = _popped
	_steam.position.y = 0.6 + fposmod(_time - _pops, 0.5)
	if _game.hero.position.distance_to(place(_about["fire"])) > REACH * 3.0:  # nobody is minding it
		cooking = false
		_tube.visible = false
		_steam.visible = false
	elif _time > _pops + WINDOW:
		_end("burnt", "shatter")


func at_hand() -> Dictionary:
	if _man == null or spent() or _game.in_fight() or place(_about["fire"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Take it off the fire"), "call": _take} if cooking else {"text": Words.say("Put some rice on"), "call": _put_on}


func _put_on() -> void:
	cooking = true
	_popped = false
	_time = 0.0
	_tick = 0.8
	_pops = _rng.randf_range(SOONEST, LATEST)
	_tube.visible = true
	_say("on", _about["who"], _about["lines"]["on"])


func _take() -> void:
	if not _popped:
		_end("raw", "contact_pole")
		return
	cooking = false
	_tube.visible = false
	_steam.visible = false
	_game.impact.sound.play("parry", -4.0, 1.2)
	finish(_about)


func _end(how: String, sound: String) -> void:
	cooking = false
	failed += 1
	_tube.visible = false
	_steam.visible = false
	_game.impact.sound.play(sound, -4.0)
	_game.hud.caption(World.person(_about["who"])["name"], _about["lines"][how], true)


func signs() -> Array[Dictionary]:
	if _man == null or spent() or place(_about["fire"]).distance_to(_game.hero.position) > 14.0:
		return []
	if cooking and _popped:
		return [{"at": place(_about["fire"]) + Vector3(0, 1.7, 0), "seal": "熟", "ink": PaperTheme.SEAL, "text": "Pop! Now!", "always": true}]
	return [{"at": place(_about["fire"]) + Vector3(0, 1.7, 0), "seal": "饭", "ink": PaperTheme.INK, "text": "Rice in bamboo"}]


func status() -> String:
	return Words.say("Listen for the pop") if cooking else ""


func busy() -> bool:
	return cooking


func back() -> float:
	return -0.5


func _build() -> void:
	var at: Array = _about["man"]
	_man = Person.new("Hero")
	_game.scenery.add_child(_man)
	_man.dress(Appearance.stranger(int(at[2])), {}, Color("#8d8a80"))
	_man.position = place(at)
	var way: Vector3 = place(_about["fire"]) - _man.position
	_man.rotation.y = atan2(way.x, way.z)
	_man.live("sit")
	var paint: Brushwork = Brushwork.new()
	for i: int in 5:
		var out: Vector3 = Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0))
		paint._cone(out * 0.46 + Vector3(0, 0.05, 0), 0.07, out * 0.06 + Vector3(0, 0.3, 0), 0.05, Color("4d3c2c"), 6)
		paint._cone(out * 0.14, 0.12, out * 0.05 + Vector3(0, 0.45 + 0.1 * (i % 2), 0), 0.01, Color("e8892f") if i % 2 == 0 else Color("d3452a"), 5)
	_fire = _put(paint)
	var tube: Brushwork = Brushwork.new()
	tube._cone(Vector3(0, -0.42, 0), 0.085, Vector3(0, 0.42, 0), 0.085, Brushwork.CANE_TOP, 8)
	tube._cone(Vector3(0, -0.44, 0), 0.095, Vector3(0, -0.38, 0), 0.095, Brushwork.CANE_OLD.darkened(0.3), 8)
	tube._cone(Vector3(0, 0.36, 0), 0.06, Vector3(0, 0.46, 0), 0.07, Brushwork.CANE_LEAF, 7)
	_tube = _put(tube)
	_tube.position.y += 0.42
	_tube.rotation.z = PI * 0.5
	_tube.visible = false
	var steam: Brushwork = Brushwork.new()
	for i: int in 3:
		steam._cone(Vector3(0.1 * (i - 1), 0.2 * i, 0), 0.09, Vector3(0.1 * (i - 1), 0.2 * i + 0.15, 0), 0.03, Color("fbf9f2"), 6)
	_steam = _put(steam)
	_steam.visible = false


func _put(paint: Brushwork) -> Node3D:
	var made: Node3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(made)
	made.position = place(_about["fire"])
	return made


func leave() -> void:
	if _man != null:
		for one: Node3D in [_man, _fire, _tube, _steam]:
			one.queue_free()
		_man = null
	cooking = false
