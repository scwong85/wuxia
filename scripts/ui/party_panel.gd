class_name PartyPanel
extends PanelContainer
## Opens a room, joins one, and shows who is in it.

signal wants_hero

var hero_now: Callable = Callable()  ## says who is played, or "" where that is not a saved hero
var _rows: VBoxContainer
var _status: Label
var _code: LineEdit
var _asks_code: bool = false  ## the page with the number pad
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
	visibility_changed.connect(func() -> void:
		if visible:
			_refresh())
	Party.ended.connect(func(why: String) -> void:
		_why = "The room runs another version of the game. Everybody should load the newest one." if why.begins_with("The party plays version") else why
		_asks_code = _asks_code and why != ""  # a wrong code can be put in anew
		visible = visible or why != ""
		_refresh())
	Party.began.connect(func() -> void:
		_asks_code = false
		visible = visible and Party.members.size() == 1)
	_refresh()


func cancel() -> void:
	if _asks_code and Party.state == Party.State.ALONE:
		_turn_page(false)
	else:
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
			if _asks_code:
				_ask_code()
			else:
				_alone()
		Party.State.CONNECTING:
			_rows.add_child(_status)
			_button(_rows, "Cancel", Party.leave)
		Party.State.TOGETHER:
			_together()


func _alone() -> void:
	var who: String = _hero()
	if who != "":
		_line(Words.say("You play %s") % who)
		_button(_rows, "Choose another hero", func() -> void:
			hide()
			wants_hero.emit())
	else:
		var you: LineEdit = LineEdit.new()
		you.placeholder_text = "Your name"
		you.text = Settings.kept("name", "")
		you.max_length = 14
		WebApp.lets_type(you, "Your name")
		you.text_changed.connect(func(text: String) -> void: Settings.keep("name", text))
		_rows.add_child(you)
	_button(_rows, "Open a room", func() -> void:
		_why = ""
		Party.open_room())
	_button(_rows, "Join a room", _turn_page.bind(true))
	_direct_switch()
	_say_why()
	_button(_rows, "Close", hide)


func _say_why() -> void:
	_status.text = _why
	_status.add_theme_color_override("font_color", PaperTheme.SEAL)
	_status.visible = _why != ""
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(_status)


func _turn_page(asks: bool) -> void:
	_asks_code = asks
	_why = ""
	_refresh()


## The code is put in with buttons: the keyboard of a phone does not come up reliably inside a browser. Typing works as well.
func _ask_code() -> void:
	_code = LineEdit.new()
	_code.placeholder_text = "Six-digit code"
	_code.max_length = 6
	_code.virtual_keyboard_enabled = false
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.add_theme_font_size_override("font_size", 28)
	_code.text_changed.connect(func(_text: String) -> void: _when_full())
	_code.text_submitted.connect(func(_text: String) -> void: _join())
	_rows.add_child(_code)
	var pad: GridContainer = GridContainer.new()
	pad.columns = 5
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 8)
	_rows.add_child(pad)
	for digit: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]:
		var key: Button = _button(pad, digit, _put.bind(digit))
		key.custom_minimum_size = Vector2(0, 58)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if digit == "1":
			key.set_meta("first", true)
	_say_why()
	var row: HBoxContainer = HBoxContainer.new()
	_rows.add_child(row)
	for one: Button in [_button(row, "Back", cancel), _button(row, "Erase", func() -> void: _code.text = _code.text.left(-1)), _button(row, "Join a room", _join)]:
		one.custom_minimum_size.y = 46
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not Settings.on_touch and not Settings.on_pad and visible:
		_code.grab_focus.call_deferred()


func _put(digit: String) -> void:
	if _code.text.length() < 6:
		_code.text += digit
		_when_full()


func _when_full() -> void:
	if _code.text.length() == 6 and _code.text.is_valid_int():
		_join()


func _join() -> void:
	var code: String = _code.text.strip_edges()
	if code.length() == 6 and code.is_valid_int():
		_why = ""
		Party.join(code)
	else:
		_why = "A code has six digits"
		_refresh()
		_code.text = code


func _hero() -> String:
	return str(hero_now.call()) if hero_now.is_valid() else ""


func _line(text: String) -> void:
	var made: Label = Label.new()
	made.text = text
	_rows.add_child(made)


func _together() -> void:
	var code: Label = Label.new()
	code.text = Words.say("Room  %s") % Party.room
	code.add_theme_font_size_override("font_size", 34)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(code)
	_button(_rows, "Copy link for friends", func() -> void: DisplayServer.clipboard_set(Party.invitation()))
	_status.text = _who_is_here()
	_rows.add_child(_status)
	if hero_now.is_valid():
		var note: Label = Label.new()
		note.text = "Whoever opened the room leads the way. Quests, finds and levels are each player's own."
		note.add_theme_font_size_override("font_size", 14)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(note)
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


func _button(parent: Node, text: String, action: Callable) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(action)
	parent.add_child(made)
	return made

