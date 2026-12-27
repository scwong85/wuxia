class_name TuningPanel
extends PanelContainer
## Changes the numbers of a move while the game runs. On a PC, run from the project folder, it saves them back
## to data/styles; a browser cannot write there, so it copies the file's new text instead.

## [label, path into the move, least, most, step]
const FIELDS: Array[Array] = [
	["Animation speed", ["clipSpeed"], 0.2, 2.5, 0.05], ["Animation starts at", ["clipFromMs"], 0, 600, 5],
	["Length", ["lengthMs"], 200, 2000, 10], ["Dodge from", ["dodgeFromMs"], 0, 1500, 5], ["Cancel from", ["cancelFromMs"], 0, 1500, 5],
	["Hit-stop", ["hitStopMs"], 0, 250, 5], ["Damage", ["damage"], 0, 6, 0.05], ["Posture", ["posture"], 0, 100, 1],
	["Knockback", ["knockback"], 0, 6, 0.1], ["Dash", ["dash", "metres"], 0, 6, 0.1],
]

var _hero: Fighter
var _pick: OptionButton
var _rows: VBoxContainer
var _note: Label
var _undo: Dictionary[String, Dictionary] = {}
var _style: String = ""


func _init(hero: Fighter) -> void:
	_hero = hero
	visible = false
	add_to_group("menus")


func _ready() -> void:
	theme = PaperTheme.make(16)
	position = Vector2(16, 80)
	var column: VBoxContainer = VBoxContainer.new()
	add_child(column)
	_pick = OptionButton.new()
	_pick.focus_mode = Control.FOCUS_NONE
	_pick.item_selected.connect(func(_i: int) -> void: _show_move())
	column.add_child(_pick)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 0)
	column.add_child(_rows)
	var buttons: HBoxContainer = HBoxContainer.new()
	column.add_child(buttons)
	for one: Array in [["Save" if StyleData.can_save() else "Copy JSON", save], ["Undo changes", undo]]:
		var button: Button = Button.new()
		button.text = one[0]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(one[1])
		buttons.add_child(button)
	_note = Label.new()
	column.add_child(_note)
	visibility_changed.connect(_refresh)


func cancel() -> void:
	visible = false


func _process(_delta: float) -> void:
	if visible and _style != str(_hero.style()["id"]):
		_refresh()


func _refresh() -> void:
	var style: Dictionary = _hero.style()
	_style = style["id"]
	if not _undo.has(_style):
		_undo[_style] = style.duplicate(true)
	_pick.clear()
	for id: String in style["moves"]:
		_pick.add_item(style["moves"][id]["name"])
		_pick.set_item_metadata(-1, id)
	_show_move()


func move() -> Dictionary:
	return _hero.style()["moves"][_pick.get_item_metadata(_pick.selected)]


func select(id: String) -> void:
	for i: int in _pick.item_count:
		if _pick.get_item_metadata(i) == id:
			_pick.select(i)
	_show_move()


func _show_move() -> void:
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var fields: Array[Array] = FIELDS.duplicate()
	for size: String in move()["shape"]:
		if size != "type":
			fields.append([Words.say("Reach: %s") % size, ["shape", size], 0, 360 if size == "degrees" else 8, 5 if size == "degrees" else 0.05])
	for i: int in move()["hitWindowsMs"].size():
		fields.append([Words.say("Hit %d opens") % (i + 1), ["hitWindowsMs", i, 0], 0, move()["lengthMs"], 1])
		fields.append([Words.say("Hit %d closes") % (i + 1), ["hitWindowsMs", i, 1], 0, move()["lengthMs"], 1])
	for field: Array in fields.slice(0, 22):
		_slider(field)
	_note.text = ""


func _slider(field: Array) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var words: Label = Label.new()
	words.text = field[0]
	words.custom_minimum_size.x = 150
	var slider: HSlider = HSlider.new()
	slider.name = "_".join((field[1] as Array).map(str))
	slider.min_value = field[2]
	slider.max_value = field[3]
	slider.step = field[4]
	slider.custom_minimum_size.x = 170
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	var value: Label = Label.new()
	value.custom_minimum_size.x = 48
	slider.set_value_no_signal(_read(field[1]))
	value.text = JsonText.number(slider.value)
	slider.value_changed.connect(func(changed: float) -> void:
		write(field[1], changed)
		value.text = JsonText.number(changed))
	for piece: Control in [words, slider, value]:
		row.add_child(piece)
	_rows.add_child(row)


func _read(path: Array) -> float:
	if path == ["hitStopMs"]:
		return StyleData.hit_stop(move(), _hero.family())
	var at: Variant = move()
	for part: Variant in path:
		at = at[part]
	return float(at)


func write(path: Array, value: float) -> void:
	var at: Variant = move()
	for part: Variant in path.slice(0, -1):
		at = at[part]
	at[path[-1]] = value
	var wrong: PackedStringArray = DataCheck.style(_style, _hero.style())
	_note.text = wrong[0] if not wrong.is_empty() else ""


func save() -> void:
	var wrong: PackedStringArray = DataCheck.style(_style, _hero.style())
	if not wrong.is_empty():
		_note.text = Words.say("Not saved. %s") % wrong[0]
	elif StyleData.can_save():
		_note.text = Words.say("Saved data/styles/%s.json") % _style if StyleData.save(_style) else "The file could not be written"
	else:
		DisplayServer.clipboard_set(JsonText.write(_hero.style()))
		_note.text = Words.say("Copied. Paste it over data/styles/%s.json") % _style


func undo() -> void:
	var before: Dictionary = _undo[_style].duplicate(true)
	var style: Dictionary = _hero.style()
	for id: String in before["moves"]:
		style["moves"][id].clear()
		style["moves"][id].merge(before["moves"][id])
	_show_move()
