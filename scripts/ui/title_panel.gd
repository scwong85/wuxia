class_name TitlePanel
extends Screen
## The first screen: the heroes on this device, a new one, or one brought from elsewhere.

signal chosen(slot: int, hero: HeroRecord)
signal wants_settings(tab: String)

var _slot: int = 0
var _name: String = ""
var _look: int = 0
var _why: String = ""
var _install: Button
var _update: Button
var _look_again: float = 0.0


func cancel() -> void:
	show_heroes()


func show_heroes() -> void:
	visible = true
	clear()
	words(rows, "武侠", 72, 1.0, PaperTheme.SEAL).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _why != "":
		words(rows, _why, 19, 1.0, PaperTheme.SEAL).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_why = ""
	var all: HBoxContainer = row(rows, 14)
	for slot: int in range(1, Saves.SLOTS + 1):
		var card: VBoxContainer = slip(all, 0.8)
		card.custom_minimum_size.y = 250
		var hero: HeroRecord = Saves.load_slot(slot)
		if hero != null:
			words(card, hero.name if hero.name != "" else "Nameless", 28)
			words(card, "Level %d   ·   %d journeys" % [hero.level(), hero.count])
			for id: String in hero.hands:
				words(card, "%s   %s" % [art_name(id), Build.TIERS[hero.tier(id)]], 18)
			if hero.inner != "":
				words(card, art_name(hero.inner), 18)
			button(card, "Play", func() -> void: _choose(slot, hero))
			button(card, "Take off the list", _ask_removal.bind(slot, hero))
		elif Saves.is_free(slot):
			words(card, "Empty", 28, 0.5)
			button(card, "New hero", _make.bind(slot))
			button(card, "Bring a hero from a file", func() -> void: Saves.take_file(self, _bring.bind(slot)))
			button(card, "Bring a hero as text", _paste.bind(slot))
		else:
			words(card, "This hero comes from a newer version of the game. Reload the page to update.", 18)
	var more: HBoxContainer = row(rows)
	more.alignment = BoxContainer.ALIGNMENT_CENTER
	button(more, "Training ground", func() -> void: Main.open("arena"))
	button(more, "Single fights", func() -> void: Main.open("trial"))
	button(more, "Settings", func() -> void: wants_settings.emit("view"))
	button(more, "Credits", func() -> void: wants_settings.emit("credits"))
	words(rows, "version %s" % ProjectSettings.get_setting("application/config/version"), 16, 0.6).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update = button(more, "Get the new version", WebApp.update)
	_install = button(more, "Install", func() -> void:
		if WebApp.can_install():
			WebApp.install()
		else:
			_why = "Press Share in Safari, then “Add to Home Screen”."
			show_heroes())
	_offer()


## The browser makes its offers whenever it likes.
func _process(delta: float) -> void:
	super(delta)
	_look_again -= delta
	if visible and _look_again <= 0.0:
		_look_again = 1.0
		_offer()


func _offer() -> void:
	if is_instance_valid(_install) and _install.is_inside_tree():
		_install.visible = WebApp.can_install() or WebApp.installs_by_hand()
		_update.visible = WebApp.has_update()
		if not Party.together():
			WebApp.update_unasked()


func _choose(slot: int, hero: HeroRecord) -> void:
	visible = false
	chosen.emit(slot, hero)


func _ask_removal(slot: int, hero: HeroRecord) -> void:
	clear()
	words(rows, "Take %s off the list?" % hero.name, 30)
	words(rows, "The hero's file stays on this device, but only by hand can it be brought back. Save a copy first if you are not sure.")
	var both: HBoxContainer = row(rows)
	button(both, "Keep", show_heroes)
	button(both, "Take off the list", func() -> void:
		Saves.remove(slot)
		show_heroes())


func _bring(hero: HeroRecord, slot: int) -> void:
	if hero == null:
		_why = "That holds no hero this version can read."
	else:
		Saves.store(slot, hero)
	show_heroes()


func _paste(slot: int) -> void:
	clear()
	words(rows, "Paste the hero's text here", 28)
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = Saves.MARK + "…"
	field.max_length = 100000
	rows.add_child(field)
	var both: HBoxContainer = row(rows)
	button(both, "Back", show_heroes)
	if not OS.has_feature("web"):  # a browser only pastes into the field itself
		button(both, "Paste", func() -> void: field.text = DisplayServer.clipboard_get())
	button(both, "Bring in", func() -> void: _bring(Saves.read(field.text), slot))


func _make(slot: int) -> void:
	_slot = slot
	clear()
	words(rows, "A new hero", 32)
	var top: HBoxContainer = row(rows)
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "Name"
	field.text = _name
	field.max_length = 14
	field.custom_minimum_size.x = 260
	field.text_changed.connect(func(text: String) -> void: _name = text)
	top.add_child(field)
	for i: int in Stage.LOOKS.size():
		var pick: Button = button(top, ["Robe and topknot", "Long robe", "Monk"][i], func() -> void:
			_look = i
			_make(_slot))
		pick.modulate.a = 1.0 if _look == i else 0.55
	button(top, "Back", show_heroes)
	words(rows, "拜师: choose your first school. It teaches you its 内功 and a weapon. Others can follow, but never two rivals.")
	for id: String in StyleData.schools():
		var school: Dictionary = StyleData.schools()[id]
		var line: HBoxContainer = row(slip(rows, 0.7))
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		words(text, "%s  %s" % [school["name"], school["english"]], 23, 1.0, Color(str(school["ink"])))
		words(text, school["about"], 18)
		words(text, "%s   ·   %s%s" % [art_name(school["inner"]), art_name(school["styles"][0]),
			"   ·   rival: " + str(StyleData.schools()[school["rival"]]["name"]) if school["rival"] != "" else ""], 17, 0.75)
		button(line, "Join", func() -> void:
			var hero: HeroRecord = HeroRecord.begin(_name.strip_edges() if _name.strip_edges() != "" else "无名", _look, id)
			Saves.store(_slot, hero)
			_choose(_slot, hero))
