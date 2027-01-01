class_name UmbrellaFlight
extends SetPiece
## A Night Walker came down here with an umbrella, and won't need it for a while. Whoever opens it glides off the cliff, as far as they can steer.
##   "lies": [x, z]   "text"

var flights: int = 0
var _lying: Node3D = null
var _over: Node3D = null


func busy() -> bool:
	return _game.hero.leap is Glide


func back() -> float:
	return 7.0


func status() -> String:
	return Words.say("Steer. You can only go down")


func lies_there() -> bool:
	return band().gone or band().here and not band().up()


func at_hand() -> Dictionary:
	if not lies_there() or busy() or _game.hero.leap != null or _game.hero.position.distance_to(place(_about["lies"])) > 2.3 or _game.in_fight():
		return {}
	return {"text": Words.say("Open the umbrella"), "call": _open}


func signs() -> Array[Dictionary]:
	return [{"at": place(_about["lies"]) + Vector3(0, 2.0, 0), "seal": "伞", "ink": PaperTheme.INK, "text": "A borrowed umbrella"}] if lies_there() and not busy() and place(_about["lies"]).distance_to(_game.hero.position) < 16.0 else [] as Array[Dictionary]


func _open() -> void:
	flights += 1
	_say("go", "", _about["say"])
	_game.hero.face(Vector3.BACK)
	_game.hero.fly(Glide.begin(_game.hero))
	_game.impact.sound.play("burst", -4.0, 1.5)


func tick(_delta: float) -> void:
	if _lying == null and _near(place([0, 0]), 40.0):
		_lying = CellarRoom.made_of(RopeGuard.umbrella())
		_game.scenery.add_child(_lying)
		_lying.position = place(_about["lies"]) + Vector3(0, 0.5, 0)
		_lying.rotation = Vector3(0, 0, 1.9)
	if _lying != null:
		_lying.visible = lies_there() and not busy()
	if busy() and _over == null:
		_over = CellarRoom.made_of(RopeGuard.umbrella())
		_game.hero.add_child(_over)
		_over.position = Vector3(0, 1.2, 0.1)
	elif not busy() and _over != null:
		_over.queue_free()
		_over = null


func leave() -> void:
	_lying = null
	if is_instance_valid(_over):
		_over.queue_free()
	_over = null
