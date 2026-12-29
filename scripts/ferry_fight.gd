class_name FerryFight
extends RefCounted
## The fight at the old ferry house. The one who speaks first stands in a boat in the middle of a pool that nobody can leap across.
## Mistress Shen kneels on the shore and freezes a way to him; it holds for a few breaths, and at most a third of him can be won each time.
## While there is no ice, the people of the landing come for her, and each time one of them reaches her it takes longer. Once she begins
## to speak along with them, somebody has to stand by her before she can go on.
## The keeper of a party decides, and says so with the tide of the place; everybody lays and breaks the same ice.
## It belongs to a spot with "ice" (see data/zones.json): {pool, r, shore, landing: [x, z], who}.

enum Part { WAIT, ICE, HELP }

const FIRST: float = 6.0  ## seconds until there is ice
const LATER: float = 9.0
const AFTER_HELP: float = 2.5
const HOLDS: float = 13.0
const LEAVES: float = 4.0  ## seconds to get back after he has been struck enough
const WARNS: float = 4.0  ## seconds before it breaks
const HELD_FOR: float = 4.0  ## seconds beside her
const BESIDE: float = 2.8
const LATE: float = 0.9  ## seconds that each blow on her costs
const MOST_LATE: float = 5.0
const WIDE: float = 3.0
const PIECES: int = 5
const ROUNDS: int = 3

var part: Part = Part.WAIT
var turn: int = 0  ## how often he has been struck back
var beside: float = 0.0
var _game: Journey
var _index: int
var _center: Vector2
var _round: float
var _shore: Vector3
var _landing: Vector3
var _who: String
var _boat: Node3D
var _sitting: Person  ## he, as long as nobody has come for him
var struck: bool = false  ## he has had enough for this time, and the ice is about to go
var _left: float = FIRST
var _late: float = 0.0
var _angle: float = 0.0
var _reach: float = 1.1
var _ice: Array[Dictionary] = []
var _going: Array[Dictionary] = []  ## pieces that sink: {built, for}
var _coming: float = 0.0
var _said: Dictionary[String, bool] = {}
var _tide: int = 0
var _on: bool = false


func _init(game: Journey, index: int, about: Dictionary) -> void:
	_game = game
	_index = index
	_center = Terrain.pair(about["pool"])
	_round = float(about["r"])
	_who = about["who"]
	_shore = Fighter.land.footing(Terrain.pair(about["shore"]), 0.6)
	_landing = Fighter.land.footing(Terrain.pair(about["landing"]), 0.6)
	Fighter.land.add({"at": about["pool"], "size": [6.8, 2.7], "top": 0.55})
	_boat = Place.single("Boat")
	_boat.scale = Vector3(2.0, 1.6, 2.0)
	_game.scenery.add_child(_boat)


func band() -> Band:
	return _game.bands[_game.zone.layout["spots"][_index]["bands"][0]]


func ferryman() -> Foe:
	for foe: Foe in band().foes:
		if foe.about.get("leads", false):
			return foe
	return null


func shen() -> Follower:
	for one: Follower in _game.followers:
		if one.id == _who:
			return one
	return null


func busy() -> bool:
	return _on and _game.hero.position.distance_to(_shore) < 26.0


## What stands at the top of the picture, or "".
func status() -> String:
	if not busy():
		return ""
	var beaten: String = Words.say("Ferryman struck back %d of %d") % [turn + int(struck), ROUNDS]
	match part:
		Part.ICE:
			return "%s   ·   %s" % [beaten, Words.say("The ice breaks in %d") % maxi(ceili(_left), 0)]
		Part.HELP:
			return "%s   ·   %s" % [beaten, Words.say("Go to her, and stand by her.")]
	return "%s   ·   %s" % [beaten, Words.say("New ice in %d") % maxi(ceili(_left), 0)]


func _anybody_out() -> bool:
	return _game.everyone.any(func(one: Fighter) -> bool: return not one is Foe and not one is Follower and one.alive() and _over(one.position))


func iced() -> bool:
	return not _ice.is_empty()


