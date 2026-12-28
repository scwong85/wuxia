class_name RibbonStroke
extends MeshInstance3D
## One brush stroke. Feed it the weapon while the move is on; it then dries and fades by itself.

var path: RibbonPath = RibbonPath.new()
var ends_at: float = -1.0
var stands: Transform3D  ## where the hero stood when a stroke with a way of its own began
var drawn: float = 0.0  ## how much of that way is painted, 0 to 1
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _material: ShaderMaterial = Ink.material("ribbon").duplicate()
var _life: float = 0.4


func _init() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	visible = false


## `look` is one of the "strokes" of a move.
## `brush` is the style's own hand: split (dry hairs), wash (thin ink) and bump (cloudy edges), each 0 to 1; form, see RibbonPath;
## edge, a colour that its rim keeps whatever the 内功.
## `spread` is how the ink of the 内功 behaves, or "".
func start(look: Dictionary, tint: Color = Color(0.36, 0.62, 0.50), faint: float = 1.0, brush: Dictionary = {}, spread: String = "") -> void:
	path.clear()
	path.width = float(look["width"]) * lerpf(0.55, 1.0, faint)
	path.thrust = look["kind"] == "thrust" or look.has("path")
	path.form = str(look.get("form", brush.get("form", "")))
	drawn = 0.0
	_life = float(look["life"])
	_material.set_shader_parameter("life", _life)
	_material.set_shader_parameter("accent_colour", tint)
	_material.set_shader_parameter("strength", faint * [1.0, 0.7, 0.7, 0.45][int(look.get("layer", 0))])
	for part: String in ["split", "wash", "bump"]:
		_material.set_shader_parameter(part, float(brush.get(part, 0.0)))
	_material.set_shader_parameter("edge_colour", Color(str(brush.get("edge", "#000000"))))
	_material.set_shader_parameter("edged", 0.9 if brush.has("edge") else 0.0)
	_material.set_shader_parameter("spread", DataCheck.SPREADS.find(spread) + 1)
	_material.set_shader_parameter("colouring", 0.85 if int(look.get("layer", 0)) > 0 else (0.2 if spread == "plain" else 0.42 if spread != "" else 0.0))
	_mesh.clear_surfaces()
	visible = true
	ends_at = INF


func add(tip: Vector3, grip: Vector3, time: float) -> void:
	path.add(tip, grip, time)


## Rebuild the mesh. Call it once per frame while the stroke grows.
func draw(view: Vector3) -> void:
	_mesh.clear_surfaces()
	if path.tips.size() < 3:
		return
	path.build(view)
	var length: float = maxf(path.along[-1], 0.001)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
	for i: int in path.tips.size():
		_mesh.surface_set_uv2(Vector2(path.births[i], path.along[i] / length))
		_mesh.surface_set_uv(Vector2(path.along[i], 1.0))
		_mesh.surface_add_vertex(path.outer[i])
		_mesh.surface_set_uv2(Vector2(path.births[i], path.along[i] / length))
		_mesh.surface_set_uv(Vector2(path.along[i], 0.0))
		_mesh.surface_add_vertex(path.inner[i])
	_mesh.surface_end()


func finish(time: float) -> void:
	ends_at = time + _life


## The stroke is complete. It dries from the moment its last point was added.
func finish_now() -> void:
	if ends_at == INF:
		finish(path.births[-1] if not path.births.is_empty() else 0.0)


func tick(time: float) -> void:
	if not visible:
		return
	_material.set_shader_parameter("clock", time)
	if time > ends_at:
		visible = false
		_mesh.clear_surfaces()
