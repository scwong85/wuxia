class_name PartyPanel
extends PanelContainer
## Opens a room, joins one, and shows who is in it.

var _rows: VBoxContainer
var _status: Label
var _code: LineEdit
var _why: String = ""


func _ready() -> void:
	theme = PaperTheme.make(18)
	visible = false
	add_to_group("menus")
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = 380
	_rows.add_theme_constant_override("separation", 8)
	add_child(_rows)
	Party.changed.connect(_refresh)
	Party.ended.connect(func(why: String) -> void:
		_why = why
		visible = visible or why != ""
		_refresh())
	Party.began.connect(func() -> void: visible = visible and Party.members.size() == 1)
	_refresh()


func cancel() -> void:
	hide()


func _process(_delta: float) -> void:
	if not visible:
		return
	reset_size()  # wrapped lines only know their height a frame later
	position = ((get_viewport_rect().size - size) * 0.5).floor()
	if Party.state == Party.State.CONNECTING:
		_status.text = "Connecting…" if Party.waited() < 4.0 else Words.say("Waking the server. This can take a minute: %d s") % Party.waited()
	elif Party.together():
		_status.text = _who_is_here()


func _refresh() -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_status = Label.new()
	match Party.state:
		Party.State.ALONE:
			_alone()
		Party.State.CONNECTING:
			_rows.add_child(_status)
			_button(_rows, "Cancel", Party.leave)
		Party.State.TOGETHER:
			_together()


func _alone() -> void:
	var you: LineEdit = _field(_rows, "Your name", Settings.kept("name", ""), 14)
	you.text_changed.connect(func(text: String) -> void: Settings.keep("name", text))
	_button(_rows, "Open a room", func() -> void:
		_why = ""
		Party.open_room())
	var row: HBoxContainer = HBoxContainer.new()
	_rows.add_child(row)
	_code = _field(row, "Six-digit code", "", 6)
	_code.text_submitted.connect(func(_text: String) -> void: _join())
	_button(row, "Join", _join)
	_direct_switch()
	_status.text = _why
	_status.add_theme_color_override("font_color", PaperTheme.SEAL)
	_status.visible = _why != ""
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(_status)
	_button(_rows, "Close", hide)


func _join() -> void:
	var code: String = _code.text.strip_edges()
	if code.length() == 6 and code.is_valid_int():
		_why = ""
		Party.join(code)
	else:
		_why = "A code has six digits"
		_refresh()


func _together() -> void:
	var code: Label = Label.new()
	code.text = Words.say("Room  %s") % Party.room
	code.add_theme_font_size_override("font_size", 34)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(code)
	_button(_rows, "Copy link for friends", func() -> void: DisplayServer.clipboard_set(Party.invitation()))
	_status.text = _who_is_here()
	_rows.add_child(_status)
	_direct_switch()
	_button(_rows, "Leave", Party.leave)
	_button(_rows, "Close", hide)


func _who_is_here() -> String:
	var lines: PackedStringArray = []
	var ids: Array[int] = Party.members.keys()
	ids.sort()
	for id: int in ids:
		var line: String = "you" if id == Party.me else Words.say("%s, %s ms") % ["direct line" if Party.is_direct(id) else "over the server", Party.delays.get(id, "…")]
		lines.append("%s  ·  %s" % [Party.members[id]["name"], line])
	if ids.size() == 1:
		lines.append("Waiting for friends…")
	return "\n".join(lines)


func _direct_switch() -> void:
	if not DirectLinks.possible():
		return
	var direct: CheckButton = CheckButton.new()
	direct.text = "Direct lines"
	direct.focus_mode = Control.FOCUS_NONE
	direct.button_pressed = Settings.kept("direct", true)
	direct.toggled.connect(func(on: bool) -> void:
		Settings.keep("direct", on)
		Party.introduce())
	_rows.add_child(direct)
	var note: Label = Label.new()
	note.text = "Faster, but friends in the room can find out your internet address."
	note.add_theme_font_size_override("font_size", 14)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(note)


func _button(parent: Node, text: String, action: Callable) -> void:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(action)
	parent.add_child(made)


func _field(parent: Node, hint: String, text: String, longest: int) -> LineEdit:
	var made: LineEdit = LineEdit.new()
	made.placeholder_text = hint
	made.text = text
	made.max_length = longest
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made
