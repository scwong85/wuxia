class_name Acting
extends RefCounted
## What people do while they talk. Whoever speaks turns to the hero and moves a hand; a line of a scene may also have "acts":
##   {"who": a person who is here, or "me", "clip": a gesture, "to": [x, z] or "me", "face": [x, z], "me" or a person}
## Afterwards everybody goes back to what they were doing. It is only for the eye: nothing of the rules asks where they stand.

const ME: String = Story.ME
const GESTURES: PackedStringArray = ["tell", "point", "give", "wave", "nod", "bow"]
const FREE: PackedStringArray = ["idle", "talk", "hands_back", "hands_sleeves", "arms_folded", "hand_on_hip", "hold_low", "hold_tall"]  ## who stands like this may turn and move a hand
const WALK: float = 1.5  ## metres a second
const RUN: float = 4.2
const HURRY: float = 5.0  ## somebody who is so far away runs
const NEAR: float = 1.7  ## where somebody stops who comes to the hero
const COMES: float = 9.0  ## who is out of sight comes from so far away
const SIGHT: float = 14.0
const HEARS: float = 9.0  ## so near the hero has to be to be spoken to

var _game: Journey
var _parts: Dictionary[int, Dictionary] = {}  ## by the instance, because people are made anew when the story moves them


func _init(game: Journey) -> void:
	_game = game


## Somebody begins to speak, and everybody does what belongs to this line.
func line(who: String, acts: Array = []) -> void:
	for id: int in _parts:
		_parts[id]["gesture"] = ""
	var busy: Array = acts.map(func(one: Dictionary) -> String: return one["who"])
	if not busy.has(who):
		_speaks(who)
	for one: Dictionary in acts:
		_act(one)


func _speaks(who: String) -> void:
	var body: Person = _body(who)
	if body == null:
		return
	var part: Dictionary = _part(body)
	if who == ME:
		_gesture(body, part, "tell")
		return
	if not FREE.has(part["holds"]):
		return
	if Fighter.flat(body.position).distance_to(Fighter.flat(_game.hero.position)) < HEARS:
		part["turn"] = _way(body, _game.hero.position)
		_part(_game.hero)["turn"] = _way(_game.hero, body.position)
	_gesture(body, part, "tell")


func _act(one: Dictionary) -> void:
	var body: Person = _body(one["who"])
	if body == null:
		return
	var part: Dictionary = _part(body)
	if one.has("to") and one["who"] != ME:
		var here: Vector2 = Fighter.flat(_game.hero.position)
		if str(one["to"]) == ME:
			var off: Vector2 = Fighter.flat(body.position) - here
			if off.length() > SIGHT:
				_put(body, here + off.normalized() * COMES)
			part["to"] = here + off.normalized() * NEAR
		else:
			part["to"] = Terrain.pair(one["to"])
	if one.has("face"):
		var at: Vector3 = Vector3.INF
		if one["face"] is Array:
			at = Vector3(one["face"][0], 0, one["face"][1])
		elif _body(one["face"]) != null:
			at = _body(one["face"]).position
		if at != Vector3.INF:
			part["turn"] = _way(body, at)
	if one.has("clip"):
		if GESTURES.has(one["clip"]):
			_gesture(body, part, one["clip"])
		else:
			part["holds"] = one["clip"]
			_show(body, part, one["clip"])


## The scene is over.
func end() -> void:
	_parts.erase(_game.hero.get_instance_id() if _game.hero != null else 0)
	for id: int in _parts:
		var part: Dictionary = _parts[id]
		part["gesture"] = ""
		part["holds"] = part["clip"]
		part["to"] = part["home"]
		part["turn"] = part["way"]
		part["over"] = true


func tick(delta: float) -> void:
	for id: int in _parts.keys():
		var body: Person = instance_from_id(id) as Person if is_instance_id_valid(id) else null
		if body == null or body.is_queued_for_deletion():
			_parts.erase(id)
		else:
			_go_on(body, _parts[id], delta)


func _go_on(body: Person, part: Dictionary, delta: float) -> void:
	if body == _game.hero and not _game.rests():
		_parts.erase(body.get_instance_id())
		return
	var here: Vector2 = Fighter.flat(body.position)
	if part["to"] != Vector2.INF:
		var way: Vector2 = part["to"] - here
		if part.has("over") and way.length() > SIGHT and here.distance_to(Fighter.flat(_game.hero.position)) > COMES:
			_put(body, part["to"])
			way = Vector2.ZERO
		if way.length() > 0.06:
			part["runs"] = way.length() > HURRY or part.get("runs", false) and way.length() > 1.5
			_put(body, here.move_toward(part["to"], delta * (RUN if part["runs"] else WALK)))
			body.rotation.y = lerp_angle(body.rotation.y, atan2(way.x, way.y), 1.0 - exp(-delta * 10.0))
			_show(body, part, "run" if part["runs"] else "walk")
			return
		part["to"] = Vector2.INF
		if not part.has("over"):
			part["turn"] = _way(body, _game.hero.position)
	if part["turn"] != INF:
		body.rotation.y = lerp_angle(body.rotation.y, part["turn"], 1.0 - exp(-delta * 7.0))
	if part["gesture"] != "":
		part["left"] -= delta
		if part["left"] <= 0.0:
			part["gesture"] = ""
	_show(body, part, part["gesture"] if part["gesture"] != "" else part["holds"])
	if part.has("over") and absf(angle_difference(body.rotation.y, part["turn"])) < 0.02:
		_parts.erase(body.get_instance_id())


func _put(body: Person, at: Vector2) -> void:
	body.position = Vector3(at.x, maxf(Fighter.land.surface(at, body.position.y + 0.6), 0.0), at.y)


func _show(body: Person, part: Dictionary, clip: String) -> void:
	if part["shown"] == clip:
		return
	part["shown"] = clip
	if clip == part["clip"] or GESTURES.has(clip.trim_suffix("_tall")) or clip in ["walk", "run"] or body == _game.hero:
		body.play(clip, 0.25)
	else:
		body.live(clip, 0.25)


func _gesture(body: Person, part: Dictionary, what: String) -> void:
	if not FREE.has(part["holds"]) or body._carried != null and what != "bow" and what != "nod" or body.beast:
		return
	var clip: String = what + ("_tall" if part["holds"] == "hold_tall" else "")
	part["gesture"] = clip
	part["left"] = body.player.get_animation(clip).length - 0.1
	part["shown"] = ""


func _part(body: Person) -> Dictionary:
	var id: int = body.get_instance_id()
	if not _parts.has(id):
		var clip: String = (body as Fighter).easy() if body == _game.hero else str(body.player.assigned_animation)
		_parts[id] = {"home": Fighter.flat(body.position), "way": body.rotation.y, "clip": clip, "holds": clip, "shown": clip, "to": Vector2.INF, "turn": INF, "gesture": "", "left": 0.0}
	_parts[id].erase("over")
	return _parts[id]


func _body(who: String) -> Person:
	if who == ME:
		return _game.hero if _game.rests() and _game.hero.alive() and _game.hero.state == FightState.Kind.FREE and _game.hero.leap == null else null
	return _game.person_here(who)


static func _way(body: Person, to: Vector3) -> float:
	return atan2(to.x - body.position.x, to.z - body.position.z)