func tick(delta: float) -> void:
	var foe: Foe = ferryman()
	_on = foe != null and foe.alive() and band().mood != Band.Mood.AWAY
	_steer(delta, foe)
	_sink(delta)
	var she: Follower = shen()
	if she != null and _game.record.story.flags.has("ferry_seen") and not _game.record.story.flags.has("ferry_quiet"):
		she.kneels = _shore
		she.rotation.y = PI
		she.guards = 1.0 if _on else 0.0
	if not _on:
		if iced() and (foe == null or not foe.alive()):
			_melt(delta)
		if foe == null and (part != Part.WAIT or turn > 0):
			_begin_anew()
		return
	foe.far_off = part != Part.ICE or not iced() or struck
	foe.keeps = float(ROUNDS - 1 - turn) / ROUNDS
	if _game.tide != _tide:
		_follow(_game.tide)
	_left -= delta
	match part:
		Part.WAIT:
			_say("hands", _who, "Keep them away from my hands.", 1.5)
			_wait(she)
		Part.ICE:
			_lay(delta)
			if _left < WARNS:
				_tremble()
				_say("back%d" % turn, _who, "It's going. Get off it!")
			_keep_dry()
			if foe.worn and not struck:
				struck = true
				foe.worn = false
				_left = minf(_left, LEAVES)
				_game.hud.announce("He reels", "Off the ice, back to the shore!")
		Part.HELP:
			if _near_her():
				beside += delta
	if _game.shared.keeps():
		_lead(foe)


## What comes next, for all games of the party.
func _lead(foe: Foe) -> void:
	match part:
		Part.WAIT:
			if _left <= 0.0:
				_go_to(Part.ICE)
		Part.ICE:
			if struck and (_left <= 0.0 or not _anybody_out()):
				turn = mini(turn + 1, ROUNDS - 1)
				_go_to(Part.HELP if turn == ROUNDS - 1 else Part.WAIT)
			elif not struck and _left <= 0.0:
				_go_to(Part.WAIT)
		Part.HELP:
			if beside >= HELD_FOR:
				_go_to(Part.WAIT)


func _go_to(next: Part) -> void:
	_game.set_tide(1 + turn * Part.size() + next)
	_follow(_game.tide)


func _follow(tide: int) -> void:
	var before: Part = part
	_tide = tide
	if tide <= 0:
		_begin_anew()
		return
	turn = (tide - 1) / Part.size()
	part = (tide - 1) % Part.size() as Part
	_late = 0.0
	match part:
		Part.WAIT:
			_left = AFTER_HELP if before == Part.HELP else LATER
			if before == Part.HELP:
				_game.hud.caption(World.person(_who)["name"], "Thank you. Again.")
		Part.ICE:
			_left = HOLDS
			_coming = 0.0
			_game.hud.caption(World.person(_who)["name"], "Now.")
			if turn == 0:
				_game.hud.announce("The ice holds", "Three times, before the ice breaks. Each time, get back to the shore.")
		Part.HELP:
			beside = 0.0
			_game.hud.caption(World.person(_who)["name"], "It was…")
			_game.hud.toast("Go to her, and stand by her.", PaperTheme.SEAL, 6.0)
	if before == Part.ICE and part != Part.ICE:
		_break()
		if part == Part.WAIT:
			_game.hud.announce("The ice has broken", "Keep them away from Mistress Shen until she has made a new one.")
		struck = false


func _begin_anew() -> void:
	if iced():
		_break()
	part = Part.WAIT
	struck = false
	turn = 0
	beside = 0.0
	_left = FIRST
	_tide = 0
	if _game.shared.keeps() and _game.tide != 0:
		_game.set_tide(0)


func _wait(she: Follower) -> void:
	if she == null:
		return
	if she.struck_by > 0:
		she.struck_by = 0
		if _late < MOST_LATE:
			_late += LATE
			_left += LATE
		_say("well", _who, "I'm all right. Don't look at me. Look at him.")


func _near_her() -> bool:
	return _game.everyone.any(func(one: Fighter) -> bool: return not one is Foe and not one is Follower and one.alive() and one.position.distance_to(_shore) < BESIDE)


## Each only once in a fight.
func _say(key: String, who: String, text: String, after: float = 0.0) -> void:
	if not _said.has(key) and (after == 0.0 or _left < LATER - after and turn > 0 or _left < FIRST - after):
		_said[key] = true
		_game.hud.caption(World.person(who)["name"] if who != "" else "", text)


# --- The boat

