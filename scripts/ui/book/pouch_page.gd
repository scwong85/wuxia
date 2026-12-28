class_name PouchPage
extends RefCounted
## The part of the bag that is counted and not worn: materials, medicine, meals and stones, see Craft.

const KINDS: Dictionary[String, String] = {"remedy": "Medicine", "meal": "Meals", "stone": "Stones", "stuff": "Materials"}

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
			Screen.plain(box, Craft.about(id)["name"], 20)
			Screen.plain(box, "×%d" % hero.pouch[id] + (Words.say("  ready to hand") if hero.remedy == id else ""), 15, 0.8)
	var look: VBoxContainer = Screen.column(all, 0.85, 10)
	if _chosen != "":
		_details(look, hero)


func _details(look: Node, hero: HeroRecord) -> void:
	var about: Dictionary = Craft.about(_chosen)
	var card: VBoxContainer = Screen.slip(look)
	Screen.words(card, KINDS[about["kind"]], 16, 0.75)
	Screen.words(card, about["name"], 27)
	Screen.words(card, about["about"], 18)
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
			if hero.weapon_at(0).is_empty() and hero.weapon_at(1).is_empty():
				Screen.words(look, "Wear a weapon first.", 17, 0.8)
			for place: int in 2:
				var weapon: Dictionary = hero.weapon_at(place)
				if weapon.is_empty():
					continue
				Screen.words(look, Words.say("Your weapon: %s, %d of %d stones") % [Loot.title(weapon), Craft.stones_in(weapon).size(), Craft.holes(weapon)], 17, 0.8)
				Screen.main_button(look, "Set into the weapon", func() -> void:
					if Craft.set_stone(_chosen, weapon, hero):
						_book.changed(), Craft.can_set(_chosen, weapon, hero) and _book.game.may_change())
				if Craft.stones_in(weapon).size() >= Craft.holes(weapon):
					Screen.words(look, "It is full. Take a stone out on the page of the weapon.", 16, 0.75)
		"stuff":
			Screen.words(look, "The smith and the tea keeper make things of it.", 17, 0.8)
