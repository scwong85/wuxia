class_name ChapterCard
extends Control
## The page between two chapters: what has ended, a seal with the number, the name and the epithet of the one that begins, over
## painted hills. It goes by itself; a press goes on sooner. "covered" says that nothing of the game can be seen any more.
## In "chapters" in data/world.json: "motto" the epithet, "painting" pictures of assets/film, from the back to the front; "name:0.3" lets one sink by that part of the page.

signal covered

const SPREADS: float = 0.9  ## seconds in which the paper covers the game
const STAYS: float = 7.5
const LEAVES: float = 0.9
const SOONEST: float = 1.6  ## before this a press only shows everything
const DRIFT: float = 26.0  ## pixels that the hills in front move while the page stands

var clock: float = 0.0
var _told: bool = false
var _paper: ColorRect
var _hills: Array[TextureRect] = []
var _sinks: PackedFloat32Array = []
var _texts: VBoxContainer
var _lines: Array[Label] = []  ## appear one after another
var _hint: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	visible = false
	theme = PaperTheme.make(20)
	add_to_group("over")
	_paper = ColorRect.new()
	_paper.color = Color("#f0e9da")
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.material = _brush()
	(_paper.material as ShaderMaterial).set_shader_parameter("grain", 0.08)
	add_child(_paper)
	_texts = VBoxContainer.new()
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_theme_constant_override("separation", 10)
	add_child(_texts)
	_hint = Label.new()
	_hint.text = "Tap to go on"
	_hint.add_theme_font_size_override("font_size", 16)
	add_child(_hint)


func open() -> bool:
	return visible


func show_chapter(id: String) -> void:
	var about: Dictionary = Chapters.about(id)
	clock = 0.0
	_told = false
	for old: Node in _hills + Array(_texts.get_children()):
		old.queue_free()
		old.get_parent().remove_child(old)
	_hills.clear()
	_sinks.clear()
	_lines.clear()
	for art: String in about.get("painting", []):
		var hill: TextureRect = TextureRect.new()
		hill.texture = load("res://assets/film/%s.webp" % art.get_slice(":", 0))
		hill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hill.material = _brush()
		add_child(hill)
		move_child(hill, 1 + _hills.size())
		_hills.append(hill)
		_sinks.append(float(art.get_slice(":", 1)) if art.contains(":") else 0.0)
	var place: int = Chapters.all().find(about)
	if place > 0:
		_line(Words.say("%s: the end") % Chapters.title(Chapters.all()[place - 1]["id"]), 18, Color(PaperTheme.INK, 0.6))
	_seal(Words.say(about["seal"]))
	_line(about["name"], 64 if Words.language == "zh" else 50, PaperTheme.INK)
	_line(about["motto"], 25, PaperTheme.INK)
	visible = true
	_arrange()


func _seal(text: String) -> void:
	var one: Label = _line(text, 24, PaperTheme.PAPER)
	one.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	one.autowrap_mode = TextServer.AUTOWRAP_OFF
	var red: StyleBoxFlat = StyleBoxFlat.new()
	red.bg_color = PaperTheme.SEAL
	red.set_corner_radius_all(5)
	red.content_margin_left = 16
	red.content_margin_right = 16
	red.content_margin_top = 6
	red.content_margin_bottom = 6
	one.add_theme_stylebox_override("normal", red)


func _line(text: String, size_of_it: int, ink: Color) -> Label:
	var one: Label = Label.new()
	one.text = text
	one.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	one.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	one.add_theme_font_size_override("font_size", size_of_it)
	one.add_theme_color_override("font_color", ink)
	_texts.add_child(one)
	_lines.append(one)
	return one


static func _brush() -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = preload("res://shaders/film.gdshader")
	made.set_shader_parameter("ink_noise", preload("res://assets/textures/ink_noise.png"))
	return made


## A press: first everything is there, then the page goes.
func press() -> void:
	if not visible:
		return
	clock = maxf(clock, STAYS) if clock >= SOONEST else maxf(clock, SOONEST)


## At once, as if it had been read.
func skip() -> void:
	if not visible:
		return
	visible = false
	if not _told:
		_told = true
		covered.emit()


func cancel() -> void:
	press()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		press()
		accept_event()


func _input(event: InputEvent) -> void:
	if visible and (event is InputEventKey and event.pressed and not event.echo or event is InputEventJoypadButton and event.pressed):
		press()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	clock += minf(delta, 0.25)  # the walk to the next area may take a moment, and the page waits for it; more, or it would stand forever on a slow machine
	if clock >= SPREADS and not _told:
		_told = true
		covered.emit()
	if clock >= STAYS + LEAVES:
		visible = false
		return
	_arrange()


func _arrange() -> void:
	var view: Vector2 = get_viewport_rect().size
	var paper: ShaderMaterial = _paper.material
	paper.set_shader_parameter("shape", view)
	paper.set_shader_parameter("reveal", clampf(clock / SPREADS, 0.0, 1.0))
	modulate.a = 1.0 - clampf((clock - STAYS) / LEAVES, 0.0, 1.0)
	for i: int in _hills.size():
		var hill: TextureRect = _hills[i]
		var part: float = float(i + 1) / _hills.size()
		var shape: Vector2 = hill.texture.get_size()
		hill.size = shape * (view.x * 1.08 / shape.x)
		hill.position = Vector2(-view.x * 0.04 - DRIFT * part * clock / STAYS, view.y - hill.size.y * (1.0 if i == _hills.size() - 1 else 1.12) + _sinks[i] * view.y)
		if _sinks[i] > 0.0:  # never into the words
			hill.position.y = maxf(hill.position.y, _texts.position.y + _texts.size.y - hill.size.y * 0.07)
		var paint: ShaderMaterial = hill.material
		paint.set_shader_parameter("shape", shape)
		paint.set_shader_parameter("clock", clock)
		paint.set_shader_parameter("reveal", clampf((clock - 0.5 - 0.3 * i) / 1.6, 0.0, 1.0))
		hill.modulate.a = 0.55 if i < _hills.size() - 1 else 0.85
	_texts.size = Vector2(minf(view.x * 0.8, 820.0), 0.0)
	_texts.position = Vector2((view.x - _texts.size.x) * 0.5, view.y * 0.12)
	for i: int in _lines.size():
		_lines[i].modulate.a = 1.0 if clock >= SOONEST and i < _lines.size() - 1 else clampf((clock - 0.7 - 0.35 * i) / 0.7, 0.0, 1.0)
	_hint.position = Vector2(view.x - _hint.size.x - 24.0, view.y - _hint.size.y - 14.0)
	_hint.modulate.a = 0.55 * clampf((clock - 2.5) / 0.6, 0.0, 1.0)
