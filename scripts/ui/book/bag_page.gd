class_name BagPage
extends RefCounted
## The page of the book with the equipment: the hero, everything in the bag by kind and order, and how one thing compares
## with what is worn in its place.

const ORDERS: Dictionary[String, String] = {"new": "Newest", "grade": "Best grade", "tier": "Highest tier", "kind": "Kind"}
const POUCH: String = "pouch"  ## what is counted and not worn
const TILE: Vector2 = Vector2(150, 88)

var kind: String = ""  ## only this place, or "" for all
var order: String = "new"
var hand: int = 0  ## the hand for which a weapon is looked at
var _book: Ledger
var _chosen: Dictionary = {}  ## the item that is looked at
var _look: VBoxContainer
var _asked: bool = false  ## the hand was picked by the player
var _tiles: Dictionary[Button, Dictionary] = {}
var _pouch: PouchPage


func _init(book: Ledger) -> void:
	_book = book
	_pouch = PouchPage.new(book)


static func kind_name(slot: String) -> String:
	return StyleData.gear()["slots"][slot]["name"]


static func kind_of(place: String) -> String:
	return "weapon" if place in Loot.HANDS else place


## Weapons are named by the hand that holds them.
static func place_name(place: String) -> String:
	return ["Weapon, set 1", "Weapon, set 2"][Loot.HANDS.find(place)] if place in Loot.HANDS else kind_name(place)


## Opens with the things for one place of the body.
func look_at_place(place: String) -> void:
	kind = kind_of(place)
	_chosen = _book.game.record.worn.get(place, {})
	hand = maxi(Loot.HANDS.find(place), 0)
	_asked = place in Loot.HANDS


## Where the thing that is looked at is worn or would be.
func _place() -> String:
	return Loot.HANDS[hand] if Loot.slot_of(_chosen) == "weapon" else Loot.slot_of(_chosen)


static func grade_name(item: Dictionary) -> String:
	var grade: Dictionary = StyleData.gear()["grades"][int(item["grade"])]
	return "%s · %d" % [grade["name"], int(item["tier"])]


func show_in(hero: HeroRecord) -> void:
	var all: HBoxContainer = _book.columns(14)
	var stand: HeroStand = HeroStand.of(hero)
	stand.size_flags_stretch_ratio = 0.62
	all.add_child(stand)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_stretch_ratio = 1.45
	middle.add_theme_constant_override("separation", 8)
	all.add_child(middle)
	_filters(middle, hero)
	if kind == POUCH:
		_chosen = {}
		_tiles.clear()
		_pouch.show_in(hero, middle, all)
		return
	var list: Array[Dictionary] = _worn(hero)
	for i: int in Loot.sorted(hero.gear, order, kind):
		list.append(hero.gear[i])
	if list.is_empty():
		Screen.words(middle, "Nothing here yet. Fights on the road bring equipment.", 19, 0.75)
	var place: ScrollContainer = Screen.scroller(middle)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for gap: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(gap, 8)
	place.add_child(grid)
	_tiles.clear()
	if not list.any(func(item: Dictionary) -> bool: return is_same(item, _chosen)):
		_chosen = list[_worn(hero).size() % list.size()] if not list.is_empty() else {}
	for item: Dictionary in list:
		_tile(grid, hero, item)
	_look = Screen.column(all, 0.85, 10)
	_mark()
	_show_chosen()


func _worn(hero: HeroRecord) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for slot: String in Loot.PLACES:
		if hero.worn.has(slot) and (kind == "" or kind == kind_of(slot)):
			made.append(hero.worn[slot])
	return made


func _filters(middle: Node, hero: HeroRecord) -> void:
	var line: HBoxContainer = Screen.row(middle, 6)
	for slot: String in [""] + Array(Loot.SLOTS):
		var many: int = hero.gear.filter(func(item: Dictionary) -> bool: return slot == "" or Loot.slot_of(item) == slot).size()
		var chip: Button = Screen.option(line, "%s %d" % [Words.say("All") if slot == "" else StyleData.gear()["slots"][slot]["name"], many], func() -> void:
			kind = slot
			_book.refresh(), kind == slot)
		chip.name = "Kind_" + slot
		chip.set_meta("tab", true)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pouch: Button = Screen.option(line, "%s %d" % [Words.say("Pouch"), Craft.carried(hero).size()], func() -> void:
		kind = POUCH
		_book.refresh(), kind == POUCH)
	pouch.name = "Kind_pouch"
	pouch.set_meta("tab", true)
	pouch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if kind == POUCH:
		return
	var below: HBoxContainer = Screen.row(middle)
	Screen.words(below, Words.say("In the bag: %d of %d") % [hero.gear.size(), Loot.MOST], 17, 0.75)
	Screen.button(below, Words.say("Sort: %s") % Words.say(ORDERS[order]), next_order).set_meta("tab", true)


