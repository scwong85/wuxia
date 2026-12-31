class_name ReedFire
extends SetPiece
## The dry reeds burn, and the wind carries the fire to a hut. It goes from stalk to stalk, so whoever cuts a gap across has stopped it.
## "field": half the width and depth of the reeds that can burn   "from": how far up the wind it begins   "house": how far down it stands
## "spares": effects and gear when the hut still stands

const STARTS: float = 15.0
const PASSES: float = 1.55  ## seconds until the next stalks catch
const BURNS: float = 2.6
const JUMPS: float = 1.95  ## metres; a gap wider than this stops it
const FLAMES: int = 70
const HURTS: float = 0.05  ## of all health, each second

var burning: Dictionary[int, float] = {}  ## which stalks -> for how long
var _all: PackedInt32Array = []
var _on: bool = false
var _passed: Dictionary[int, bool] = {}
var _flames: MultiMesh
var _node: MultiMeshInstance3D
var _lost: bool = false
var _owner: Person


func tick(delta: float) -> void:
	if _near(place([0, 0]), 30.0):
		if _owner == null:
			_owner = Person.new("Hero")
			_game.scenery.add_child(_owner)
			_owner.dress(Appearance.stranger(int(_about["look"])), {}, Color("#8d8a80"))
			_owner.position = place([3.6, float(_about["house"]) - 2.4])
			_owner.live("idle")
		_owner.rotation.y = atan2(_game.hero.position.x - _owner.position.x, _game.hero.position.z - _owner.position.z)
		_owner.tick(delta)
	if spent():
		return
	var things: Breakables = _game.things()
	if not _on:
		if not _near(place([0, 0]), STARTS):
			return
		_light(things)
	for i: int in burning.keys():
		burning[i] += delta
		if int(things._things[i]["left"]) <= 0:
			burning.erase(i)
		elif burning[i] > PASSES and not _passed.has(i):
			_passed[i] = true
			for j: int in _all:
				if not burning.has(j) and int(things._things[j]["left"]) > 0 and things.spot(j).distance_to(things.spot(i)) < JUMPS and things.spot(j).z > things.spot(i).z - 0.9:
					burning[j] = randf_range(-0.35, 0.0)
		elif burning[i] > BURNS:
			things.strike(i, _game.hero, Vector3.BACK, true)
			burning.erase(i)
			if things.spot(i).z > place([0, 0]).z + float(_about["field"][1]) - 1.6:
				_lost = true
	_draw(things)
	_scorch(things, delta)
	if _lost:
		_say("lost", _about["who"], "Well. It was a leaky old thing. I never liked the roof.")
		finish()
		_game.hero.show_art("quake", place([0, float(_about["house"])]), Vector3.BACK, 1.4)
		_out()
	elif burning.is_empty():
		_say("saved", _about["who"], "It stopped! Look at that. It just stopped, like a dog at a fence. Forty people walked by here today with shovels, and not one of them turned his head.")
		finish(_about["spares"])
		_out()


func _light(things: Breakables) -> void:
	_on = true
	var half: Vector2 = Terrain.pair(_about["field"])
	for i: int in things.near("Rushes", place([0, 0]), half.length() + 1.0):
		var off: Vector3 = things.spot(i) - place([0, 0])
		if absf(off.x) <= half.x and absf(off.z) <= half.y:
			_all.append(i)
			if off.z < -half.y + 1.6:
				burning[i] = randf_range(-0.4, 0.2)
	_flames = MultiMesh.new()
	_flames.transform_format = MultiMesh.TRANSFORM_3D
	_flames.mesh = _flame()
	_flames.instance_count = FLAMES
	_flames.visible_instance_count = 0
	_node = MultiMeshInstance3D.new()
	_node.multimesh = _flames
	_node.material_override = Ink.material("flame")
	_node.custom_aabb = AABB(place([0, 0]) - Vector3(30, 1, 30), Vector3(60, 9, 60))
	_game.scenery.add_child(_node)
	_game.impact.sound.play("burst", -3.0, 0.7)
	_say("calls", _about["who"], "Fire! It's coming down the wind! Cut it! Cut a gap across, it can't jump!")


func busy() -> bool:
	return _on and not spent()


func status() -> String:
	return Words.say("Cut a gap across the reeds before the fire gets to the hut") if busy() else ""


func trick() -> String:
	return "Strong blows in a row, straight across, between the fire and the hut."


func _draw(things: Breakables) -> void:
	var count: int = 0
	for i: int in burning:
		if count < FLAMES and burning[i] > 0.0:
			var tall: float = clampf(burning[i] / PASSES, 0.25, 1.0) * (0.85 + 0.3 * fmod(i * 0.37, 1.0))
			_flames.set_instance_transform(count, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(1, tall, 1)), things.spot(i)))
			count += 1
	_flames.visible_instance_count = count


func _scorch(things: Breakables, delta: float) -> void:
	var hero: Fighter = _game.hero
	if hero.alive() and hero.leap == null and burning.keys().any(func(i: int) -> bool: return burning[i] > 0.2 and things.spot(i).distance_to(hero.position) < 0.9):
		hero.health = maxf(hero.health - hero.most_health * HURTS * delta, 1.0)


func _out() -> void:
	if _node != null:
		_node.queue_free()
		_node = null
	burning.clear()


func signs() -> Array[Dictionary]:
	if not busy():
		return []
	return [{"at": place([0, float(_about["house"])]) + Vector3(0, 3.4, 0), "seal": "火", "ink": PaperTheme.SEAL, "text": "The hut", "always": true}]


static func _flame() -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 5:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 1.26) * 0.42
		var foot: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * 1.26) * 0.3
		var high: float = 1.9 + 0.35 * (i % 3)
		var last: Array = [foot - side * 0.7, foot + side * 0.7, 0.0]
		for part: Array in [[0.35, 1.0], [0.7, 0.62], [1.0, 0.06]]:
			var middle: Vector3 = foot * (1.0 - part[0] * 0.6) + Vector3(0, high * part[0], 0)
			var next: Array = [middle - side * part[1], middle + side * part[1], part[0]]
			for corner: Array in [[last[0], last[2]], [last[1], last[2]], [next[1], next[2]], [last[0], last[2]], [next[1], next[2]], [next[0], next[2]]]:
				tool.set_color(Color(corner[1], 0, 0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(corner[0])
			last = next
	return tool.commit()


func leave() -> void:
	_out()
