class_name StuckBoat
extends SetPiece
## A boat with three people on it sits fast in the mud, and the river is coming. Cut her two ropes, throw out the sacks of ballast, and push
## before the water is there: then she floats. Otherwise they climb on the roof and wait for the next low water.
##   "ropes": two places   "ballast": where the sacks lie   "push": where one pushes   "people": looks   "who", "gives", "gear"

const REACH: float = 2.4
const SACKS: int = 3
const PUSHES: int = 5
const STEADY: float = 12.0  ## metres that she goes when she is free

var cut: int = 0  ## a bit for each rope
var sacks: int = 0
var pushed: int = 0
var free: bool = false
var _boat: Node3D
var _people: Array[Person] = []
var _ropes: Array[MeshInstance3D] = []
var _heap: Array[MeshInstance3D] = []
var _slid: float = 0.0
var _was_in: bool = false


func _here() -> bool:
	return _near(place([0, 0]), 40.0)


func ready_to_push() -> bool:
	return cut == 3 and sacks >= SACKS


func tick(delta: float) -> void:
	if not _here():
		return
	if _boat == null:
		_build()
	var tides: Tides = _game.zone.tides
	for one: Person in _people:
		one.tick(delta)
	if free or spent():
		_slid = minf(_slid + delta * 1.3 * maxf(tides.share(), 0.15), STEADY)
	_place_boat(tides.share())
	if spent() or free:
		return
	if _near(place([0, 0]), 13.0):
		_say("near", _about["who"], "You there! Yes, you, with the legs! She's stuck, and the river isn't going to wait until my husband's finished praying!")
	if tides.is_in() and not _was_in and tides.under_water(place([0, 0])):
		_was_in = true
		if not free and _near(place([0, 0]), 40.0) and (cut > 0 or sacks > 0):
			_game.hud.caption(World.person(_about["who"])["name"], "Well, that's that. We'll sit on the roof. We sat on it yesterday, too.", true)
		pushed = 0
	elif not tides.is_in():
		_was_in = false


func at_hand() -> Dictionary:
	if spent() or free or _boat == null or _game.zone.tides.is_in() or _game.in_fight():
		return {}
	var at: Vector3 = _game.hero.position
	for i: int in 2:
		if cut & (1 << i) == 0 and place(_about["ropes"][i]).distance_to(at) < REACH:
			return {"text": Words.say("Cut the rope"), "call": func() -> void:
				cut |= 1 << i
				_ropes[i].visible = false
				_game.impact.sound.play("contact_blade", 0.0, 1.2)}
	if sacks < SACKS and place(_about["ballast"]).distance_to(at) < REACH:
		return {"text": Words.say("Throw out a sack of sand"), "call": func() -> void:
			_heap[sacks].visible = false
			sacks += 1
			_game.impact.sound.play("land", 0.0, 0.8)}
	if ready_to_push() and place(_about["push"]).distance_to(at) < REACH + 0.4:
		return {"text": Words.say("Push!"), "call": _push}
	return {}


func _push() -> void:
	pushed += 1
	_game.impact.sound.play("body_heavy", -2.0, 0.7 + pushed * 0.06)
	_game.camera.kick(Vector3.LEFT, 0.3)
	if pushed >= PUSHES:
		free = true
		_say("free", _about["who"], "She's moving! Would you look at that, she's moving! Twenty years I've been married to this boat!")
		finish(_about)


func busy() -> bool:
	return not spent() and _boat != null and (cut > 0 or sacks > 0) and _near(place([0, 0]), 18.0) and not _game.in_fight()


func back() -> float:
	return 2.0


func status() -> String:
	return Words.say("Ropes %d/2   ·   Ballast %d/%d   ·   Pushed %d/%d   ·   The river comes in %d") % [(cut & 1) + (cut >> 1), sacks, SACKS, pushed, PUSHES, ceili(_game.zone.tides.until())]


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if spent() or free or _boat == null or place([0, 0]).distance_to(_game.hero.position) > 18.0 or _game.zone.tides.is_in():
		return made
	for i: int in 2:
		if cut & (1 << i) == 0:
			made.append(LeadMark.sign_over(place(_about["ropes"][i]) + Vector3(0, 1.8, 0), "绳", "Cut the rope"))
	if sacks < SACKS:
		made.append(LeadMark.sign_over(place(_about["ballast"]) + Vector3(0, 1.8, 0), "沙", "Throw out a sack of sand"))
	if ready_to_push():
		made.append(LeadMark.sign_over(place(_about["push"]) + Vector3(0, 2.2, 0), "推", "Push!"))
	return made


func _place_boat(share: float) -> void:
	var way: float = smoothstep(0.0, STEADY, _slid) * STEADY
	_boat.position = place([0, 0]) + Vector3(way * _side(), 0.02 + 0.08 * share, 0)
	_boat.rotation.z = 0.10 * (1.0 - share) if _slid <= 0.0 else sin(_game.now * 0.0012) * 0.03
	for i: int in _people.size():
		_people[i].position = _boat.position + Vector3((-1.7 + 1.6 * i) * _side(), 0.75, 0.25 * (i % 2))


func _build() -> void:
	_boat = Place.single("Boat")
	_boat.scale = Vector3(2.0, 1.6, 2.0)
	_game.scenery.add_child(_boat)
	for look: int in _about["people"]:
		var one: Person = Person.new("Hero")
		_game.scenery.add_child(one)
		one.dress(Appearance.stranger(look), {}, Color("#8d8a80"))
		one.live(["arms_folded", "idle", "idle"][_people.size()])
		_people.append(one)
	for i: int in 2:
		var rope: Brushwork = Brushwork.new()
		var from: Vector3 = place(_about["ropes"][i])
		rope.box(Vector3(-0.1, 0, -0.1), Vector3(0.1, 1.0, 0.1), Brushwork.WOOD)
		rope.box(Vector3(-0.17, 0.62, -0.17), Vector3(0.17, 0.82, 0.17), Brushwork.RUSH, 0.4)
		var made: MeshInstance3D = Carts._mesh_of(rope)
		_game.scenery.add_child(made)
		made.position = from
		_ropes.append(made)
	for i: int in SACKS:
		var sack: Brushwork = Brushwork.new()
		sack.box(Vector3(-0.4, 0, -0.28), Vector3(0.4, 0.36, 0.28), Brushwork.WALL.darkened(0.12), 0.8)
		var made: MeshInstance3D = Carts._mesh_of(sack)
		_game.scenery.add_child(made)
		made.position = place(_about["ballast"]) + Vector3([-0.45, 0.45, 0.0][i], [0.0, 0.0, 0.34][i], 0)
		_heap.append(made)
	if spent():
		_slid = STEADY
		for one: Node3D in _ropes + _heap:
			one.visible = false


func leave() -> void:
	for one: Node3D in _people + _ropes + _heap + ([_boat] if _boat != null else []):
		one.queue_free()
	_people.clear()
	_ropes.clear()
	_heap.clear()
	_boat = null
