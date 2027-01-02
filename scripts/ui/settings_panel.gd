class_name SettingsPanel
extends Screen
## Display, sound, controls and credits. It lies over whatever is open and gives that back when it closes.

const TABS: Dictionary[String, String] = {"game": "Game", "view": "Display and sound", "controls": "Controls", "touch": "Touch", "credits": "Credits"}

var tab: String = "game"
var _stage: Stage
var _under: Array[Screen] = []
var _waits_for: String = ""  ## the action that gets the next press
var _for_pad: bool = false
var _hint: String = ""


func _init(stage: Stage) -> void:
	super(Vector2(1010, 610))
	_stage = stage


func open(which: String = tab) -> void:
	tab = which
	if not visible:
		_under.clear()
		for one: Node in get_tree().get_nodes_in_group("screens"):
			if one != self and (one as Screen).visible:
				_under.append(one)
				(one as Screen).visible = false
		move_to_front()
	visible = true
	refresh()


func close() -> void:
	_waits_for = ""
	visible = false
	get_viewport().gui_release_focus()
	for one: Screen in _under:
		if is_instance_valid(one):
			one.visible = true
	_under.clear()


func cancel() -> void:
	close()


func turn(by: int) -> void:
	open(TABS.keys()[posmod(TABS.keys().find(tab) + by, TABS.size())])


## The next press becomes the button of an action.
func waits() -> bool:
	return visible and _waits_for != ""


func refresh() -> void:
	clear()
	tab_bar(TABS, tab, open, close)
	match tab:
		"game":
			_game()
		"view":
			_view()
		"controls":
			_controls()
		"touch":
			_touch()
		"credits":
			_credits()


## A line with a few possible values; the present one stands out.
func _choice(title: String, key: String, usual: Variant, values: Dictionary, about: String = "") -> void:
	var line: HBoxContainer = row(slip(rows, 0.7), 8)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	words(text, title, 21)
	if about != "":
		words(text, about, 16, 0.75)
	for name_of_it: String in values:
		option(line, name_of_it, func() -> void:
			Settings.change(key, values[name_of_it])
			refresh(), Settings.kept(key, usual) == values[name_of_it])


## Where to go from here.
func _game() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = 460
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 8)
	rows.add_child(column)
	main_button(column, "Go on", close)
	button(column, "Play together", func() -> void:
		close()
		_stage.hud.party.show())
	_stage.fill_pause(column)
	if _stage.leaving() != "":
		words(column, _stage.leaving(), 18, 0.75)
	button(column, "Main menu", _go.bind("journey"))
	button(column, "Training ground", _go.bind("arena"))
	button(column, "Single fights", _go.bind("trial"))
	if OS.has_feature("pc"):
		button(column, "Leave the game", func() -> void:
			_stage.put_away()
			get_tree().quit())


func _go(where: String) -> void:
	_stage.put_away()
	Main.open(where)


func _view() -> void:
	var tongue: HBoxContainer = row(slip(rows, 0.7), 8)
	words(tongue, "Language", 21)
	for which: String in Words.LANGUAGES:
		option(tongue, Words.LANGUAGES[which], func() -> void:
			Settings.speak(which)
			refresh(), Words.language == which)
	if OS.has_feature("pc"):
		_choice("Full screen", "fullscreen", false, {"On": true, "Off": false})
		_choice("V-sync", "vsync", true, {"On": true, "Off": false}, "Off reacts a little sooner, but the picture may tear.")
		_choice("Frames per second, at most", "max_fps", 0, {"60": 60, "120": 120, "144": 144, "No limit": 0})
	elif OS.has_feature("web"):
		var line: HBoxContainer = row(slip(rows, 0.7))
		words(line, "Full screen", 21)
		button(line, "Change", func() -> void: Settings.show_fullscreen(not Settings.is_fullscreen()))
	_choice("Detail", "detail", "auto", {"Automatic": "auto", "Full": "high", "Low": "low"},
		"Low draws a coarser picture with fewer plants and drops. Automatic uses it on phones. Plants change with the next place.")
	_choice("Text and buttons", "text", 0.0, {"Automatic": 0.0, "Normal": 1.0, "Large": 1.3, "Very large": 1.6})
	_choice("Sound", "volume", 0.8, {"Off": 0.0, "Quiet": 0.4, "Normal": 0.8, "Loud": 1.0})
	_choice("Music", "music", 0.7, {"Off": 0.0, "Quiet": 0.35, "Normal": 0.7, "Loud": 1.0})
	_choice("Quests on the screen", "quest_list", true, {"On": true, "Off": false})
	_choice("Small map", "small_map", true, {"On": true, "Off": false})
	_choice("Faces beside captions", "caption_faces", true, {"On": true, "Off": false})
	_choice("Pause when a blow lands", "hit_pause", 1.0, {"None": 0.0, "Soft": 1.0, "Strong": 1.8})


