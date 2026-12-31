class_name MatBeat
extends SetPiece
## Three weavers beat the reeds flat in turn, and the fourth mallet lies there. Whoever strikes on the fourth beat, time after time, eats with them.
## "people": [[x, z, look], ...] around the mat   "place": where the hero stands   "gives", "gear"

const BEAT: float = 0.56
const TIMES: int = 6  ## as often in time
const SLIPS: int = 3
const LATE: float = 0.21  ## seconds that a blow may be off
const REACH: float = 2.6

var playing: bool = false
var good: int = 0
var slips: int = 0
var _time: float = 0.0
var _beat: int = -1
var _struck: bool = false  ## in this round
var _people: Array[Person] = []
var _ring: MeshInstance3D
var _then: bool = false


func tick(delta: float) -> void:
	if not _near(place([0, 0]), 26.0):
		return
	if _people.is_empty():
		_come()
	_time += delta
	for one: Person in _people:
		one.tick(delta)
	if spent():
		return
	var beat: int = floori(_time / BEAT) % 4
	if beat != _beat:
		_beat = beat
		if beat < 3:
			_people[beat].play("staff_smash", 0.05, 1.5)
			if _game.hero.position.distance_to(place([0, 0])) < 14.0:
				_game.impact.sound.play("contact_pole", -5.0 if not playing else 0.0, [0.8, 0.9, 1.0][beat])
		elif playing and _game.hero.position.distance_to(place(_about["place"])) > REACH * 1.6:
			_stop("You've put the mallet down.")
	# The round of four ends half a beat after the fourth.
	var in_round: float = fposmod(_time - BEAT * 0.5, BEAT * 4.0)
	if playing and in_round < delta:
		if not _struck and _then:
			_slip()
		_struck = false
		_then = true
	if _ring != null:
		_ring.visible = playing
		_ring.set_instance_shader_parameter("closing", lerpf(0.97, 0.24, clampf(fposmod(_time - BEAT * 3.5, BEAT * 4.0) / (BEAT * 3.5), 0.0, 1.0)))


## Seconds from now to the nearest fourth beat.
func off() -> float:
	var at: float = fposmod(_time - BEAT * 3.0, BEAT * 4.0)
	return minf(at, BEAT * 4.0 - at)


func did(what: String) -> void:
	if not playing or not what in ["strike", "strong"] or _struck or spent():
		return
	if off() > LATE:
		if _then:
			_struck = true
			_slip()
		return
	_struck = true
	_then = true
	good += 1
	_game.impact.sound.play("parry", -2.0, 1.0 + 0.06 * good)
	_game.hero.show_art("firm", place([0, 0]), _game.hero.facing(), 0.8)
	if good >= TIMES:
		playing = false
		_say("done", _about["who"], "That's it! That's it! Put that thing down and sit. There's fish.")
		finish(_about)


func _slip() -> void:
	slips += 1
	_game.impact.sound.play("dry", -4.0)
	if slips >= SLIPS:
		good = 0
		slips = 0
		_game.hud.caption(World.person(_about["who"])["name"], "No, no. From the top. It goes one, two, three, YOU.", true)


func at_hand() -> Dictionary:
	if playing or spent() or _people.is_empty() or _game.in_fight() or place(_about["place"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Take the fourth mallet"), "call": _begin}


func _begin() -> void:
	playing = true
	good = 0
	slips = 0
	_struck = false
	_then = false
	_say("begin", _about["who"], "One, two, three, you! Strike when the ring closes. Not before! A mat hears that.")


func _stop(why: String) -> void:
	playing = false
	_game.hud.toast(why, PaperTheme.INK, 4.0)


func status() -> String:
	return Words.say("In time: %d of %d") % [good, TIMES] if playing else ""


func busy() -> bool:
	return playing


func back() -> float:
	return 0.0


func signs() -> Array[Dictionary]:
	if spent() or playing or _people.is_empty() or place(_about["place"]).distance_to(_game.hero.position) > 15.0:
		return []
	return [{"at": place(_about["place"]) + Vector3(0, 2.2, 0), "seal": "席", "ink": PaperTheme.SEAL, "text": "The fourth mallet"}]


func _come() -> void:
	for one: Array in _about["people"]:
		var who: Person = Person.new("Hero", "Staff")
		_game.scenery.add_child(who)
		who.dress(Appearance.stranger(int(one[2])), {}, Color("#8d8a80"))
		who.position = place(one)
		who.rotation.y = atan2(place([0, 0]).x - who.position.x, place([0, 0]).z - who.position.z)
		who.play("staff_idle", 0.0)
		_people.append(who)
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2.ONE * 5.0
	_ring = MeshInstance3D.new()
	_ring.mesh = flat
	_ring.material_override = Ink.material("lead_ring")
	_game.scenery.add_child(_ring)
	_ring.position = place([0, 0]) + Vector3(0, 0.12, 0)
	_ring.set_instance_shader_parameter("inner", 0.24)
	_ring.set_instance_shader_parameter("marks", 0.0)


func leave() -> void:
	for one: Person in _people:
		one.queue_free()
	_people.clear()
