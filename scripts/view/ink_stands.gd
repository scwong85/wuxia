class_name InkStands
extends InkPool
## Upright pictures of ink: a peak that breaks out of the ground, a gate that shuts, a flag, a wave. All in one draw call.
## They are in assets/textures/stands.png, painted by art/make_marks.py in the order of PICTURES.

const MOST: int = 56
const PICTURES: PackedStringArray = ["column", "peak", "ice", "moon", "pine", "gate", "flag", "boulder", "flower", "wave", "star", "cloud", "cup", "goose",
	"swallow", "drum", "cross", "flame", "sword", "arrow", "double", "fan", "slit", "hook", "butterfly", "whirl", "knife", "knot"]
const WAYS: PackedStringArray = ["rise", "drop", "shut", "open", "drift"]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _moving: Array[Dictionary] = []


func _init() -> void:
	super(QuadMesh.new(), MOST, "stand")
	Ink.material("stand").set_shader_parameter("sheet", preload("res://assets/textures/stands.png"))
	sorting_offset = 2.0


## `at` is a place, or somebody it goes along with. `high` is how far its lower edge is above the ground.
func stand(what: String, how: String, at: Variant, size: float, time: float, life: float, tint: Color, strength: float, high: float = 0.0, late: float = 0.0) -> int:
	var i: int = put(Transform3D(Basis.IDENTITY, _spot(at) + Vector3(0, high, 0)), Color(time + late, life, size * (1.0 if _rng.randf() < 0.5 or what in ["flag", "goose"] else -1.0),
			PICTURES.find(what) + 32 * WAYS.find(how)), Color(tint, strength))
	_moving = _moving.filter(func(one: Dictionary) -> bool: return one["i"] != i)
	if at is Node3D:
		_moving.append({"i": i, "around": at, "high": high, "until": time + late + life, "far": 0.0, "turn": 0.0, "speed": 0.0, "since": time})
	return i


## Circles around somebody, or around a place.
func circle(what: String, around: Variant, far: float, turn: float, speed: float, size: float, time: float, life: float, tint: Color, strength: float, high: float) -> void:
	var i: int = stand(what, "drift", around, size, time, life, tint, strength, high)
	_moving = _moving.filter(func(one: Dictionary) -> bool: return one["i"] != i)
	_moving.append({"i": i, "around": around, "high": high, "until": time + life, "far": far, "turn": turn, "speed": speed, "since": time})


func fly(what: String, from: Vector3, to: Vector3, size: float, time: float, life: float, tint: Color, strength: float, high: float) -> void:
	var i: int = stand(what, "drift", from, size, time, life * 1.6, tint, strength, high)
	_moving.append({"i": i, "from": from, "to": to, "high": high, "until": time + life * 1.6, "since": time, "life": life})


func tick(time: float) -> void:
	super(time)
	for j: int in range(_moving.size() - 1, -1, -1):
		var one: Dictionary = _moving[j]
		var past: float = time - float(one["since"])
		if time > one["until"] or one.has("around") and typeof(one["around"]) == TYPE_OBJECT and not is_instance_valid(one["around"]):
			_moving.remove_at(j)
			continue
		var place: Vector3
		if one.has("from"):
			var t: float = clampf(past / float(one["life"]), 0.0, 1.0)
			place = (one["from"] as Vector3).lerp(one["to"], t) + Vector3(0, sin(t * PI) * 0.6, 0)
		else:
			var turn: float = float(one["turn"]) + float(one["speed"]) * past
			place = _spot(one["around"]) + Vector3(cos(turn), 0, sin(turn)) * float(one["far"])
		multimesh.set_instance_transform(one["i"], Transform3D(Basis.IDENTITY, place + Vector3(0, one["high"], 0)))


func clear() -> void:
	super()
	_moving.clear()


static func _spot(at: Variant) -> Vector3:
	return (at as Node3D).position if at is Node3D else at as Vector3
