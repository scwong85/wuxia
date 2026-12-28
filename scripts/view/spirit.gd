class_name Spirit
extends MeshInstance3D
## The body of one creature of ink. Give it the way its nose flew; the shader bends it along that way.

const MODELS: PackedScene = preload("res://assets/spirits/spirits.glb")
const BONES: int = 48  ## points of the spine, as in shaders/spirit.gdshaderinc
const SIZE: float = 0.86
const SPACING: float = 0.25

static var _meshes: Dictionary[String, Mesh] = {}

var _ink: ShaderMaterial = Ink.material("spirit").duplicate()
var _line: ShaderMaterial = Ink.material("outline_spirit").duplicate()
var _spine: PackedVector3Array = []


func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader moves it, so the box around the mesh says nothing.
	custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	material_override = _ink
	_ink.next_pass = _line
	_spine.resize(BONES)
	visible = false
	_say("size", SIZE)


## `dark` is the creature of black ink with a coloured mane; its twin is all colour with a black one.
func wear(model: String, tint: Color, dark: bool) -> void:
	if not _meshes.has(model):
		var scene: Node = MODELS.instantiate()
		_meshes[model] = (scene.find_child(model) as MeshInstance3D).mesh
		scene.free()
	mesh = _meshes[model]
	var bright: Color = tint.lerp(Color(1.0, 0.95, 0.8), 0.12)
	_ink.set_shader_parameter("soak", 1.0 if dark else 0.45)
	_ink.set_shader_parameter("body_colour", Color(0.21, 0.20, 0.235) if dark else bright)
	_ink.set_shader_parameter("mane_colour", bright if dark else Color(0.17, 0.16, 0.19))
	_ink.set_shader_parameter("scale_colour", tint.lerp(Color(0.86, 0.83, 0.76), 0.45) if dark else tint.darkened(0.62))


## `way` holds the points where the nose was, oldest first, and `along` the metres flown up to each.
func lie_along(way: PackedVector3Array, along: PackedFloat32Array) -> void:
	var at: int = way.size() - 1
	for i: int in BONES:
		var wanted: float = along[-1] - i * SPACING
		while at > 0 and along[at - 1] > wanted:
			at -= 1
		if wanted <= along[0] or at == 0:
			_spine[i] = way[0]
		else:
			_spine[i] = way[at - 1].lerp(way[at], (wanted - along[at - 1]) / maxf(along[at] - along[at - 1], 0.0001))
	_say("spine", _spine)


func show_state(clock: float, grown: float, gone: float) -> void:
	_say("clock", clock)
	_say("grown", grown)
	_say("gone", gone)


## How far and how fast wings or fins beat, and how large it is.
func beat(flap: float, speed: float, size: float) -> void:
	_say("flap", flap)
	_say("beat", speed)
	_say("size", size)


func _say(field: String, value: Variant) -> void:
	_ink.set_shader_parameter(field, value)
	_line.set_shader_parameter(field, value)
