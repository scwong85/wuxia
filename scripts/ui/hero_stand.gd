class_name HeroStand
extends Control
## A hero at full size on a page, alive and in what they wear. Drag to turn them, tap to look at the face. It has a small world of its own.
## The man and the woman of the portraits are shown in their finely drawn figure, everybody else as in the game.

const HIGH: float = 2.12  ## metres from the lower to the upper edge

var person: Person
var near: bool = false  ## looks at the face
var _fine: FineHero
var _view: SubViewport
var _eye: Camera3D
var _picture: TextureRect
var _turn: float = 0.25
var _close: float = 0.0
var _moved: float = 0.0  ## how far the finger has gone since it came down


func _init() -> void:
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
	person.play("idle", 0.0)
	_fine = FineHero.new(person)


static func of(record: HeroRecord) -> HeroStand:
	var made: HeroStand = HeroStand.new()
	made.dress(record.appearance, Appearance.shown(record.worn, record.weapon_for(record.place_of(0))), Color(str(StyleData.inner(record.inner)["ink"])) if record.inner != "" else Ally.TINTS[0], "" if record.unarmed() else record.in_hands()[0])
	return made


func dress(look: Dictionary, shown: Dictionary, sash: Color, style_id: String = "") -> void:
	person.dress(look, shown, sash)
	var weapon: Dictionary = StyleData.load_style(style_id).get("weapon", {}) if style_id != "" else {}
	var model: String = weapon.get("model", "")
	person.wield(model, 0.98, bool(weapon.get("left", false)))
	# At rest; a long weapon stands on the ground beside them.
	var clip: String = "idle" if model in ["", Person.GUARDS] else "hold_low" if float(weapon.get("tip", 1.0)) < 1.15 else "hold_tall"
	var box: AABB = person.held.mesh.get_aabb() if person.held.visible else AABB()
	person.held.position.y = -box.position.y - 1.30 if clip == "hold_tall" else 0.0  # its foot comes down to the ground
	person.held.rotation.x = PI * 0.5 if model == "Bow" else 0.0  # hangs at the side
	if person.player.current_animation != clip:
		person.play(clip, 0.0)
	_fine.dress(look, shown, sash, model == Person.GUARDS)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# As many points as the screen really has, so the lines stay sharp.
	var points: Vector2 = size * get_global_transform_with_canvas().get_scale() * get_window().get_screen_transform().get_scale()
	_view.size = Vector2i(points.clamp(Vector2(32, 32), Vector2(1400, 1400)))
	_close = move_toward(_close, 1.0 if near else 0.0, delta * 4.0)
	var step: float = smoothstep(0.0, 1.0, _close)
	var whole: float = maxf(HIGH, 1.25 * size.y / maxf(size.x, 1.0))  # in a narrow place the arms must fit as well
	var bust: float = maxf(0.60, 0.50 * size.y / maxf(size.x, 1.0)) if _fine.seen else 0.52
	_eye.size = lerpf(whole, bust, step)
	_eye.position.y = lerpf(0.98 + (whole - HIGH) * 0.42, 1.70 if _fine.seen else 1.715, step)
	person.rotation.y = _turn
	person.tick(delta)
	_fine.tick(delta)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(size.x * 0.5, size.y * 0.42), minf(size.x, size.y) * 0.40, Color(PaperTheme.CARD, 0.8), true, -1.0, true)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.955), 0.0, Vector2(1.0, 0.13))
	for i: int in 5:
		draw_circle(Vector2.ZERO, size.y * (0.33 - i * 0.045), Color(PaperTheme.INK, 0.07 * (1.0 - _close)), true, -1.0, true)


func _gui_input(event: InputEvent) -> void:
	var drag: InputEventMouseMotion = event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += drag.relative.x * 0.012
		_moved += drag.relative.length()
		accept_event()
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_moved = 0.0
		elif _moved < 12.0:
			near = not near
		accept_event()
