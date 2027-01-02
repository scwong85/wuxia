class_name RedSedan
extends SetPiece
## A bridal chair in the middle of the bamboo, with four men under it and no way on. Whoever cuts a road for it has to mind where the stalks fall.
## At the road one can ask the bride whether she wants to go at all.
##   "path": [[x, z], ...] as far as the road, "goes": [[x, z], ...] from there on   "hit": the line for a stalk on the roof
##   "scene"   "asked": the flag for having asked   "gives"   "pays": silver   "less": for each stalk on the roof

const WIDE: float = 1.3
const AHEAD: float = 2.7
const PACE: float = 1.5
const LONG: float = 1.9  ## from the middle to the men
const ROOF: float = 1.2

enum Part { STUCK, THERE, GOES }

var part: Part = Part.STUCK
var hits: int = 0
var _at: float = 0.0
var _path: PackedVector3Array = []
var _chair: Node3D = null
var _men: Array[Person] = []
var _bride: Person = null
var _walks: bool = false
var _quiet: float = 0.0


func tick(delta: float) -> void:
	if _chair == null:
		if not spent() and _near(place([0, 0]), 42.0):
			_build()
		return
	_quiet = maxf(_quiet - delta, 0.0)
	var goes_on: bool = false
	match part:
		Part.STUCK:
			goes_on = not _blocked() and _near(_chair.position, 16.0) and not _game.in_fight()
			if goes_on and _at >= _long(_path) - 0.05:
				part = Part.THERE
				_game._after_talk(_game.record.story.act(["scene:" + str(_about["scene"])], _game.record))
				goes_on = false
		Part.THERE:
			if not _game.talk.open() and not _game.record.story.ahead.has("scene:" + str(_about["scene"])):
				_go_away()
		Part.GOES:
			goes_on = true
			if _at >= _long(_path) - 0.1 or not _near(_chair.position, 40.0):
				_clear()
				return
			if _bride != null:
				var ahead: float = minf(_at + 4.5, _long(_path))
				var before: Vector3 = _bride.position
				_bride.position = _bride.position.move_toward(_on(_path, ahead), delta * PACE * 1.9)
				if before.distance_to(_bride.position) > 0.001:
					_bride.face((_bride.position - before).normalized())
				_bride.tick(delta)
	if goes_on:
		_at = minf(_at + PACE * delta, _long(_path))
	if goes_on != _walks:
		_walks = goes_on
		for man: Person in _men:
			man.play("walk" if _walks else "idle", 0.15)
	_stand()
	for man: Person in _men:
		man.tick(delta)


static func _long(path: PackedVector3Array) -> float:
	var long: float = 0.0
	for i: int in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	return long


static func _on(path: PackedVector3Array, gone: float) -> Vector3:
	for i: int in path.size() - 1:
		var leg: float = path[i].distance_to(path[i + 1])
		if gone <= leg or i == path.size() - 2:
			return path[i].lerp(path[i + 1], clampf(gone / leg, 0.0, 1.0))
		gone -= leg
	return path[-1]


func heading() -> Vector3:
	return (_on(_path, minf(_at + 0.6, _long(_path))) - _on(_path, maxf(_at - 0.6, 0.0))).normalized()


## Whether stalks stand where it has to go next.
func _blocked() -> bool:
	return stalks_ahead() > 0


func stalks_ahead() -> int:
	var found: int = 0
	var seen: Dictionary[Vector2i, bool] = {}
	for step: int in 5:
		var gone: float = _at + LONG + AHEAD * step / 4.0
		var here: Vector3 = _on(_path, minf(gone, _long(_path)))
		var side: Vector3 = heading().cross(Vector3.UP)
		for k: int in 3:
			var cell: Vector2i = Terrain.cane_cell(Fighter.flat(here + side * (k - 1) * (WIDE - 0.3)))
			if not seen.has(cell) and Fighter.land.canes.has(cell):
				found += 1
			seen[cell] = true
	return found


func _stand() -> void:
	var here: Vector3 = _on(_path, _at)
	var way: Vector3 = heading()
	if way.length() < 0.1:
		way = Vector3.LEFT
	var side: Vector3 = way.cross(Vector3.UP)
	_chair.position = here + Vector3(0, 0.34 + (absf(sin(_game.now * 0.006)) * 0.05 if _walks else 0.0), 0)
	_chair.rotation.y = atan2(way.x, way.z)
	for i: int in _men.size():
		_men[i].position = here + way * LONG * (1.0 if i < 2 else -1.0) + side * (0.42 if i % 2 == 0 else -0.42)
		_men[i].face(way)


func stalk_fell(at: Vector3, way: Vector3, long: float) -> void:
	if _chair == null or part != Part.STUCK or _quiet > 0.0:
		return
	var here: Vector2 = Fighter.flat(_chair.position)
	if Geometry2D.get_closest_point_to_segment(here, Fighter.flat(at), Fighter.flat(at + way * long)).distance_to(here) > ROOF:
		return
	hits += 1
	_quiet = 1.2
	_game.impact.sound.play("break", 0.0, 1.2)
	_game.camera.kick(Vector3.DOWN, 0.4)
	if hits == 1:
		_game.hud.caption("", _about["hit"], true)
	else:
		_game.hud.toast("Another piece of the roof", PaperTheme.SEAL, 3.0)


