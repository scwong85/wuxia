class_name PouchPage
extends RefCounted
## The part of the bag that is counted and not worn: materials, medicine, meals and stones, see Craft.

const KINDS: Dictionary[String, String] = {"remedy": "Medicine", "meal": "Meals", "stone": "Stones", "stuff": "Materials"}
const PLACES: Dictionary[String, String] = {"weapon": "In a weapon", "robe": "In a robe", "shoes": "In shoes", "jade": "In a pendant"}

var _book: Ledger
var _chosen: String = ""


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord, middle: Node, all: Node) -> void:
	var have: Array[String] = Craft.carried(hero)
	if not have.has(_chosen):
		_chosen = ""
	var place: ScrollContainer = Screen.scroller(middle)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	place.add_child(list)
	if have.is_empty():
		Screen.words(list, "The pouch is empty. Enemies, bamboo and herbs by the road fill it, and people sell some things.", 19, 0.75)
	for kind: String in KINDS:
		var these: Array[String] = Craft.carried(hero, kind)
		if these.is_empty():
			continue
		Screen.words(list, KINDS[kind], 17, 0.75)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(grid)
		for id: String in these:
			if _chosen == "":
				_chosen = id
			var box: VBoxContainer = Screen.tile(grid, "Supply_" + id, func() -> void:
				_chosen = id
				_book.refresh(), Vector2(150, 62), PaperTheme.INK if id == _chosen else PaperTheme.LINE)
			var one: Button = Screen.of(box)
			one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if id == _chosen:
				one.set_meta("first", true)
			Screen.words(box, Craft.about(id)["name"], 20 if Craft.quality(id) == 0 else 17)
			Screen.plain(box, "×%d" % hero.pouch[id] + (Words.say("  ready to hand") if hero.remedy == id else ""), 15, 0.8)
	var look: VBoxContainer = Screen.column(all, 0.85, 10)
	if _chosen != "":
		_details(look, hero)


func _details(look: Node, hero: HeroRecord) -> void:
	var about: Dictionary = Craft.about(_chosen)
	var card: VBoxContainer = Screen.slip(look)
	Screen.words(card, KINDS[about["kind"]], 16, 0.75)
	Screen.words(card, about["name"], 27)
	if about["kind"] != "stone":
		Screen.words(card, about["about"], 18)
	elif Craft.quality(_chosen) > 0:
		Screen.words(card, Words.say("Its effect is %d%% stronger.") % roundi(Craft.BETTER * Craft.quality(_chosen) * 100.0), 16, 0.8)
	match about["kind"]:
		"remedy":
			Screen.words(look, Words.say("%d can be taken on one journey. Press %s.") % [Craft.each_journey(), Settings.label("remedy")], 17, 0.8)
			Screen.main_button(look, "Ready to hand" if hero.remedy == _chosen else "Keep ready to hand", func() -> void:
				hero.remedy = _chosen
				_book.changed(), hero.remedy != _chosen)
		"meal":
			if hero.meal != "":
				Screen.words(look, Words.say("You still feel: %s") % Craft.about(hero.meal)["name"], 17, 0.8)
			Screen.main_button(look, "Eat it", func() -> void:
				if Craft.eat(_chosen, hero):
					_book.changed(), hero.meal != _chosen and not _book.game.in_run() and _book.game.may_change())
			if _book.game.in_run():
				Screen.words(look, "Only between two journeys.", 16, 0.75)
		"stone":
			_settings(look, hero)
		"stuff":
			Screen.words(look, "The smith and the tea keeper make things of it.", 17, 0.8)


## A stone does something else in every place. Each says what, and offers what the hero wears there.
func _settings(look: Node, hero: HeroRecord) -> void:
	for slot: String in Loot.SLOTS:
		var card: VBoxContainer = Screen.slip(look)
		var line: HBoxContainer = Screen.row(card, 8)
		KindIcon.put(line, slot, 18.0)
		Screen.words(line, PLACES[slot], 17, 0.8)
		Screen.words(card, Craft.effect(_chosen, slot), 18)
		var pieces: Array[Dictionary] = []
		if slot == "weapon":
			for place: int in 2:
				if not hero.weapon_at(place).is_empty():
					pieces.append(hero.weapon_at(place))
		elif hero.worn.has(slot):
			pieces.append(hero.worn[slot])
		if pieces.is_empty():
			Screen.words(card, "You wear nothing there.", 16, 0.7)
		for item: Dictionary in pieces:
			_setting(card, hero, item)


func _setting(card: Node, hero: HeroRecord, item: Dictionary) -> void:
	var holes: int = Craft.holes(item)
	var there: Array = Craft.stones_in(item)
	Screen.words(card, Loot.title(item) + ("" if holes == 0 else " · " + Words.say("%d of %d stones") % [there.size(), holes]), 16, 1.0, Screen.grade_ink(item))
	if holes == 0:
		Screen.words(card, "Only fine pieces and better have room for a stone.", 16, 0.7)
	elif there.any(func(one: String) -> bool: return Craft.plain(one) == Craft.plain(_chosen)):
		Screen.words(card, "It holds one of this kind already.", 16, 0.7)
	elif there.size() >= holes:
		Screen.words(card, "It is full. Take a stone out on the page of this piece.", 16, 0.7)
	else:
		Screen.main_button(card, "Set it here", func() -> void:
			if Craft.set_stone(_chosen, item, hero):
				_book.changed(), _book.game.may_change()).name = "Set_" + Loot.slot_of(item)
