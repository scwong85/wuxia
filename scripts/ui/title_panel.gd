class_name TitlePanel
extends Screen
## The first screen: the heroes on this device, a new one, or one brought from elsewhere.

signal chosen(slot: int, hero: HeroRecord)
signal wants_settings(tab: String)
signal wants_film(id: String)

var _slot: int = 0
var _maker: LookPage
var _why: String = ""
var _install: Button
var _update: Button
var _look_again: float = 0.0


func cancel() -> void:
	if _maker != null and _maker.step != "body":
		_maker.turn(-1)
	else:
		show_heroes()


func show_heroes() -> void:
	visible = true
	_maker = null
	full = false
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
			words(card, Words.say("Level %d   ·   %d journeys") % [hero.level(), hero.count])
			for id: String in ([] if hero.opening() else Array(hero.in_hands())):
				words(card, "%s   %s" % [art_name(id), Words.say(Build.TIERS[hero.tier(id)])], 18)
			if Chapters.of(hero) != "":
				words(card, Chapters.title(Chapters.of(hero)), 18, 1.0, PaperTheme.SEAL)
			if hero.inner != "":
				words(card, art_name(hero.inner), 18)
			main_button(card, "Continue", func() -> void: _choose(slot, hero))
			button(card, "Chapters", show_chapters.bind(slot, hero))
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
	button(more, "Opening", func() -> void: wants_film.emit("opening"))
	button(more, "Settings", func() -> void: wants_settings.emit("view"))
	for which: String in Words.LANGUAGES:
		if which != Words.language:
			button(more, Words.LANGUAGES[which], func() -> void:
				Settings.speak(which)
				show_heroes())
	button(more, "Credits", func() -> void: wants_settings.emit("credits"))
	words(rows, Words.say("version %s") % ProjectSettings.get_setting("application/config/version"), 16, 0.6).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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


# --- Chapters: always from their beginning, see Chapters

func show_chapters(slot: int, hero: HeroRecord) -> void:
	clear()
	words(rows, "Which chapter?", 30)
	words(rows, "A chapter always starts from its beginning. To go on where you left off, choose Continue.", 18, 0.85)
	var all: HBoxContainer = row(rows, 14)
	for one: Dictionary in Chapters.all():
		var card: VBoxContainer = slip(all, 0.8)
		words(card, one["seal"], 18, 1.0, PaperTheme.SEAL)
		words(card, one["name"], 28)
		words(card, one["about"], 18, 0.85)
		if Chapters.of(hero) == one["id"]:
			words(card, "You are here now.", 17, 0.7)
		main_button(card, Words.say("Start %s") % Words.say(one["seal"]), _ask_chapter.bind(slot, hero, one["id"]))
	button(rows, "Back", show_heroes)


## Says what stays and what does not, before anything is changed.
func _ask_chapter(slot: int, hero: HeroRecord, id: String) -> void:
	clear()
	words(rows, Words.say("Start %s from the beginning?") % Chapters.title(id), 30)
	var starts: Callable = func(where: int, who: HeroRecord, sect: String) -> void:
		Chapters.begin(id, who, sect)
		Saves.store(where, who)
		_choose(where, who)
	var back: Callable = show_chapters.bind(slot, hero)
	if id == Chapters.PROLOGUE and hero.opening():
		words(rows, "The prologue starts over. Level and silver stay.")
	elif id == Chapters.PROLOGUE:
		var empty: Array = range(1, Saves.SLOTS + 1).filter(Saves.is_free)
		if empty.is_empty():
			words(rows, "The prologue belongs to a new hero, and there is no empty place for one. Take a hero off the list first.")
			button(rows, "Back", back)
			return
		words(rows, Words.say("The prologue belongs to a new hero. One with the name and looks of %s begins it in an empty place, and %s stays as they are.") % [hero.name, hero.name])
		slot = empty[0]
		var twin: HeroRecord = HeroRecord.begin(hero.name, hero.look, "")
		twin.appearance = hero.appearance.duplicate()
		hero = twin
	elif hero.school() == "":
		words(rows, "Without the prologue you choose your sect here.", 19, 0.85)
		LookPage.sects(rows, func(sect: String) -> void: starts.call(slot, hero, sect))
		button(rows, "Back", back)
		return
	else:
		words(rows, Words.say("%s keeps level, arts, silver and bag. What happened in this chapter, and after it, has not happened yet.") % hero.name)
	var both: HBoxContainer = row(rows)
	main_button(both, Words.say("Start %s") % Words.say(Chapters.about(id)["seal"]), starts.bind(slot, hero, ""))
	button(both, "Back", back)


func _ask_removal(slot: int, hero: HeroRecord) -> void:
	clear()
	words(rows, Words.say("Take %s off the list?") % hero.name, 30)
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
	WebApp.lets_type(field, "Paste the hero's text here")
	rows.add_child(field)
	var both: HBoxContainer = row(rows)
	button(both, "Back", show_heroes)
	if not OS.has_feature("web"):  # a browser only pastes into the field itself
		button(both, "Paste", func() -> void: field.text = DisplayServer.clipboard_get())
	button(both, "Bring in", func() -> void: _bring(Saves.read(field.text), slot))


func _make(slot: int) -> void:
	_slot = slot
	_maker = LookPage.new(self)
	_maker.wants_away.connect(show_heroes)
	_maker.is_done.connect(func() -> void:
		var wanted: String = _maker.name.strip_edges()
		var hero: HeroRecord = HeroRecord.begin(wanted if wanted != "" else Words.say("Nameless"), 0, "")
		if _maker.school != "":
			Chapters.begin(Chapters.all()[1]["id"], hero, _maker.school)
		hero.appearance = _maker.look
		hero.look = int(_maker.look["outfit"])  # for friends with an older game
		Saves.store(_slot, hero)
		_choose(_slot, hero))
	_maker.open("body")


## LB and RB turn the pages while a hero is being made.
func turn(by: int) -> void:
	if _maker != null:
		_maker.turn(by)