func busy() -> bool:
	return _chair != null and part == Part.STUCK and _near(_chair.position, 15.0)


func back() -> float:
	return 2.0


func status() -> String:
	return Words.say("Cut a road for the chair: %d steps to go") % ceili(_long(_path) - _at) if busy() else ""


func signs() -> Array[Dictionary]:
	if not busy():
		return []
	var ahead: Vector3 = _on(_path, minf(_at + LONG + 1.6, _long(_path)))
	return [{"at": ahead + Vector3(0, 2.2, 0), "seal": "路", "ink": PaperTheme.SEAL, "text": "This way"}]


func _go_away() -> void:
	part = Part.GOES
	var asked: bool = _game.record.story.flags.has(_about["asked"])
	if asked:
		_bride = Person.new("Hero")
		_game.scenery.add_child(_bride)
		_bride.dress({"gender": 1, "face": 1, "eyes": 2, "eye_colour": 1, "skin": 1, "hair": 2, "hair_colour": 0, "beard": 0, "outfit": 1, "dye": 3}, {}, Color("#c8321f"))
		_bride.position = _chair.position * Vector3(1, 0, 1) + heading().cross(Vector3.UP) * 1.4
		_bride.play("walk", 0.0, 1.2)
	var goes: PackedVector3Array = [_path[-1]]
	for one: Array in _about["goes"]:
		goes.append(place(one))
	_path = goes
	_at = 0.0
	var pays: int = maxi(int(_about["pays"]) - hits * int(_about["less"]), 0)
	finish({"gives": _about["gives"] + (["silver:%d" % pays] if pays > 0 else []), "gear": 1 if asked else 0})


func looks_at(scene: String) -> Vector3:
	return _chair.position if _chair != null and scene == _about["scene"] else Vector3.INF


func _build() -> void:
	part = Part.STUCK
	_at = 0.0
	_path.clear()
	for one: Array in _about["path"]:
		_path.append(place(one))
	var paint: Brushwork = Brushwork.new()
	var red: Color = Color("c23a26")
	var gold: Color = Color("d9ae4a")
	paint.box(Vector3(-0.55, 0, -0.62), Vector3(0.55, 0.12, 0.62), red.darkened(0.3), 0.8)
	paint.box(Vector3(-0.5, 0.12, -0.56), Vector3(0.5, 1.45, 0.56), red, 0.9)
	paint.box(Vector3(-0.36, 0.25, 0.56), Vector3(0.36, 1.35, 0.585), red.lightened(0.14), 0.5)  # the curtain
	for side: float in [-1.0, 1.0]:
		paint.box(Vector3(side * 0.53 - 0.03, 0.62, -0.3), Vector3(side * 0.53 + 0.03, 1.15, 0.3), gold, 0.4)
		paint._cone(Vector3(side * 0.42, 0.52, -2.3), 0.045, Vector3(side * 0.42, 0.52, 2.3), 0.045, Brushwork.WOOD, 6)
		for end: float in [-1.0, 1.0]:
			paint.box(Vector3(side * 0.5 - 0.05, 0.12, end * 0.56 - 0.05), Vector3(side * 0.5 + 0.05, 1.5, end * 0.56 + 0.05), red.darkened(0.25), 0.4)
			paint._cone(Vector3(side * 0.66, 1.42, end * 0.72), 0.05, Vector3(side * 0.66, 1.15, end * 0.72), 0.02, gold, 6)  # tassels
	paint.box(Vector3(-0.7, 1.45, -0.76), Vector3(0.7, 1.55, 0.76), gold, 0.7)
	for i: int in 4:  # a small tent of a roof, and a knob on top
		var half: float = [0.68, 0.5, 0.32, 0.14][i]
		paint.box(Vector3(-half, 1.55 + 0.11 * i, -half * 1.08), Vector3(half, 1.66 + 0.11 * i, half * 1.08), red.darkened(0.06 * (i % 2)), 0.5)
	paint._cone(Vector3(0, 1.98, 0), 0.1, Vector3(0, 2.18, 0), 0.03, gold, 8)
	_chair = CellarRoom.made_of(paint)
	_game.scenery.add_child(_chair)
	for i: int in 4:
		var man: Person = Person.new("Hero")
		_game.scenery.add_child(man)
		man.dress(Appearance.stranger([12, 29, 46, 58][i]), {}, Color("#a8473a"))
		man.play("idle", 0.0)
		_men.append(man)
	_walks = false
	_stand()


func _clear() -> void:
	if _chair != null:
		_chair.queue_free()
		_chair = null
	for man: Person in _men:
		man.queue_free()
	_men.clear()
	if _bride != null:
		_bride.queue_free()
		_bride = null


func leave() -> void:
	_clear()