func _steer(delta: float, foe: Foe) -> void:
	var rests: bool = part == Part.ICE and _on or foe != null and not foe.alive()
	_reach = move_toward(_reach, 0.0 if rests else 1.1, delta * 1.4)
	if rests:
		_boat.rotation.y = lerp_angle(_boat.rotation.y, 0.0, minf(delta * 4.0, 1.0))
	elif not _game.record.story.flags.has("ferry_quiet"):
		_angle += delta * 0.55
		_boat.rotation.y = -_angle + PI * 0.5
	var at: Vector2 = _center + Vector2.RIGHT.rotated(_angle) * _reach
	_boat.position = Vector3(at.x, 0.04 + 0.03 * sin(_game.now * 1.7), at.y)
	var there: Vector3 = Vector3(at.x, 0.55, at.y)
	var waits: bool = foe == null and not _game.record.story.flags.has("ferry_quiet")
	if waits and _sitting == null and there.distance_to(_game.hero.position) < Journey.SEEN:
		_sitting = Person.new("Hero", "Staff")
		_game.scenery.add_child(_sitting)
		_sitting.dress(Appearance.stranger(int(StyleData.enemies()["ferryman"]["looks"][0])), {}, Color("#8d8a80"))
		_sitting.play("staff_idle")
	elif not waits and _sitting != null:
		_sitting.queue_free()
		_sitting = null
	if _sitting != null:
		_sitting.position = there
		_sitting.rotation.y = _boat.rotation.y
		_sitting.tick(delta)
	if _on and part != Part.ICE and foe.state == Fighter.Kind.FREE:
		foe.position = there
		foe.wish = Vector3.ZERO


# --- The ice

## From her hand to the boat, one piece after the other.
func _lay(delta: float) -> void:
	_coming -= delta
	if _ice.size() >= PIECES or _coming > 0.0:
		return
	_coming = 0.13
	var from: Vector2 = Fighter.flat(_shore) + Vector2(0, -0.3)
	var way: Vector2 = _center + Vector2(0, 1.2) - from
	var at: Vector2 = from + way * (_ice.size() + 0.5) / PIECES
	_ice.append((_game.scenery as Place).lay({"kind": "ice", "at": [at.x, at.y], "size": [WIDE, way.length() / PIECES + 0.1], "top": 0.24, "turn": rad_to_deg(way.angle_to(Vector2.UP))}))
	_game.impact.sound.play("contact_iron")


func _tremble() -> void:
	for one: Dictionary in _ice:
		(one["built"] as Node3D).position = Vector3(randf_range(-0.03, 0.03), randf_range(-0.04, 0.0), randf_range(-0.03, 0.03))


## Whoever is out there when it breaks, or steps beside it, climbs out at the landing.
func _keep_dry() -> void:
	if _game.hero.alive() and _over(_game.hero.position):
		_game.hero.safe_at(_landing)


func _over(at: Vector3) -> bool:
	return Fighter.flat(at).distance_to(_center) < _round


func _break() -> void:
	for one: Dictionary in _ice:
		Fighter.land.remove(one["solid"])
		_going.append({"built": one["built"], "for": 0.0})
	_ice.clear()
	_game.impact.sound.play("burst")
	_game.camera.kick(Vector3.DOWN, 0.7)
	for one: Fighter in _game.everyone:
		if one is Foe and not (one as Foe).about.get("leads", false) and _over(one.position):
			one.position = _landing
	var hero: Fighter = _game.hero
	if hero.alive() and _over(hero.position) and hero.leap == null:
		hero.safe_at(_landing)
		hero.go_back()
		if not struck:
			hero.health = maxf(hero.health - hero.most_health * 0.06, 1.0)
		_say("wet%d" % turn, "", "You swallowed a good part of what was left of the river.")


## He has fallen. The ice stays until everybody is off it.
func _melt(_delta: float) -> void:
	var hero: Fighter = _game.hero
	if hero.alive() and _over(hero.position):
		hero.safe_at(_landing)
	else:
		_break()


func _sink(delta: float) -> void:
	for one: Dictionary in _going.duplicate():
		one["for"] += delta
		var built: Node3D = one["built"]
		built.position.y = -0.5 * float(one["for"])
		if one["for"] > 0.9:
			built.queue_free()
			_going.erase(one)
