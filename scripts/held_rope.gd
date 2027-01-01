class_name HeldRope
extends SetPiece
## Somebody hangs on a rope, and the other end is in the hero's hands. Three raiders come. The hero can strike, but not step away.
##   "rope": [x, z] where one stands   "gives", "gear"

const LASTS: float = 14.0

var held: float = -1.0
var _at: Vector3
var _picker: Person = null
var _line: Node3D = null


func busy() -> bool:
	return held >= 0.0


func status() -> String:
	return Words.say("Don't let go! %d") % maxi(ceili(LASTS - held), 0) if held < LASTS else Words.say("Don't let go until they're gone")


func at_hand() -> Dictionary:
	if spent() or busy() or not _game.hero.alive() or _game.hero.position.distance_to(place(_about["rope"])) > 2.2:
		return {}
	return {"text": Words.say("Take the rope"), "call": _take}


func signs() -> Array[Dictionary]:
	if spent() or busy() or place([0, 0]).distance_to(_game.hero.position) > 17.0:
		return []
	return [{"at": place(_about["rope"]) + Vector3(0, 2.2, 0), "seal": "绳", "ink": PaperTheme.SEAL, "text": "Help!"}]


func _take() -> void:
	held = 0.0
	_at = place(_about["rope"])
	_game.hero.position = _at
	_say("go", "", _about["say"])
	band().absent = false
	band().alarm = 60.0


func tick(delta: float) -> void:
	band().absent = not busy() and not band().here
	if _line == null and _near(place([0, 0]), 40.0):
		var paint: Brushwork = Brushwork.new()
		paint._cone(Vector3(0, 0.25, -0.6), 0.16, Vector3(0, 0.95, -0.6), 0.14, Brushwork.WOOD, 7)
		paint._cone(Vector3(0, 0.8, -0.6), 0.04, Vector3(0, 0.1, 2.2), 0.04, Brushwork.PLANK, 5)
		paint._cone(Vector3(0, 0.1, 2.2), 0.04, Vector3(0, -7.0, 2.4), 0.04, Brushwork.PLANK, 5)
		_line = CellarRoom.made_of(paint)
		_game.scenery.add_child(_line)
		_line.position = place(_about["rope"])
	if _picker != null:
		_picker.tick(delta)
	if not busy():
		return
	var hero: Fighter = _game.hero
	if not hero.alive() or hero.position.distance_to(_at) > 12.0:
		held = -1.0
		if band().here:
			band().restore()
		return
	held += delta
	if not band().here:
		band().alarm = 5.0
	elif band().up():
		band().notice()
	if hero.leap != null:
		hero.leap = null
		hero._rest()
	hero.position = hero.position.move_toward(_at, delta * 30.0)
	hero.push = Vector3.ZERO
	if held >= LASTS and band().here and not band().up():
		held = -1.0
		_picker = Person.new("Hero")
		_game.scenery.add_child(_picker)
		_picker.dress(Appearance.stranger(20), {}, Color("#7d8a5c"))
		_picker.position = _at + Vector3(1.4, 0, -0.6)
		_picker.live("sit_floor")
		finish(_about)
		_say("thanks", _about["who"], _about["thanks"])


func leave() -> void:
	_line = null
	_picker = null
