class_name Ink
## The ink materials, made once and shared.

static var _materials: Dictionary[String, ShaderMaterial] = {}


## `kind` is a file name in shaders/. "ink" comes with its outline.
static func material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = load("res://shaders/%s.gdshader" % kind)
		made.set_shader_parameter("ink_noise", preload("res://assets/textures/ink_noise.png"))
		_materials[kind] = made
		if kind == "ink":
			made.next_pass = material("outline")
		elif kind == "scenery":
			made.next_pass = material("outline_scenery")
	return _materials[kind]


static func show_outlines(on: bool) -> void:
	material("ink").next_pass = material("outline") if on else null


## Houses and plants without their outline are half as much to draw.
static func show_scenery_outlines(on: bool) -> void:
	material("scenery").next_pass = material("outline_scenery") if on else null


## What a zone has painted on its ground, or null for bare paper.
static func lay_ground(laid: Texture2D, half: Vector2, green: bool = false) -> void:
	material("ground").set_shader_parameter("green", 1.0 if green else 0.0)
	material("ground").set_shader_parameter("laid", laid)
	material("ground").set_shader_parameter("laid_half", half if laid != null else Vector2.ZERO)


## Scenery in front of this spot opens up, `opens` times as wide as around a hero who walks.
static func look_at(hero: Vector3, opens: float = 1.0) -> void:
	for kind: String in ["scenery", "outline_scenery", "reeds", "canes"]:
		material(kind).set_shader_parameter("hero_at", hero + Vector3(0, 1, 0))
		material(kind).set_shader_parameter("opens", opens)


## False paints everything in plain ink.
static func show_pigment(on: bool) -> void:
	for kind: String in ["ink", "ground", "scenery", "reeds", "canes", "water"]:
		material(kind).set_shader_parameter("pigment", 1.0 if on else 0.0)
