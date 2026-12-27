class_name HeroStand
extends Control
## The hero at full size on a page, alive and in what they wear. Drag to turn them. It has a small world of its own.

const HIGH: float = 2.12  ## metres from the lower to the upper edge

var person: Person
var _view: SubViewport
var _eye: Camera3D
var _picture: TextureRect
var _turn: float = 0.25


func _init(record: HeroRecord) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	_eye = Camera3D.new()
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.size = HIGH
	_eye.position = Vector3(0, 0.98, 8)
	_view.add_child(_eye)
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	person = Person.new("Hero")
	_view.add_child(person)
	dress(record)


func dress(record: HeroRecord) -> void:
	person.wear(Stage.LOOKS[record.look % Stage.LOOKS.size()])
	if not record.hands.is_empty():
		var style: Dictionary = StyleData.load_style(record.hands[0])
		var weapon: Dictionary = style.get("weapon", {})
		person.wield(weapon.get("model", ""))
		# Upright and at rest; a long weapon points up, or it would stand in the ground.
		person.play("bow_idle" if weapon.get("model", "") == "Bow" else "idle" if weapon.get("model", "") == "" else "lamp_idle" if float(weapon.get("tip", 1.0)) < 1.15 else "fan_idle", 0.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# As many points as the screen really has, so the lines stay sharp.
	var points: Vector2 = size * get_global_transform_with_canvas().get_scale() * get_window().get_screen_transform().get_scale()
	_view.size = Vector2i(points.clamp(Vector2(32, 32), Vector2(1400, 1400)))
	_eye.size = maxf(HIGH, 1.25 * size.y / maxf(size.x, 1.0))  # in a narrow place the arms must fit as well
	_eye.position.y = 0.98 + (_eye.size - HIGH) * 0.42
	person.rotation.y = _turn
	person.tick(delta)


func _draw() -> void:
	var middle: Vector2 = Vector2(size.x * 0.5, size.y * 0.42)
	draw_circle(middle, minf(size.x, size.y) * 0.40, Color(PaperTheme.CARD, 0.8), true, -1.0, true)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.955), 0.0, Vector2(1.0, 0.13))
	for i: int in 5:
		draw_circle(Vector2.ZERO, size.y * (0.33 - i * 0.045), Color(PaperTheme.INK, 0.07), true, -1.0, true)


func _gui_input(event: InputEvent) -> void:
	var drag: InputEventMouseMotion = event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += drag.relative.x * 0.012
		accept_event()
