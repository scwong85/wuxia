class_name GroundGlyph
extends Label3D
## One great character brushed on the ground: the signature under an art at its height.

const LASTS: float = 2.6

var _born: float = -100.0
var _ink: Color = Color.BLACK


func _init() -> void:
	font = PaperTheme.font()
	font_size = 220
	outline_size = 0
	pixel_size = 0.030
	shaded = false
	double_sided = false
	no_depth_test = false
	rotation_degrees = Vector3(-90, 0, 0)
	render_priority = -1
	visible = false


func write(what: String, at: Vector3, time: float, ink: Color) -> void:
	text = what
	position = at + Vector3(0, 0.05, 0)
	_born = time
	_ink = ink.lerp(Color(0.12, 0.11, 0.13), 0.55)
	visible = true


func tick(time: float) -> void:
	if not visible:
		return
	var age: float = (time - _born) / LASTS
	visible = age < 1.0
	modulate = Color(_ink, 0.72 * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.55, 1.0, age)))
	scale = Vector3.ONE * (0.86 + 0.14 * (1.0 - exp(-age * 30.0)))
