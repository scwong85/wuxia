class_name BambooRaft
extends SetPiece
## A bundle of bamboo in a channel. When the water runs, it goes down with whoever stands on it: past raiders with hooks, who reach for one end
## of it, and under beams that sweep the whole of it. It lands at an island in the pond, which nothing else gets to.
##   "channel": its name   "path": [[x, z], ...]   "dangers": [[metres from the start, "hook" or "beam"], ...]   "back": [x, z] where it lands afterwards

const PACE: float = 7.5
const SIZE: Vector2 = Vector2(6.4, 3.4)
const TOP: float = 0.42
const WARNS: float = 1.15
const HURTS: float = 0.07
const REACH: float = 4.2
const KNOCKS: Color = Color("6f5b3d")

enum Part { WAITS, GOES, THERE, RETURNS }

var part: Part = Part.WAITS
var struck: int = 0
var _gone: float = 0.0
var _raft: MeshInstance3D = null
var _solid: Dictionary = {}
var _path: PackedVector2Array = []
var _long: float = 0.0
var _hit: Dictionary[int, bool] = {}
var _danger: Danger
var _men: Array[Node3D] = []
var _rides: bool = false


func tick(delta: float) -> void:
	if _raft == null:
		if _near(place(_about["path"][0]), 50.0) or _near(place(_about["path"][-1]), 50.0):
			_build()
		return
	var on_it: bool = _stands_on_it()
	match part:
		Part.WAITS:
			if on_it and _flows():
				part = Part.GOES
				_gone = 0.0
				_hit.clear()
				struck = 0
				_rides = true
				_game.impact.sound.play("splash", 0.0, 0.7)
				_say("go", "", _about["say"])
		Part.GOES:
			_gone = minf(_gone + PACE * delta, _long)
			_move(_at(_gone))
			_threaten(delta)
			if _gone >= _long:
				part = Part.THERE
				_danger.show_all([] as Array[Dictionary])
				_game.impact.sound.play("land")
				if struck == 0 and on_it:
					_say("clean", "", "Nobody had touched you. You stood there for a second and waited for somebody to clap.")
			elif not on_it and _gone > 4.0 and not _game.hero.leap != null:
				_rides = false
		Part.THERE:
			if not on_it and not _near(place(_about["path"][-1]), 30.0):
				_go_home()
		Part.RETURNS:
			var to: Vector2 = Fighter.flat(place(_about["back"]))
			var now: Vector2 = _solid["at"]
			_move(now.move_toward(to, PACE * 0.6 * delta))
			if now.distance_to(to) < 0.2 and not on_it:
				_go_home()


func _flows() -> bool:
	return _game.zone.sluices != null and _game.zone.sluices.flows(_about["channel"])


func _stands_on_it() -> bool:
	return _game.hero.alive() and _game.hero.leap == null and absf(_game.hero.position.y - TOP) < 0.3 and Terrain.covers(_solid, Fighter.flat(_game.hero.position), 0.1)


func _go_home() -> void:
	part = Part.WAITS
	_gone = 0.0
	_move(_at(0.0))


func _at(gone: float) -> Vector2:
	var left: float = gone
	for i: int in _path.size() - 1:
		var leg: float = _path[i].distance_to(_path[i + 1])
		if left <= leg or i == _path.size() - 2:
			return _path[i].lerp(_path[i + 1], clampf(left / leg, 0.0, 1.0))
		left -= leg
	return _path[-1]


## Whoever stands on it goes along.
func _move(to: Vector2) -> void:
	var before: Vector2 = _solid["at"]
	var off: Vector2 = to - before
	for who: Fighter in _game.everyone:
		if not who is Ally and who.leap == null and absf(who.position.y - TOP) < 0.3 and Terrain.covers(_solid, Fighter.flat(who.position), 0.15):
			who.position += Vector3(off.x, 0, off.y)
	_solid["at"] = to
	if off.length() > 0.001 and off.length() < 2.0:
		_solid["turn"] = lerp_angle(_solid["turn"], -off.angle(), 0.08)
	_raft.position = Vector3(to.x, sin(_game.now * 0.004) * 0.05, to.y)
	_raft.rotation.y = _solid["turn"]


