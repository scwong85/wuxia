class_name Crowd
extends Node3D
## The people of a house who only go about their day: they copy, drill, sweep and carry. Nobody speaks to them and nothing hits them.
## They come from "crowd" of an area in data/world.json. Each entry is one person, or a block of them:
##   "at": [x, z], "turn": degrees, "clip", "look": a number, see Appearance.stranger(), "weapon", "carries", "dye": the robe of their sect
##   "block": [across, deep, metres, metres]   "drill": [[clip, seconds], ...] in step with each other   "walk": [[x, z], ...] there and back
##   "body": one of people.glb instead of a look   "high": on top of what stands there   "if": conditions, see Story
## Only those near the hero exist, and never more than MOST.

const NEAR: float = 25.0
const FAR: float = 30.0
const MOST: int = 18
const PACE: float = 1.25  ## metres a second
const LOOKS: int = 9  ## so many different faces, because each is a mesh of its own

var _ones: Array[Dictionary] = []
var _time: float = 0.0
var _look_in: float = 0.0
var _ask_in: float = 0.0
var _record: HeroRecord  ## the story goes on while they are here, and some come or go with it


func _init(entries: Array, record: HeroRecord) -> void:
	_record = record
	for i: int in entries.size():
		var one: Dictionary = entries[i]
		var block: Array = one.get("block", [1, 1, 0, 0])
		for x: int in int(block[0]):
			for z: int in int(block[1]):
				var off: Vector2 = Vector2((x - (int(block[0]) - 1) * 0.5) * float(block[2]), (z - (int(block[1]) - 1) * 0.5) * float(block[3]))
				_ones.append({"about": one, "at": Terrain.pair(one["at"]) + off.rotated(-deg_to_rad(float(one.get("turn", 0.0)))), "look": int(one.get("look", i * 5)) + x + z * int(block[0]), "body": null, "on": Story.all_hold(one.get("if", []), record), "way": 0, "late": 0.04 * (x + z)})


func count() -> int:
	return _ones.filter(func(one: Dictionary) -> bool: return one["on"]).size()


func here() -> int:
	return _ones.filter(func(one: Dictionary) -> bool: return one["body"] != null).size()


func tick(delta: float, hero: Vector3) -> void:
	_time += delta
	_look_in -= delta
	_ask_in -= delta
	if _ask_in <= 0.0:
		_ask_in = 0.5
		for one: Dictionary in _ones:
			one["on"] = Story.all_hold(one["about"].get("if", []), _record)
	if _look_in <= 0.0:
		_look_in = 0.05
		_come_and_go(Fighter.flat(hero))
	for one: Dictionary in _ones:
		if one["body"] != null:
			_live(one, delta, hero)


## One at a time, so that nobody notices.
func _come_and_go(hero: Vector2) -> void:
	var next: Dictionary = {}
	var least: float = NEAR
	var there: int = 0
	for one: Dictionary in _ones:
		var far: float = hero.distance_to(one["at"]) if one["on"] else INF
		if one["body"] != null:
			there += 1
			if far > FAR:
				(one["body"] as Person).queue_free()
				one["body"] = null
				there -= 1
		elif far < least:
			least = far
			next = one
	if there < MOST and not next.is_empty():
		next["body"] = _make(next)


func _make(one: Dictionary) -> Person:
	var about: Dictionary = one["about"]
	var body: Person = Person.new(about.get("body", "Hero"), about.get("weapon", ""))
	add_child(body)
	if not about.has("body"):
		var look: Dictionary = Appearance.stranger(int(one["look"]) % LOOKS + int(about.get("folk", 0)))
		if about.has("dye"):
			look["outfit"] = 0
			look["dye"] = int(about["dye"])
		body.dress(look, {}, Color(str(about.get("sash", "#8d8a80"))))
	body.scale = Vector3.ONE * float(about.get("size", 0.94 + 0.02 * (int(one["look"]) % 5)))
	body.position = Person.place_for(about.get("clip", "idle"), one["at"], about.get("high", false))
	body.rotation.y = deg_to_rad(float(about.get("turn", 0.0)))
	if about.has("carries"):
		body.carry(about["carries"])
	if about.has("walk"):
		body.play("run", 0.0, 0.45)
	elif not about.has("drill"):
		body.live(about.get("clip", "idle"), 0.0, 0.92 + 0.03 * (int(one["look"]) % 6))
		body.player.advance(float(int(one["look"]) * 7 % 10) * 0.31)  # nobody lifts the bowl together
	one["now"] = -1
	return body


func _live(one: Dictionary, delta: float, hero: Vector3) -> void:
	var body: Person = one["body"]
	var about: Dictionary = one["about"]
	body.step = 1.0 / 60.0 if body.position.distance_to(hero) < 13.0 else 1.0 / 20.0
	if about.has("drill"):
		_drill(one, about["drill"], body)
	if about.has("walk"):
		_walk(one, about["walk"], body, delta, hero)
	body.tick(delta)


func _drill(one: Dictionary, moves: Array, body: Person) -> void:
	var round_of: float = 0.0
	for move: Array in moves:
		round_of += float(move[1])
	var now: float = fposmod(_time - float(one["late"]), round_of)
	for i: int in moves.size():
		now -= float(moves[i][1])
		if now < 0.0:
			if one["now"] != i:
				one["now"] = i
				body.play(moves[i][0], 0.18, 0.85)
			return


func _walk(one: Dictionary, way: Array, body: Person, delta: float, hero: Vector3) -> void:
	var goal: Vector2 = Terrain.pair(way[one["way"]])
	var at: Vector2 = one["at"]
	if at.distance_to(goal) < 0.3:
		one["way"] = (int(one["way"]) + 1) % way.size()
		return
	if Fighter.flat(hero).distance_to(at) < 1.2:  # they let the hero pass
		if body.player.assigned_animation != "idle":
			body.play("idle")
		return
	if body.player.assigned_animation != "run":
		body.play("run", 0.2, 0.45)
	at = at.move_toward(goal, PACE * delta)
	one["at"] = at
	body.position = Vector3(at.x, lerpf(body.position.y, Fighter.land.surface(at), minf(delta * 10.0, 1.0)), at.y)
	body.rotation.y = lerp_angle(body.rotation.y, atan2(goal.x - at.x, goal.y - at.y), minf(delta * 6.0, 1.0))
