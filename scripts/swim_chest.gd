class_name SwimChest
extends SetPiece
## A chest comes down the river when it is in, past piers and boats. Whoever keeps up with it over the planks gets it open. At the end of its
## way it is stuck out of reach, until the river brings it again.
##   "path": [[x, z], ...]   "gives", "gear"

const PACE: float = 2.5
const REACH: float = 3.4

var gone: float = 0.0  ## metres that it has come
var _path: PackedVector2Array = []
var _long: float = 0.0
var _chest: MeshInstance3D


func tick(delta: float) -> void:
	if _path.is_empty():
		for one: Array in _about["path"]:
			_path.append(middle() + Terrain.pair(one))
			if _path.size() > 1:
				_long += _path[-1].distance_to(_path[-2])
	if spent():
		return
	var tides: Tides = _game.zone.tides
	if tides.share() < 0.9:
		gone = 0.0
		if _chest != null:
			_chest.visible = false
		return
	if _chest == null:
		_chest = Place.single("Chest")
		_game.scenery.add_child(_chest)
	gone = minf(gone + PACE * delta, _long)
	var at: Vector2 = spot()
	_chest.visible = true
	_chest.position = Vector3(at.x, -0.28 + sin(_game.now * 0.002) * 0.07, at.y)
	_chest.rotation = Vector3(0.08, gone * 0.14, 0.06 * sin(_game.now * 0.0015))
	if _chest.position.distance_to(_game.hero.position) < 22.0:
		_say("near", "", "A chest was coming down the river. It was riding low, and turning around and around, like something that's looking for its address.")


func spot() -> Vector2:
	var left: float = gone
	for i: int in range(1, _path.size()):
		var part: float = _path[i].distance_to(_path[i - 1])
		if left <= part:
			return _path[i - 1].lerp(_path[i], left / part)
		left -= part
	return _path[-1]


func is_near() -> bool:
	return not spent() and _chest != null and _chest.visible and gone < _long and _chest.position.distance_to(_game.hero.position) < 24.0


func at_hand() -> Dictionary:
	if not is_near() or Fighter.flat(_chest.position).distance_to(Fighter.flat(_game.hero.position)) > REACH:
		return {}
	return {"text": Words.say("Fish out the chest"), "call": func() -> void:
		_game.impact.sound.play("splash", 0.0, 1.0)
		_chest.visible = false
		_say("got", "", "You got it by one ring and hung on. Somebody had tied it shut with four different kinds of knots, and then the river had soaked all of them loose.")
		finish(_about)}


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if is_near():
		made.append(LeadMark.sign_over(_chest.position + Vector3(0, 1.6, 0), "箱", "A chest that swims. Keep up with it"))
	return made


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if is_near():
		made.append({"at": _chest.position, "kind": "news"})
	return made


func leave() -> void:
	if _chest != null:
		_chest.queue_free()
		_chest = null
