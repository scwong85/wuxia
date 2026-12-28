class_name InkPool
extends MultiMeshInstance3D
## A round of small pictures in one draw call. The oldest gives way to the newest.
## The web renderer keeps custom data as half floats: after some minutes a birth time would be off by a quarter of a second,
## later by a whole one. So the shaders count from a start that moves along, see `tick`.

const DEAD: Color = Color(-100, 1, 0, 0)
const MOVES_ON: float = 24.0  ## seconds
const LASTS: float = 12.0  ## nothing lives longer than this

var kind: String
var _since: float = 0.0
var _next: int = 0
var _all: PackedColorArray = []  ## the custom data with true times


func _init(shape: Mesh, count: int, shader: String) -> void:
	kind = shader
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = count
	material_override = Ink.material(shader)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	_all.resize(count)
	clear()


func clear() -> void:
	_all.fill(DEAD)
	for i: int in _all.size():
		multimesh.set_instance_custom_data(i, DEAD)


func tick(time: float) -> void:
	if time - _since > MOVES_ON or time < _since:
		_since = maxf(time - 1.0, 0.0)
		for i: int in _all.size():
			if _all[i].r > DEAD.r:
				if time - _all[i].r > LASTS:
					_all[i] = DEAD
				_store(i)
	Ink.material(kind).set_shader_parameter("clock", time - _since)


## Returns its number, for those who want to move it later. `data` is (birth, three numbers for the shader).
func put(where: Transform3D, data: Color, tint: Color) -> int:
	var i: int = _next
	_next = (_next + 1) % _all.size()
	_all[i] = data
	multimesh.set_instance_transform(i, where)
	multimesh.set_instance_color(i, tint)
	_store(i)
	return i


func next() -> int:
	return _next


func _store(i: int) -> void:
	var data: Color = _all[i]
	multimesh.set_instance_custom_data(i, DEAD if data.r <= DEAD.r else Color(data.r - _since, data.g, data.b, data.a))
