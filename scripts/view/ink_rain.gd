class_name InkRain
extends MultiMeshInstance3D
## Rain of ink, all in one draw call. A form asks for it with "rain" in its data: {tier, radius, count, each, kind}:
## rain falls in needles; flakes are snow, leaves or sparks that drift down slowly.

const MOST: int = 420
const FALL: float = 0.17
const DRIFT: float = 0.95

var _next: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 11
	var quad: QuadMesh = QuadMesh.new()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	material_override = Ink.material("rain")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	clear()


func clear() -> void:
	for i: int in MOST:
		multimesh.set_instance_custom_data(i, Color(-100, 1, 0, 0))


func tick(time: float) -> void:
	Ink.material("rain").set_shader_parameter("clock", time)


## Returns where some of them land, for the splashes.
func fall(at: Vector3, radius: float, count: int, time: float, tint: Color, strength: float, kind: String = "rain") -> PackedVector3Array:
	var landed: PackedVector3Array = []
	for i: int in count:
		var spot: Vector3 = at + Vector3(sqrt(_rng.randf()) * radius, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		multimesh.set_instance_transform(_next, Transform3D(Basis.IDENTITY, spot))
		multimesh.set_instance_custom_data(_next, Color(time + _rng.randf() * 0.16 - FALL * 0.5, FALL, _rng.randf_range(1.0, 2.6), _rng.randf()) if kind == "rain" \
				else Color(time + _rng.randf() * 0.5 - DRIFT * 0.45, DRIFT * _rng.randf_range(0.8, 1.2), _rng.randf_range(0.16, 0.42), 2.0 + _rng.randf()))
		multimesh.set_instance_color(_next, Color(tint, strength))
		_next = (_next + 1) % MOST
		if i % 7 == 0 and kind == "rain":
			landed.append(spot)
	return landed
