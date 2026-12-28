class_name Planted
extends Node3D
## What a style leaves standing on the ground for a while: a thrown sword, a spear for a gate, a banner, stones.

const MOST: int = 36
const POSE: Dictionary[String, Dictionary] = {  ## how high the grip is, how it is turned, how large it is
	"Sword": {"up": 1.2, "turn": Vector3(168, 0, 6), "size": 1.35}, "Spear": {"up": 0.62, "turn": Vector3(0, 0, 4), "size": 1.0},
	"Banner": {"up": 1.0, "turn": Vector3(0, 0, 0), "size": 1.7}, "Arrow": {"up": 0.42, "turn": Vector3(205, 0, 8), "size": 1.5}, "Stone": {"up": 0.06, "turn": Vector3(90, 0, 0), "size": 1.5}}

var _standing: Array[Dictionary] = []  ## {node, what, until}
var _free: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in MOST:
		var one: MeshInstance3D = MeshInstance3D.new()
		one.material_override = Ink.material("ink")
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visible = false
		add_child(one)
		_free.append(one)


func plant(what: String, at: Vector3, way: Vector3, until: float) -> void:
	if not POSE.has(what):
		return
	if _free.is_empty():
		_take(0)
	var pose: Dictionary = POSE[what]
	var one: MeshInstance3D = _free.pop_back()
	one.mesh = Person.weapon_mesh(what)
	one.position = at + Vector3(0, pose["up"], 0)
	one.rotation_degrees = pose["turn"]
	one.rotation.y = atan2(way.x, way.z)
	one.scale = Vector3.ONE * float(pose["size"])
	one.visible = true
	_standing.append({"node": one, "what": what, "until": until})


func lift(what: String, at: Vector3) -> void:
	for i: int in _standing.size():
		if _standing[i]["what"] == what and (_standing[i]["node"] as Node3D).position.distance_to(at) < 1.9:
			_take(i)
			return


func tick(now: float) -> void:
	for i: int in range(_standing.size() - 1, -1, -1):
		if now >= _standing[i]["until"]:
			_take(i)


func clear() -> void:
	while not _standing.is_empty():
		_take(0)


func _take(i: int) -> void:
	var one: MeshInstance3D = _standing[i]["node"]
	one.visible = false
	_free.append(one)
	_standing.remove_at(i)
