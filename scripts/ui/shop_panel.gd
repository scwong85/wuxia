class_name ShopPanel
extends Screen
## Buying on the left, and on the right what the hero can sell or have worked on, see Shop.

var game: Journey
var person: String = ""
var _side: String = "sell"
var _said: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(journey: Journey) -> void:
	super(Vector2(1180, 660))
	full = true
	game = journey


func open(id: String) -> void:
	person = id
	_said = ""
	_side = "make" if Shop.about(id).has("crafts") else "temper" if Shop.about(id).get("tempers", false) else "sell"
	visible = true
	refresh()


func close() -> void:
	if visible:
		visible = false
		get_viewport().gui_release_focus()


func cancel() -> void:
	close()


func refresh() -> void:
	clear()
	var hero: HeroRecord = game.record
	var shop: Dictionary = Shop.about(person)
	var top: Dictionary[String, String] = {"goods": str(World.person(person)["name"])}
	tab_bar(top, "goods", func(_id: String) -> void: pass, close)
	var both: HBoxContainer = columns(18)
	var left: VBoxContainer = column(both, 1.1, 8)
	var line: HBoxContainer = row(left)
	words(line, "For sale", 22)
	plain(line, Words.say("%d silver") % hero.silver, 22, 1.0, PaperTheme.SEAL)
	if _said != "":
		words(left, _said, 17, 1.0, PaperTheme.GOOD)
	var all: Array[Dictionary] = Shop.stock(person, hero)
	for i: int in all.size():
		_offer(left, hero, all[i], i)
	if all.is_empty():
		words(left, "Nothing for sale here, only good work.", 18, 0.75)
	var right: VBoxContainer = column(both, 1.0, 8)
	var sides: HBoxContainer = row(right, 6)
	if shop.has("crafts"):
		option(sides, "Make", _turn.bind("make"), _side == "make")
	if shop.get("buys", false):
		option(sides, "Sell", _turn.bind("sell"), _side == "sell")
	if shop.get("tempers", false):
		option(sides, "Temper", _turn.bind("temper"), _side == "temper")
	if _side == "make":
		_making(right, hero, shop["crafts"])
	elif _side == "sell":
		_selling(right, hero)
	else:
		_tempering(right, hero)


func _turn(side: String) -> void:
	_side = side
	refresh()


func _offer(left: Node, hero: HeroRecord, one: Dictionary, index: int) -> void:
	var line: HBoxContainer = row(slip(left), 10)
	var about: VBoxContainer = VBoxContainer.new()
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.add_theme_constant_override("separation", 1)
	line.add_child(about)
	match one["what"]:
		"gear":
			words(about, Loot.title(one["item"]), 21, 1.0, grade_ink(one["item"]))
			var worn: Dictionary = hero.weapon_for(hero.place_for(one["item"])) if Loot.slot_of(one["item"]) == "weapon" else hero.worn.get(Loot.slot_of(one["item"]), {})
			words(about, "%s · %s" % [BagPage.kind_name(Loot.slot_of(one["item"])), BagPage.grade_name(one["item"])], 15, 0.75)
			for part: Dictionary in Loot.compare(one["item"], worn):
				var beside: HBoxContainer = row(about, 6)
				words(beside, part["word"], 16)
				plain(beside, part["value"], 16)
				if part["by"] != "":
					plain(beside, Words.say("better %s" if part["good"] > 0 else "worse %s") % part["by"], 15, 1.0, PaperTheme.GOOD if part["good"] > 0 else PaperTheme.BAD)
		"page":
			words(about, Words.say("A page of %s") % art_name(one["art"]), 21)
			words(about, "Opens the next 突破 of an art you know." if not hero.art(one["art"]).is_empty() else Words.say("%d of %d pages to learn it yourself.") % [hero.pages.get(one["art"], 0), HeroRecord.PAGES_TO_LEARN], 16, 0.8)
		"thing":
			words(about, World.thing(one["id"])["name"], 21)
			words(about, World.thing(one["id"])["about"], 16, 0.8)
		"supply":
			words(about, "%s ×%d" % [Craft.about(one["id"])["name"], hero.pouch.get(one["id"], 0)] if hero.pouch.has(one["id"]) else str(Craft.about(one["id"])["name"]), 21)
			words(about, Craft.about(one["id"])["about"], 16, 0.8)
	button(line, "Sold" if one["gone"] else Words.say("Buy for %d") % one["price"], _buy.bind(index), Shop.can_buy(one, hero))


func _buy(index: int) -> void:
	var news: Variant = Shop.buy(person, index, game.record)
	if news == null:
		return
	_said = "It is yours."
	game.traded(news)
	refresh()


func _selling(right: Node, hero: HeroRecord) -> void:
	if hero.gear.all(Loot.is_simple):
		words(right, "Your bag is empty." if hero.gear.is_empty() else "Nothing in your bag can be sold.", 18, 0.75)
		return
	var line: HBoxContainer = row(right, 8)
	words(line, "Everything up to", 17)
	for grade: int in 2:
		var name_of: String = StyleData.gear()["grades"][grade]["name"]
		button(line, name_of, _sell_all.bind(grade), hero.gear.any(func(item: Dictionary) -> bool: return int(item["grade"]) <= grade and not Loot.is_simple(item)))
	for i: int in Loot.sorted(hero.gear, "new"):
		var item: Dictionary = hero.gear[i]
		if Loot.is_simple(item):
			continue
		var here: HBoxContainer = row(slip(right), 8)
		KindIcon.put(here, Loot.slot_of(item), 18.0)
		words(here, "%s · %d" % [Loot.title(item), int(item["tier"])], 18, 1.0, grade_ink(item))
		if Shop.about(person).get("breaks", false):
			button(here, "Take apart", _break_up.bind(i)).tooltip_text = pieces_text(Craft.remains(item))
		button(here, Words.say("Sell for %d") % Loot.price(item), _sell.bind(i))


