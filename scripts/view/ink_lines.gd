class_name InkLines
extends InkPool
## Straight ink: ropes, threads, the bars of a gate, a line from stone to stone. All in one draw call.
## An end that belongs to somebody goes along with them.

const MOST: int = 72
## number in the shader, how wide in metres, how far it hangs through for each metre, how high above the ground
const KINDS: Dictionary[String, Array] = {"line": [0, 0.16, 0.0, 1.1], "rope": [1, 0.09, 0.05, 1.15], "thread": [2, 0.045, 0.03, 1.2],
	"beam": [3, 0.26, 0.0, 1.0], "cut": [4, 0.11, 0.0, 1.2], "chalk": [5, 0.07, 0.0, 0.05]}

var _tied: Array[Dictionary] = []  ## {i, from, to, sag, until}: `from` and `to` are places, or people and how high


func _init() -> void:
	var strip: PlaneMesh = PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_width = 11
	super(strip, MOST, "line")


func draw(kind: String, from: Variant, to: Variant, time: float, life: float, tint: Color, strength: float = 1.0, wide: float = 1.0, late: float = 0.0) -> void:
	var about: Array = KINDS[kind]
	var i: int = put(_between(from, to, about), Color(time + late, life, float(about[1]) * wide, float(about[0]) + randf() * 0.9), Color(tint, strength))
	_tied = _tied.filter(func(one: Dictionary) -> bool: return one["i"] != i)
	if from is Node3D or to is Node3D:
		_tied.append({"i": i, "from": from, "to": to, "about": about, "until": time + life})


func tick(time: float) -> void:
	super(time)
	for j: int in range(_tied.size() - 1, -1, -1):
		var one: Dictionary = _tied[j]
		if time > one["until"] or not is_instance_valid(one["from"]) and one["from"] is Object or not is_instance_valid(one["to"]) and one["to"] is Object:
			_tied.remove_at(j)
		else:
			multimesh.set_instance_transform(one["i"], _between(one["from"], one["to"], one["about"]))


func clear() -> void:
	super()
	_tied.clear()


static func _between(from: Variant, to: Variant, about: Array) -> Transform3D:
	var up: Vector3 = Vector3(0, about[3], 0)
	var a: Vector3 = (from as Node3D).position + up if from is Node3D else from as Vector3
	var b: Vector3 = (to as Node3D).position + up if to is Node3D else to as Vector3
	return Transform3D(Basis(b - a, Vector3(0, -float(about[2]) * a.distance_to(b), 0), Vector3(0, 0, 1)), a)