func _controls() -> void:
	words(rows, "Press a button here, then the key that it should be. If another action had that key, the two change places." if _hint == "" else _hint, 18, 1.0, PaperTheme.INK if _hint == "" else PaperTheme.SEAL)
	_hint = ""
	var grid: GridContainer = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	rows.add_child(grid)
	for title: String in ["Action", "Keyboard, mouse", "Controller", "Action", "Keyboard, mouse", "Controller"]:
		words(grid, title, 16, 0.7)
	for action: String in Settings.NAMES:
		words(grid, Settings.NAMES[action], 19)
		_binding(grid, action, false)
		if Settings.pad.has(action):
			_binding(grid, action, true)
		else:
			words(grid, Settings.pad_name(action) if action == "ultimate" else "left stick", 17, 0.6)
	button(rows, "Back to the usual controls", func() -> void:
		Settings.reset_controls()
		refresh())
	words(rows, "Always the same: C the hero's book (Start), and next to somebody or something C speaks, picks up or enters (A). P play together, O settings and main menu (Back), Esc close. In panels A chooses, B goes back, LB and RB turn the pages.", 17, 0.75)


func _binding(parent: Node, action: String, with_pad: bool) -> void:
	var waits: bool = _waits_for == action and _for_pad == with_pad
	button(parent, "press now…" if waits else (Settings.pad_name(action) if with_pad else Settings.key_name(action)), func() -> void:
		_waits_for = action
		_for_pad = with_pad
		refresh()).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _input(event: InputEvent) -> void:
	if not visible or _waits_for == "" or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.physical_keycode == KEY_ESCAPE:
		_waits_for = ""
	elif _for_pad and event is InputEventJoypadButton:
		if not Settings.bind_pad(_waits_for, (event as InputEventJoypadButton).button_index):
			_hint = "That button is needed for something else."
		_waits_for = ""
	elif not _for_pad and (key != null or event is InputEventMouseButton):
		if not Settings.bind_key(_waits_for, Settings.code_of(event)):
			_hint = "That key is needed for something else."
		_waits_for = ""
	else:
		return
	get_viewport().set_input_as_handled()
	refresh.call_deferred()


func _touch() -> void:
	_choice("Buttons on the screen", "touch", "auto", {"Automatic": "auto", "Always": "on", "Never": "off"}, "Automatic shows them as soon as a finger touches the screen, and hides them when a key is pressed.")
	_choice("Size", "touch_size", 1.0, {"Small": 0.85, "Normal": 1.0, "Large": 1.15})
	_choice("Stick", "touch_swap", false, {"Left": false, "Right": true})
	words(rows, "Run with the stick. 攻 attacks, 强 is your strong attack, 绝 the ultimate, 闪 dashes, and 换 changes the weapon.", 18)
	words(rows, "轻功: hold 轻, draw your finger to where you want to land, and let go. Against a wall, just hold it.", 18)


func _credits() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))
	words(rows, Words.say("Wuxia %s") % ProjectSettings.get_setting("application/config/version"), 26)
	for one: Dictionary in all["entries"]:
		var card: VBoxContainer = slip(rows, 0.7)
		words(card, one["what"], 20)
		words(card, "%s   ·   %s" % [Words.say(one["by"]), Words.say(one["licence"])], 17, 0.8)
		for file: String in one.get("texts", []):
			button(card, Words.say("Read %s") % file.get_file(), _read.bind(file))
	button(rows, "Read the licences of the Godot Engine", _read.bind(""))


func _read(file: String) -> void:
	clear()
	button(rows, "Back", refresh)
	var text: String = FileAccess.get_file_as_string(file)
	if file == "":
		text = Engine.get_license_text()
		for part: Dictionary in Engine.get_copyright_info():
			text += "\n\n" + str(part["name"])
			for piece: Dictionary in part["parts"]:
				text += "\n%s\nLicence: %s" % ["\n".join(PackedStringArray(piece["copyright"])), piece["license"]]
		for name_of_it: String in Engine.get_license_info():
			text += "\n\n%s\n%s" % [name_of_it, Engine.get_license_info()[name_of_it]]
	var body: TextEdit = TextEdit.new()  # draws only the lines in sight
	body.text = text
	body.editable = false
	body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.custom_minimum_size.y = 520
	body.add_theme_font_size_override("font_size", 15)
	rows.add_child(body)
