class_name BannerPanel
extends PanelContainer
## One large word, a line below it and a few choices.

var _rows: VBoxContainer


func _init() -> void:
	theme = PaperTheme.make(20)
	visible = false
	add_to_group("over")
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = 400
	_rows.add_theme_constant_override("separation", 8)
	add_child(_rows)


func open(word: String, line: String, choices: Dictionary[String, Callable]) -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var big: Label = Label.new()
	big.text = word
	big.add_theme_font_size_override("font_size", 64)
	big.add_theme_color_override("font_color", PaperTheme.SEAL)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(big)
	if line != "":
		var words: Label = Label.new()
		words.text = line
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rows.add_child(words)
	var list: GridContainer = GridContainer.new()
	list.columns = 2 if choices.size() > 6 else 1
	_rows.add_child(list)
	for text: String in choices:
		var button: Button = Button.new()
		button.text = text
		button.pressed.connect(func() -> void:
			hide()
			choices[text].call())
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(button)
		if button.get_index() == 0 and Settings.on_pad:
			button.grab_focus.call_deferred()
	visible = true


func _process(_delta: float) -> void:
	if visible:
		reset_size()
		var view: Vector2 = get_viewport_rect().size
		scale = Vector2.ONE * minf(1.0, view.y / (size.y + 16.0))
		position = ((view - size * scale) * 0.5).floor()
