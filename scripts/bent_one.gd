class_name BentOne
extends SetPiece
## A great stalk, pulled over and tied down by its tip. Cut the rope, and whoever stands on the tip is gone: a raider for good, the hero to the
## top of a rock that no leap gets to. After a while it comes down again and is caught by its knot.
##   "root": [x, z]   "tip": [x, z]   "goal": [x, z] on the rock   "high": its height

const REACH: float = 2.7
const ON_IT: float = 1.15
const THROWS: float = 1.9
const TIED_AGAIN: float = 11.0
const FLIES: float = 1.5

var flung: int = 0  ## raiders
var rode: bool = false
var _up: float = 0.0  ## seconds until it is tied again
var _bent: Node3D = null
var _straight: Node3D = null
var _gone: Dictionary[Foe, Vector3] = {}


func tick(delta: float) -> void:
	if _bent == null:
		if _near(place([0, 0]), 45.0):
			_build()
		return
	if _up > 0.0:
		_up -= delta
		var since: float = TIED_AGAIN - _up
		_straight.rotation.x = sin(since * 9.0) * 0.16 * exp(-since * 1.1)
		if _up <= 0.0:
			_bent.visible = true
			_straight.visible = false
			_game.impact.sound.play("contact_pole", -8.0, 0.6)
	for foe: Foe in _gone.keys():
		if not is_instance_valid(foe) or not foe.alive():
			_gone.erase(foe)
		elif foe.leap == null:
			_gone.erase(foe)
			_game.impact.sound.play("body_heavy", 0.0, 0.7)
			if _game.shared.keeps():
				foe.health = 0.0
				foe.fall()
				Events.felled.emit(foe)
	if _up <= 0.0 and not _game.hero.leap and _rides():
		_say("on", "", "You're standing on it.")


func _rides() -> bool:
	return Fighter.flat(_game.hero.position - place(_about["tip"])).length() < ON_IT


func at_hand() -> Dictionary:
	if _bent == null or _up > 0.0 or _game.hero.leap != null or place(_about["tip"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Cut the rope you're standing on" if _rides() else "Cut through the rope"), "call": _cut}


func _cut() -> void:
	var tip: Vector3 = place(_about["tip"])
	_up = TIED_AGAIN
	_bent.visible = false
	_straight.visible = true
	_game.impact.sound.play("contact_pole", 3.0, 0.5)
	_game.impact.sound.play("swing_pole_heavy", 2.0, 0.8)
	_game.camera.kick(Vector3.DOWN, 0.8)
	var way: Vector3 = (place(_about["root"]) - tip).normalized()
	for foe: Foe in _game.foes.duplicate():
		if foe.alive() and not foe.waiting and foe.leap == null and foe.rank() != "boss" and foe.position.distance_to(tip) < THROWS:
			var leap: Leap = Leap.between(foe.position, foe.position + way * 17.0 + way.cross(Vector3.UP) * (flung % 3 - 1) * 3.0)
			leap.high = 11.0
			leap.seconds = 1.5
			foe.flash_white()
			foe.fly(leap)
			_gone[foe] = leap.to
			flung += 1
	if _rides():
		rode = true
		var up: Vector3 = high_place(_about["goal"][0], _about["high"], _about["goal"][1])
		var leap: Leap = Leap.between(_game.hero.position, up)
		leap.high = 7.0
		leap.seconds = FLIES
		_game.hero.fly(leap)
	elif flung > 0:
		_say("flung", "", "You looked for him up there for a while. Then you heard him, a good way off.")


func signs() -> Array[Dictionary]:
	if _bent == null or _up > 0.0 or place(_about["tip"]).distance_to(_game.hero.position) > 14.0:
		return []
	return [{"at": place(_about["tip"]) + Vector3(0, 1.9, 0), "seal": "绳", "ink": PaperTheme.INK, "text": "The rope that holds it"}]


func _build() -> void:
	var root: Vector3 = place(_about["root"])
	var tip: Vector3 = place(_about["tip"])
	var long: float = root.distance_to(tip)
	var bent: Brushwork = Brushwork.new()
	var last: Vector3 = Vector3(0, -0.1, 0)
	for i: int in range(1, 13):  # a quarter of a ring and a bit
		var t: float = i / 12.0
		var next: Vector3 = Vector3(0, sin(PI * pow(t, 0.8)) * long * 0.62 + 0.35 * t, long * (t * t * 0.55 + t * 0.45))
		bent._cone(last, 0.19 - 0.011 * (i - 1), next, 0.18 - 0.011 * i, Brushwork.CANE_OLD.darkened(0.06 * (i % 2)), 6)
		if i > 5:
			bent._spray(next, i * 1.9, 1.3, Brushwork.CANE_LEAF.lerp(Brushwork.CANE_OLD, 0.3))
		last = next
	bent._cone(last + Vector3(0, 0.05, -0.1), 0.035, Vector3(0, 0.0, long + 0.1), 0.03, Color("c9b27a"), 5)  # the rope and its peg
	bent._cone(Vector3(0, -0.1, long + 0.1), 0.07, Vector3(0.05, 0.42, long + 0.16), 0.055, Brushwork.WOOD, 6)
	_bent = CellarRoom.made_of(bent)
	var straight: Brushwork = Brushwork.new()
	last = Vector3(0, -0.1, 0)
	for i: int in range(1, 9):
		var next: Vector3 = Vector3(0, long * 1.5 * i / 8.0, 0)
		straight._cone(last, 0.19 - 0.015 * (i - 1), next, 0.18 - 0.015 * i, Brushwork.CANE_OLD.darkened(0.06 * (i % 2)), 6)
		if i > 3:
			straight._spray(next, i * 1.9, 1.5, Brushwork.CANE_LEAF.lerp(Brushwork.CANE_OLD, 0.3))
		last = next
	_straight = CellarRoom.made_of(straight)
	var turn: float = atan2(tip.x - root.x, tip.z - root.z)
	for one: Node3D in [_bent, _straight]:
		_game.scenery.add_child(one)
		(one as MeshInstance3D).material_override = Ink.material("canes")
		one.position = root
		one.rotation.y = turn
	_straight.visible = false


func leave() -> void:
	if _bent != null:
		_bent.queue_free()
		_straight.queue_free()
		_bent = null
	_gone.clear()
	_up = 0.0