func _threaten(_delta: float) -> void:
	var shown: Array[Dictionary] = []
	var way: Vector3 = Vector3(cos(_solid["turn"]), 0, -sin(_solid["turn"]))
	var middle_of_it: Vector3 = Vector3(_raft.position.x, TOP, _raft.position.z)
	for i: int in _about["dangers"].size():
		var at: float = _about["dangers"][i][0]
		var time: float = (at - _gone) / PACE
		if _hit.has(i) or time > WARNS:
			continue
		var beam: bool = _about["dangers"][i][1] == "beam"
		var end: float = 1.0 if i % 2 == 0 else -1.0
		var places: Array = [-2.0, 0.0, 2.0] if beam else [end * 1.9]
		for x: float in places:
			shown.append({"at": middle_of_it + way * x, "wide": 1.75 if not beam else 1.5, "share": clampf(1.0 - time / WARNS, 0.0, 1.0)})
		if time <= 0.0:
			_hit[i] = true
			_game.impact.sound.play("swing_pole_heavy", 0.0, 0.8 if beam else 1.1)
			for x: float in places:
				if Fighter.flat(_game.hero.position - middle_of_it - way * x).length() < (1.75 if not beam else 1.5) and _stands_on_it():
					var health: float = _game.hero.health
					strike_hero(way * (1.0 if x <= 0.0 else -1.0) * 0.1, HURTS)
					struck += int(_game.hero.health < health)
					break
	_danger.show_all(shown)


func busy() -> bool:
	return part == Part.GOES and _rides


func status() -> String:
	return Words.say("Mind the hooks. Dash under the beams")


func back() -> float:
	return 4.0


func at_hand() -> Dictionary:
	if part == Part.THERE and _stands_on_it():
		return {"text": Words.say("Push off"), "call": func() -> void: part = Part.RETURNS}
	return {}


func signs() -> Array[Dictionary]:
	if _raft == null or part != Part.WAITS or _raft.position.distance_to(_game.hero.position) > 18.0:
		return []
	return [{"at": _raft.position + Vector3(0, 1.9, 0), "seal": "筏", "ink": PaperTheme.INK, "text": "Get on" if _flows() else "It needs water"}]


func _build() -> void:
	for one: Array in _about["path"]:
		_path.append(Fighter.flat(place(one)))
	for i: int in _path.size() - 1:
		_long += _path[i].distance_to(_path[i + 1])
	var paint: Brushwork = Brushwork.new()
	for i: int in 8:
		var z: float = (i - 3.5) * SIZE.y / 8.0
		paint._cone(Vector3(-SIZE.x * 0.5 + 0.2 * (i % 2), 0.2, z), 0.21, Vector3(SIZE.x * 0.5 - 0.25 * (i % 3), 0.2, z), 0.19, Color("9fae6a"), 7)
	for x: float in [-2.1, 0.0, 2.1]:
		paint.box(Vector3(x - 0.1, 0.34, -SIZE.y * 0.5), Vector3(x + 0.1, 0.45, SIZE.y * 0.5), Brushwork.PLANK)
	_raft = CellarRoom.made_of(paint)
	_game.scenery.add_child(_raft)
	_solid = Fighter.land.add({"kind": "boat", "at": [_path[0].x, _path[0].y], "size": [SIZE.x, SIZE.y], "top": TOP, "turn": rad_to_deg(-(_path[1] - _path[0]).angle())})
	var whole: Rect2 = Rect2(_path[0], Vector2.ZERO)
	for p: Vector2 in _path:
		whole = whole.expand(p)
	_solid["within"] = whole.expand(Fighter.flat(place(_about["back"]))).grow(6.0)
	Fighter.land.sort_again()
	_move(_path[0])
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in _about["dangers"].size():
		_men.append(_make_danger(i))


## A beam on two posts across the channel, or a man on the bank with a boathook.
func _make_danger(i: int) -> Node3D:
	var gone: float = _about["dangers"][i][0]
	var at: Vector2 = _at(gone)
	var way: Vector2 = (_at(gone + 0.5) - _at(gone - 0.5)).normalized()
	var node: Node3D
	if _about["dangers"][i][1] == "beam":
		var paint: Brushwork = Brushwork.new()
		for side: float in [-1.0, 1.0]:
			paint.box(Vector3(-0.15, 0, side * 6.3 - 0.15), Vector3(0.15, 2.0, side * 6.3 + 0.15), Brushwork.WOOD)
		paint._cone(Vector3(0, 1.75, -6.6), 0.2, Vector3(0, 1.75, 6.6), 0.18, KNOCKS, 7)
		node = CellarRoom.made_of(paint)
		node.position = Vector3(at.x, 0, at.y)
		node.rotation.y = -way.angle()
	else:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var off: Vector2 = way.orthogonal() * side * 6.8
		var who: Person = Person.new("Hero", "Staff")
		who.dress(Appearance.stranger(40 + i), {}, Color("#6f7a78"))
		node = who
		node.position = Fighter.land.footing(at + off, 0.6)
		node.rotation.y = atan2(-off.x, -off.y)
		who.play("staff_idle", 0.0)
	_game.scenery.add_child(node)
	return node


func leave() -> void:
	for one: Node3D in _men + [_raft, _danger]:
		if is_instance_valid(one):
			one.queue_free()
	if not _solid.is_empty():
		Fighter.land.remove(_solid)
	_men.clear()
	_raft = null
	_solid = {}
	_path.clear()
	_long = 0.0
	part = Part.WAITS
