class_name ProofHud
extends CanvasLayer
## Frame times, the crowd slider and the test button.

const INK_TEXT: Color = Color(0.13, 0.12, 0.14)
const SEAL: Color = Color(0.72, 0.25, 0.18)

var slider: HSlider
var _proof: Proof
var _numbers: Label
var _result: Label
var _crowd: Label
var _auto: CheckButton
var _calm: CheckButton
var _test: Button
var _loading: ColorRect
var _graph: Control
var _refresh: float = 0.0


func _init(proof: Proof) -> void:
	_proof = proof


func _ready() -> void:
	var look: Theme = Theme.new()
	look.default_font_size = 19
	for kind: String in ["Label", "Button", "CheckButton"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			look.set_color(state, kind, INK_TEXT)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		look.set_stylebox(state, "Button", _card(Color(0.97, 0.95, 0.9, 0.95 if state == "hover" else 0.8)))
		look.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	look.set_stylebox("disabled", "Button", _card(Color(0.97, 0.95, 0.9, 0.4)))
	look.set_stylebox("panel", "PanelContainer", _card(Color(0.97, 0.95, 0.9, 0.82)))

	var panel: PanelContainer = PanelContainer.new()
	panel.theme = look
	panel.position = Vector2(16, 16)
	add_child(panel)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.custom_minimum_size.x = 300
	panel.add_child(rows)
	_numbers = _label(rows, "")
	_graph = Control.new()
	_graph.custom_minimum_size = Vector2(300, 44)
	_graph.draw.connect(_draw_graph)
	rows.add_child(_graph)
	_crowd = _label(rows, "")
	slider = HSlider.new()
	slider.max_value = Proof.CROWD_LIMIT
	slider.step = 1
	slider.custom_minimum_size.y = 28
	slider.focus_mode = Control.FOCUS_NONE
	rows.add_child(slider)
	_auto = _switch(rows, "Fight by itself", func(on: bool) -> void: _proof.auto_play = on)
	_calm = _switch(rows, "Enemy animation at 30 per second", _proof.set_calm_crowd)
	_switch(rows, "Outlines", Ink.show_outlines).set_pressed_no_signal(true)
	_switch(rows, "Half resolution", func(on: bool) -> void: get_viewport().scaling_3d_scale = 0.5 if on else 1.0)
	_test = _button(rows, "Run the 20 second test", func() -> void: _proof.start_test(20.0))
	_label(rows, "WASD or left stick to run, mouse to aim")
	_result = _label(rows, "")
	_result.visible = false

	var moves: HBoxContainer = HBoxContainer.new()
	moves.theme = look
	moves.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	moves.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	moves.grow_vertical = Control.GROW_DIRECTION_BEGIN
	moves.add_theme_constant_override("separation", 14)
	add_child(moves)
	for id: String in _proof.hero.style["moves"]:
		var keys: String = "click" if id == "tingyu.light1" else "R"
		var made: Button = _button(moves, "%s\n%s" % [_proof.hero.style["moves"][id]["name"], keys], _proof.attack.bind(id))
		made.custom_minimum_size = Vector2(130, 84)

	_loading = ColorRect.new()
	_loading.color = Color(0.929, 0.902, 0.839)
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_loading)
	var words: Label = Label.new()
	words.text = "研墨"
	words.add_theme_font_size_override("font_size", 64)
	words.add_theme_color_override("font_color", INK_TEXT)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_child(words)
	refresh_choices()
	slider.value_changed.connect(func(value: float) -> void:
		_proof.set_crowd(int(value))
		refresh_choices())


func _card(colour: Color) -> StyleBoxFlat:
	var card: StyleBoxFlat = StyleBoxFlat.new()
	card.bg_color = colour
	card.set_corner_radius_all(6)
	card.set_content_margin_all(12)
	return card


func _label(parent: Node, text: String) -> Label:
	var made: Label = Label.new()
	made.text = text
	parent.add_child(made)
	return made


func _button(parent: Node, text: String, action: Callable) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(action)
	parent.add_child(made)
	return made


func _switch(parent: Node, text: String, action: Callable) -> CheckButton:
	var made: CheckButton = CheckButton.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.toggled.connect(action)
	parent.add_child(made)
	return made


func show_loading(on: bool) -> void:
	_loading.visible = on


func refresh_choices() -> void:
	if _auto == null:
		return
	_auto.set_pressed_no_signal(_proof.auto_play)
	_calm.set_pressed_no_signal(_proof.calm_crowd)
	slider.set_value_no_signal(_proof.bandits.size())
	_crowd.text = "Enemies: %d" % _proof.bandits.size()


func show_result(result: Dictionary) -> void:
	_result.visible = true
	_result.text = "%s with %d enemies\n%.1f fps, 95%% under %.1f ms, worst %.1f ms\nFirst hit: worst %.1f ms" % [
		"Holds 60 fps" if result["holds60"] else "Does not hold 60 fps", result["enemies"],
		result["fps"], result["p95Ms"], result["worstMs"], result["firstHitMs"]]
	_result.add_theme_color_override("font_color", INK_TEXT if result["holds60"] else SEAL)


func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = 0.25
	var stats: FrameStats = _proof.stats
	var first: String = "–" if _proof.first_hit_ms < 0.0 else "%.1f ms" % _proof.first_hit_ms
	_numbers.text = "%.0f fps   %.1f ms\n95%% under %.1f ms, worst %.1f ms\nScripts %.1f ms, %d draw calls\nFirst hit: worst frame %s" % [
		stats.fps(), stats.average(), stats.percentile(0.95), stats.worst(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), first]
	_test.disabled = _proof.testing()
	_test.text = "Testing…" if _proof.testing() else "Run the 20 second test"
	_graph.queue_redraw()


## One bar per frame; the line is 60 fps.
func _draw_graph() -> void:
	var times: PackedFloat32Array = _proof.stats.recent(150)
	for i: int in times.size():
		var tall: float = minf(times[i] / 50.0, 1.0) * 44.0
		_graph.draw_rect(Rect2(i * 2, 44.0 - tall, 1.5, tall), SEAL if times[i] > FrameStats.LATE_MS else INK_TEXT)
	var line: float = 44.0 - 16.7 / 50.0 * 44.0
	_graph.draw_line(Vector2(0, line), Vector2(300, line), Color(SEAL, 0.6))