static func pieces_text(what: Dictionary) -> String:
	return Words.say(", ").join(what.keys().map(func(id: String) -> String: return "%s ×%d" % [Craft.about(id)["name"], int(what[id])]))


func _break_up(index: int) -> void:
	if index < game.record.gear.size():
		_said = Words.say("Left of it: %s") % pieces_text(Craft.break_up(index, game.record))
		game.traded([])
	refresh()


## What this person can make, with what it takes. Missing materials stand in red.
func _making(right: Node, hero: HeroRecord, recipes: Array) -> void:
	var hidden: Array = recipes.filter(func(id: String) -> bool: return not Craft.knows(id, hero))
	for id: String in recipes:
		if hidden.has(id):
			continue
		var one: Dictionary = Craft.recipe(id)
		var gear: bool = str(one["makes"]).begins_with("gear:")
		var line: HBoxContainer = row(slip(right), 10)
		var about: VBoxContainer = VBoxContainer.new()
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.add_theme_constant_override("separation", 1)
		line.add_child(about)
		if gear:
			words(about, BagPage.kind_name(one["makes"].get_slice(":", 1)), 21)
			words(about, "A new piece, better than most that lie on the road.", 16, 0.8)
		else:
			words(about, str(Craft.about(one["makes"])["name"]) + (" ×%d" % int(one["count"]) if int(one["count"]) > 1 else ""), 21)
			if Craft.kind_of(one["makes"]) == "stone":
				for slot: String in Loot.SLOTS:
					words(about, "%s: %s" % [Words.say(PouchPage.PLACES[slot]), Craft.effect(one["makes"], slot)], 15, 0.8)
			else:
				words(about, Craft.about(one["makes"])["about"], 16, 0.8)
		var needs: HFlowContainer = HFlowContainer.new()
		needs.add_theme_constant_override("h_separation", 12)
		about.add_child(needs)
		for need: String in one["needs"]:
			var have: int = hero.pouch.get(need, 0)
			plain(needs, "%s %d/%d" % [Craft.about(need)["name"], have, int(one["needs"][need])], 16, 1.0, PaperTheme.GOOD if have >= int(one["needs"][need]) else PaperTheme.BAD)
		button(line, Words.say("Make for %d") % int(one["silver"]), _make.bind(id), Craft.can_make(id, hero))
	for id: String in Craft.carried(hero, "stone"):
		if recipes.has(Craft.plain(id)) and Craft.quality(id) < Chapters.finest_stone(hero):
			_grinding(right, hero, id)
	if not hidden.is_empty():
		words(right, "Stones are made after a pattern. Bring one of a kind that you have found.", 16, 0.75)


func _grinding(right: Node, hero: HeroRecord, id: String) -> void:
	var line: HBoxContainer = row(slip(right), 10)
	var about: VBoxContainer = VBoxContainer.new()
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(about)
	words(about, Craft.about(id + "+")["name"], 21)
	words(about, "Three alike make a better one.", 16, 0.8)
	var have: int = hero.pouch.get(id, 0)
	plain(about, "%s %d/%d" % [Craft.about(id)["name"], have, Craft.ALIKE], 16, 1.0, PaperTheme.GOOD if have >= Craft.ALIKE else PaperTheme.BAD)
	button(line, Words.say("Grind for %d") % Craft.grind_price(id), func() -> void:
		if Craft.grind(id, game.record):
			_said = Words.say("Made: %s") % Craft.about(id + "+")["name"]
		game.traded([])
		refresh(), Craft.can_grind(id, hero))


func _make(id: String) -> void:
	var made: Dictionary = Craft.make(id, game.record, _rng)
	if made.has("base"):
		_said = Words.say("Made: %s") % Loot.title(made)
	elif not made.is_empty():
		_said = Words.say("Made: %s") % Craft.about(made["supply"])["name"]
	game.traded([])
	refresh()


func _sell(index: int) -> void:
	if index < game.record.gear.size():
		_said = Words.say("+%d silver") % Loot.price(game.record.gear[index])
		game.record.sell(index)
		game.traded([])
	refresh()


func _sell_all(grade: int) -> void:
	_said = Words.say("+%d silver") % Shop.sell_up_to(grade, game.record)
	game.traded([])
	refresh()


func _tempering(right: Node, hero: HeroRecord) -> void:
	words(right, "What you wear can be raised tier by tier, as far as your level lets you use it.", 17, 0.8)
	for slot: String in Loot.PLACES:
		if not hero.worn.has(slot):
			continue
		var item: Dictionary = hero.worn[slot]
		var line: HBoxContainer = row(slip(right), 8)
		KindIcon.put(line, BagPage.kind_of(slot), 18.0)
		words(line, "%s · %d" % [Loot.title(item), int(item["tier"])], 18, 1.0, grade_ink(item))
		var price: int = Shop.temper_price(item, hero)
		button(line, Words.say("Temper for %d") % price if price > 0 else "As good as it gets", _temper.bind(slot), price > 0 and hero.silver >= price)
	if hero.worn.is_empty():
		words(right, "You wear nothing that could be tempered.", 18, 0.75)


func _temper(slot: String) -> void:
	if Shop.temper(game.record.worn[slot], game.record):
		_said = Words.say("%s is one tier higher.") % Loot.title(game.record.worn[slot])
		game.traded([])
	refresh()