func _tile(grid: Node, hero: HeroRecord, item: Dictionary) -> void:
	var slot: String = Loot.slot_of(item)
	var box: VBoxContainer = Screen.tile(grid, "Item", func() -> void:
		var again: bool = is_same(item, _chosen)
		_choose(item)
		if again and Settings.on_pad:
			wear(), TILE, Screen.grade_ink(item))
	var top: HBoxContainer = Screen.row(box, 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	KindIcon.put(top, slot, 18.0)
	Screen.words(top, StyleData.gear()["slots"][slot]["name"], 15, 0.75)
	for place: String in Loot.PLACES:
		if is_same(hero.worn.get(place, {}), item):
			Screen.plain(top, {"weapon": "Set 1", "weapon2": "Set 2"}.get(place, "Worn"), 15, 1.0, PaperTheme.GOOD)
	Screen.plain(box, Loot.name_of(item), 21 if Words.language == "zh" or slot != "weapon" else 16)
	Screen.plain(box, grade_name(item), 15, 1.0, Screen.grade_ink(item))
	var one: Button = Screen.of(box)
	one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	one.focus_entered.connect(_choose.bind(item))
	if is_same(item, _chosen):
		one.set_meta("first", true)
	var around: Panel = Panel.new()
	around.name = "Around"
	around.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line: StyleBoxFlat = PaperTheme.edged(Color.TRANSPARENT, PaperTheme.INK)
	line.set_border_width_all(3)
	around.add_theme_stylebox_override("panel", line)
	around.set_anchors_preset(Control.PRESET_FULL_RECT)
	one.add_child(around)
	_tiles[one] = item


func _choose(item: Dictionary) -> void:
	if not is_same(item, _chosen):
		_chosen = item
		_asked = false
		_mark()
		_show_chosen()


## A dark line around the tile that is looked at.
func _mark() -> void:
	for one: Button in _tiles:
		if is_instance_valid(one):
			(one.get_node("Around") as Control).visible = is_same(_tiles[one], _chosen)


func _show_chosen() -> void:
	for old: Node in _look.get_children():
		_look.remove_child(old)
		old.queue_free()
	if _chosen.is_empty():
		return
	var hero: HeroRecord = _book.game.record
	var slot: String = Loot.slot_of(_chosen)
	if slot == "weapon":
		if is_same(hero.weapon_at(0), _chosen) or is_same(hero.weapon_at(1), _chosen):
			hand = int(is_same(hero.weapon_at(1), _chosen))
		elif not _asked:
			hand = hero.place_for(_chosen)
	var worn: Dictionary = hero.worn.get(_place(), {})
	var is_worn: bool = is_same(worn, _chosen)
	if slot == "weapon" and not is_worn:
		_ask_hand()
	var card: VBoxContainer = Screen.slip(_look)
	Screen.words(card, kind_name(slot), 16, 0.75)
	Screen.words(card, Loot.name_of(_chosen), 27 if Words.language == "zh" else 22)
	Screen.words(card, grade_name(_chosen), 17, 1.0, Screen.grade_ink(_chosen))
	for one: Dictionary in Loot.compare(_chosen, worn if not is_worn else _chosen):
		card.add_child(HSeparator.new())
		var line: HBoxContainer = Screen.row(card, 6)
		Screen.words(line, one["word"], 17)
		Screen.plain(line, one["value"], 18)
		if one["by"] != "":
			Screen.plain(line, Words.say("better %s" if one["good"] > 0 else "worse %s") % one["by"], 16, 1.0, PaperTheme.GOOD if one["good"] > 0 else PaperTheme.BAD)
	_stones(card, hero)
	if not is_worn:
		Screen.words(_look, Words.say("Compared with %s, which you wear.") % Loot.name_of(worn) if not worn.is_empty() else "You wear nothing there yet.", 16, 0.75)
	if slot == "weapon":
		_about_styles(hero, is_worn)
	for line: Array in _feats_lines(hero, _place(), is_worn):
		Screen.words(_look, line[0], 16, 1.0, line[1])
	var both: HBoxContainer = Screen.row(_look, 8)
	Screen.main_button(both, "Take off" if is_worn else "Wear", wear, _book.game.may_change() and (not is_worn or hero.gear.size() < Loot.MOST)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_worn and not Loot.is_simple(_chosen):
		Screen.button(both, Words.say("Sell for %d") % Loot.price(_chosen), sell)
	if not _book.game.may_change():
		Screen.words(_look, "Not in the middle of a fight.", 16, 0.75)


## A weapon can go into either hand.
func _ask_hand() -> void:
	var line: HBoxContainer = Screen.row(_look, 6)
	for place: int in 2:
		var chip: Button = Screen.option(line, ArtsPage.ROLES[place], func() -> void:
			hand = place
			_asked = true
			_show_chosen(), hand == place)
		chip.name = "Hand%d" % place
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Which styles this weapon can be used with, and what becomes of the one in that hand.
func _about_styles(hero: HeroRecord, is_worn: bool) -> void:
	var fitting: Array[String] = hero.styles_for(Loot.family_of(_chosen))
	if fitting.is_empty():
		Screen.words(_look, "You have not learned a style for this kind of weapon yet.", 16, 1.0, PaperTheme.BAD)
	else:
		Screen.words(_look, Words.say("Styles for it: %s") % Words.say(", ").join(PackedStringArray(fitting.map(Screen.art_name))), 16, 0.85)
	var now: String = hero.hand(hand)
	if not is_worn and now != "" and HeroRecord.family_of(now) != Loot.family_of(_chosen):
		Screen.words(_look, Words.say("%s needs another weapon and would be put away.") % Screen.art_name(now), 16, 1.0, PaperTheme.BAD)


## The stones in this piece, and the room that is left.
func _stones(card: Node, hero: HeroRecord) -> void:
	if Craft.holes(_chosen) == 0:
		return
	card.add_child(HSeparator.new())
	for id: String in Craft.stones_in(_chosen):
		var line: HBoxContainer = Screen.row(card, 6)
		Screen.words(line, "%s: %s" % [Craft.about(id)["name"], Craft.effect(id, Loot.slot_of(_chosen))], 16, 1.0, PaperTheme.GOOD)
		Screen.button(line, "Take out", func() -> void:
			Craft.take_stone(id, _chosen, hero)
			_book.changed(), _book.game.may_change())
	var free: int = Craft.holes(_chosen) - Craft.stones_in(_chosen).size()
	if free > 0:
		Screen.words(card, Words.say("Room for %d stones. They lie in the pouch.") % free if free > 1 else "Room for a stone. They lie in the pouch.", 16, 0.75)


## What wearing it would bring or cost of the feats of the attributes: [text, ink].
func _feats_lines(hero: HeroRecord, slot: String, is_worn: bool) -> Array[Array]:
	var place: int = hand if slot in Loot.HANDS else 0
	var before: PackedStringArray = hero.build(place).feats
	var kept: Dictionary[String, Dictionary] = hero.worn
	hero.worn = kept.duplicate()
	if is_worn:
		hero.worn.erase(slot)
	else:
		hero.worn[slot] = _chosen
	var after: PackedStringArray = hero.build(place).feats
	hero.worn = kept
	var made: Array[Array] = []
	for id: String in StyleData.attributes():
		for feat: Dictionary in StyleData.attributes()[id]["feats"]:
			if after.has(feat["id"]) and not before.has(feat["id"]):
				made.append([Words.say("It brings %s: %s") % [feat["name"], feat["about"]], PaperTheme.GOOD])
			elif before.has(feat["id"]) and not after.has(feat["id"]):
				made.append([Words.say("Without it %s is gone." if is_worn else "It costs %s.") % feat["name"], PaperTheme.BAD])
	return made


## Puts on what is looked at, or takes it off.
func wear() -> void:
	var hero: HeroRecord = _book.game.record
	if _chosen.is_empty() or not _book.game.may_change():
		return
	var at: int = _place_in(hero.gear)
	if at >= 0:
		hero.wear(at, hand)
	else:
		hero.take_off(_place())
	_book.changed()


func sell() -> void:
	var hero: HeroRecord = _book.game.record
	var at: int = _place_in(hero.gear)
	if at >= 0:
		hero.sell(at)
		_chosen = {}
		_book.changed()


func _place_in(gear: Array[Dictionary]) -> int:
	for i: int in gear.size():
		if is_same(gear[i], _chosen):
			return i
	return -1


func next_order() -> void:
	order = ORDERS.keys()[(ORDERS.keys().find(order) + 1) % ORDERS.size()]
	_book.refresh()


func next_kind(by: int) -> void:
	var all: Array = [""] + Array(Loot.SLOTS) + [POUCH]
	kind = all[posmod(all.find(kind) + by, all.size())]
	_book.refresh()
