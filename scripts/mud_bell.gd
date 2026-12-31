class_name MudBell
extends SetPiece
## A great bell lies in the bed of the river, with DO NOT written on it. Whoever rings it calls everybody at the Landing who has a hook,
## in three waves, and the river as well. What stands above the water when it comes is a good place to be.
## Its bands are the waves.

const REACH: float = 4.4
const BREATH: float = 1.4

var wave: int = 0
var _bell: MeshInstance3D
var _in: float = 0.0
var _begun: bool = false


func bell() -> Vector3:
	return place([0, 0])


func on() -> bool:
	return wave > 0 and not spent()


func tick(delta: float) -> void:
	for i: int in bands():
		if not band(i).here and not band(i).paid:
			band(i).gone = i >= wave
	if _bell == null and _near(bell(), 60.0):
		_bell = Place.single("Bell")
		_game.scenery.add_child(_bell)
		_bell.position = bell() + Vector3(0, 0.1, 0)
		_bell.position.y = -0.5
		_bell.scale = Vector3.ONE * float(_about.get("size", 3.0))
		_bell.rotation = Vector3(0.26, 0.6, 0.2)
	if _near(bell(), 14.0):
		_say("near", "", "It must have weighed as much as a house. It had come up out of the river bed when the water fell, leaning a little, with weeds in its mouth. DO NOT, somebody had written on it in chalk.")
	if _game.tide != _tide:
		if _game.tide > 230010 and _game.tide <= 230010 + bands():
			_follow(_game.tide)
		_tide = _game.tide
	if not on():
		return
	if _game.shared.keeps():
		var now: Band = band(wave - 1)
		_begun = _begun or now.here and now.up()
		if _begun and not now.up() and (now.gone or now.paid or now.here):
			_in += delta
			if _in > BREATH:
				_in = 0.0
				_begun = false
				if wave < bands():
					_go_to(230010 + wave + 1)
				else:
					_say("after", "", "There was writing around the rim, cast in the bronze. For those who crossed. And a year. You counted back on your fingers, twice.")
					finish(_about)


func _follow(tide: int) -> void:
	super(tide)
	wave = tide - 230010
	if wave == 1:
		_game.impact.sound.play("parry", 6.0, 0.3)
		_game.impact.sound.play("body_heavy", 4.0, 0.3)
		_game.camera.kick(Vector3.DOWN, 1.4)
		_game.zone.tides.hurry(26.0)
		_game.hud.announce("The bell in the mud", "Everybody heard that. The river, too. When it comes, stand on something.")


func at_hand() -> Dictionary:
	if wave > 0 or spent() or _bell == null or _game.in_fight() or bell().distance_to(_game.hero.position) > REACH or _game.zone.tides.is_in():
		return {}
	return {"text": Words.say("Ring it all the same"), "call": func() -> void: _go_to(230011)}


func busy() -> bool:
	return on() and _near(bell(), 45.0)


func status() -> String:
	return Words.say("Wave %d of %d") % [wave, bands()] + ("   ·   " + _game.zone.tides.status() if _game.zone.tides.status() != "" else "")


func trick() -> String:
	return "Fight them on the mud, and be on a boat, a rock or the bell when the river comes. It takes them away for you."


func back() -> float:
	return 4.0


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if wave == 0 and not spent() and _bell != null and bell().distance_to(_game.hero.position) < 24.0:
		made.append(LeadMark.sign_over(bell() + Vector3(0, 4.2, 0), "莫敲", "Do not"))
	return made


func leave() -> void:
	if _bell != null:
		_bell.queue_free()
		_bell = null
