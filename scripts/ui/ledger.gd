class_name Ledger
extends Screen
## The hero's own book: the hero, their arts, the bag, the schools and the journeys. It fills the window.
## A red number on a tab says that something waits there.

const TABS: Dictionary[String, String] = {"self": "人物 Hero", "arts": "武学 Arts", "gear": "行囊 Bag", "schools": "门派 Sect", "quests": "任务 Quests", "way": "出行 Travel"}

var tab: String = "self"
var arts: ArtsPage
var bag: BagPage
var school: SchoolPage
var quests: QuestPage  ## kept, because its buttons call it
var game: Journey
var world: bool = false  ## in a zone, the map of the world is open instead of that of the zone
var elsewhere: bool = false  ## the map of the places that no road joins to these
var _map: bool = false  ## the page of the world is open
var _straight: bool = false  ## the map was opened by its own button, so going back closes it
var _looks: LookPage  ## the page where the hero's look is changed
var _spends: bool = false  ## the page of the points is open
var _draft: Dictionary[String, int] = {}  ## the points on the page, before they are confirmed


func _init(journey: Journey) -> void:
	super(Vector2(1140, 545))
	full = true
	game = journey
	arts = ArtsPage.new(self)
	bag = BagPage.new(self)
	school = SchoolPage.new(self)
	quests = QuestPage.new(self)
	# Nothing of the world is seen behind the book, so it need not be drawn.
	visibility_changed.connect(func() -> void:
		if is_inside_tree():
			get_viewport().disable_3d = visible)
	tree_exiting.connect(func() -> void: get_viewport().disable_3d = false)


## `which` may also be "points", the page where attribute points are spent, or "map", the world.
func open(which: String = tab) -> void:
	_looks = null
	_spends = which == "points"
	_map = which == "map"
	_straight = _map and not visible
	world = false
	elsewhere = false
	tab = "self" if _spends else "way" if _map else which
	arts.leave()
	if game.record != null:
		_draft = game.record.points.duplicate()
	visible = true
	refresh()


## Whether it is open at the map of the world.
func shows_map() -> bool:
	return visible and _map


func close() -> void:
	visible = false
	get_viewport().gui_release_focus()


func cancel() -> void:
	if _looks != null:
		open("self")
	elif tab == "arts" and arts.back():
		refresh()
	elif _spends:
		open("self")
	elif _map and not _straight:
		open("way")
	else:
		close()


func turn(by: int) -> void:
	if _looks != null:
		_looks.turn(by)
		return
	open(TABS.keys()[posmod(TABS.keys().find(tab) + by, TABS.size())])


# --- More buttons of a controller: X, Y and the two triggers

func press_x() -> void:
	if _looks != null:
		return
	if tab == "self" and not _spends:
		open("points")
	elif tab == "gear":
		bag.sell()
	elif tab == "quests":
		quests.turn_to(not QuestPage.on_notes)


func press_y() -> void:
	if tab == "gear":
		bag.next_order()


func press_trigger(by: int) -> void:
	if tab == "gear":
		bag.next_kind(by)


func hints() -> PackedStringArray:
	if _looks != null:
		return []
	if tab == "self" and not _spends:
		return ["X attribute points"]
	if tab == "gear" and bag.kind == BagPage.POUCH:
		return ["LT RT kind"]
	if tab == "quests":
		return ["X quests" if QuestPage.on_notes else "X notes"]
	return ["X sell", "Y sort", "LT RT kind"] if tab == "gear" else PackedStringArray()


# --- The page

func refresh() -> void:
	clear()
	var hero: HeroRecord = game.record
	var marks: Dictionary[String, int] = {}
	if hero != null:
		marks = {"self": hero.points_left(), "arts": hero.arts_calling()}
	tab_bar(TABS, tab, open, close, marks)
	if hero == null:
		return
	match tab:
		"self":
			if _spends:
				_points_page(hero)
			else:
				_hero(hero)
		"arts":
			arts.show_in(hero)
		"gear":
			bag.show_in(hero)
		"schools":
			school.show_in(hero)
		"quests":
			quests.show_in(hero)
		"way":
			if _map:
				MapPage.new(self).show_in(hero)
			else:
				_way(hero)


## The record has changed: the hero in the world follows, and it is saved.
func changed() -> void:
	game.wear_record()
	game.save()
	refresh()


# --- The hero

func _hero(hero: HeroRecord) -> void:
	var both: HBoxContainer = columns()
	var left: Control = Control.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.95
	both.add_child(left)
	var stand: HeroStand = HeroStand.of(hero)
	stand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left.add_child(stand)
	var who: VBoxContainer = VBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_theme_constant_override("separation", 0)
	left.add_child(who)
	plain(who, hero.name, 28)
	plain(who, Words.say("Level %d   ·   %d silver") % [hero.level(), hero.silver], 17, 0.75)
	for id: String in hero.schools:
		if hero.is_member(id):
			plain(who, StyleData.schools()[id]["name"], 17, 0.9, Color(str(StyleData.schools()[id]["ink"])))
	for slot: String in Loot.PLACES:
		_place(left, hero, slot)
	var change: Button = button(left, "Change look", _change_look.bind(hero), game.may_change())
	change.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	var side: VBoxContainer = column(both, 1.05, 12)
	_points_block(side, hero)
	var fights: VBoxContainer = slip(side)
	words(fights, "Fighting with", 20)
	var hands: PackedStringArray = PackedStringArray() if hero.unarmed() else hero.hands if hero.lent.is_empty() else hero.lent
	for place: int in 3:
		var id: String = hero.inner if place == 2 else hands[place] if place < hands.size() else ""
		_fights_with(fights, hero, ["Set 1", "Set 2", "内功"][place], id)
	var level: VBoxContainer = slip(side)
	var line: HBoxContainer = row(level)
	words(line, Words.say("Level %d") % hero.level(), 20)
	plain(line, Words.say("%d health") % roundi(hero.life()), 17, 0.75)
	plain(line, Words.say("%d of %d to level %d") % [int(hero.xp - HeroRecord.xp_for(hero.level())), int(HeroRecord.xp_for(hero.level() + 1) - HeroRecord.xp_for(hero.level())), hero.level() + 1] if hero.level() < HeroRecord.TOP_LEVEL else "the highest", 17, 0.75)
	bar(level, hero.level_share(), PaperTheme.INK)


func _change_look(hero: HeroRecord) -> void:
	_looks = LookPage.new(self)
	_looks.fresh = false
	_looks.look = hero.appearance.duplicate()
	_looks.shown = Appearance.shown(hero.worn, hero.weapon_for(hero.place_of(0)))
	_looks.wants_away.connect(open.bind("self"))
	_looks.is_done.connect(func() -> void:
		hero.appearance = _looks.look
		_looks = null
		changed())
	_looks.open("body")


## A place for equipment, beside the part of the body where it is worn.
func _place(around: Control, hero: HeroRecord, slot: String) -> void:
	var item: Dictionary = hero.worn.get(slot, {})
	var box: VBoxContainer = tile(around, "Slot_" + slot, func() -> void:
		bag.look_at_place(slot)
		open("gear"), Vector2(152, 82), grade_ink(item) if not item.is_empty() else PaperTheme.LINE)
	var top: HBoxContainer = row(box, 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	KindIcon.put(top, BagPage.kind_of(slot), 17.0)
	words(top, BagPage.place_name(slot), 15, 0.75)
	if item.is_empty():
		var shared: Dictionary = hero.weapon_for(Loot.HANDS.find(slot)) if slot in Loot.HANDS else {}
		plain(box, "nothing" if shared.is_empty() else Loot.name_of(shared), 18 if Words.language == "zh" or shared.is_empty() else 17, 0.5)
		if not shared.is_empty():
			plain(box, "shared", 15, 0.6)
	else:
		plain(box, Loot.name_of(item), 20 if Words.language == "zh" else 17)
		plain(box, BagPage.grade_name(item), 15, 1.0, grade_ink(item))
	var at: Vector2 = {"weapon": Vector2(0, 0.36), "weapon2": Vector2(0, 0.58), "robe": Vector2(1, 0.12), "jade": Vector2(1, 0.45), "shoes": Vector2(1, 0.80)}[slot]
	var one: Button = of(box)
	one.anchor_left = at.x
	one.anchor_right = at.x
	one.anchor_top = at.y
	one.anchor_bottom = at.y
	one.offset_left = -152 * at.x
	one.offset_right = 152 * (1.0 - at.x)
	one.offset_top = 0
	one.offset_bottom = 82


func _points_block(side: Node, hero: HeroRecord) -> void:
	var left: int = hero.points_left()
	if left <= 0:
		var calm: HBoxContainer = row(slip(side))
		words(calm, "All attribute points are spent." if hero.level() > 1 else "The next level brings attribute points.", 17, 0.75)
		button(calm, "Attributes", open.bind("points"))
		return
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", PaperTheme.edged(PaperTheme.SEAL, PaperTheme.SEAL))
	side.add_child(card)
	var line: HBoxContainer = row(card, 16)
	plain(line, " %d" % left, 46, 1.0, PaperTheme.PAPER)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	line.add_child(text)
	words(text, "Attribute points to spend" if left > 1 else "Attribute point to spend", 22, 1.0, PaperTheme.PAPER)
	words(text, "Make your hero stronger now.", 17, 0.9, PaperTheme.PAPER)
	var go: Button = button(line, "Spend points", open.bind("points"))
	go.custom_minimum_size = Vector2(150, 52)
	go.set_meta("first", true)


func _fights_with(card: Node, hero: HeroRecord, role: String, id: String) -> void:
	var box: VBoxContainer = tile(card, "Art_" + role, open.bind("arts"), Vector2(0, 62), Color(str(StyleData.inner(id)["ink"])) if StyleData.inners().has(id) else PaperTheme.INK if id != "" else PaperTheme.LINE)
	var line: HBoxContainer = row(box)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plain(line, role, 16, 0.7).custom_minimum_size.x = 100
	if id == "":
		words(line, "empty", 19, 0.5)
		return
	words(line, art_name(id), 21)
	if hero.calls(id):
		plain(line, "waits for you", 16, 1.0, PaperTheme.SEAL)
	if hero.lent.has(id):
		plain(line, "borrowed", 18, 0.85)
		return
	plain(line, Mastery.name_of(hero.level_in(id)), 18, 0.85)


# --- Journey

func _way(hero: HeroRecord) -> void:
	var top: HBoxContainer = row(rows, 12)
	button(top, "Map", open.bind("map"))
	var leads: String = hero.story.leading()
	words(top, "%s: %s" % [World.task(leads)["name"], hero.story.step_text(leads)] if leads != "" else "Paths lead from place to place: look for the signs at the edge of the village.", 18, 0.85)
	if game.in_run():
		words(rows, Words.say("On the road: %s") % game.status(), 24)
		words(rows, "What you have found stays yours, even when you turn back.")
		if not game.epiphanies.is_empty():
			words(rows, "顿悟, until this journey ends:", 22, 1.0, PaperTheme.SEAL)
			var both: HBoxContainer = row(rows, 12)
			for side: int in 2:
				var list: VBoxContainer = VBoxContainer.new()
				list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				both.add_child(list)
				for i: int in range(side, game.epiphanies.size(), 2):
					var about: Dictionary = Epiphanies.about(game.epiphanies[i])
					var card: VBoxContainer = slip(list, 0.7)
					words(card, "%s · %s" % [Words.say(Journey.PARTS[about["part"]]), about["name"]], 20)
					words(card, about["about"], 17, 0.85)
		button(rows, "Turn back", func() -> void:
			close()
			game.go_home(), game.shared.keeps())
		return
	if hero.opening():
		words(rows, "The Spring Trial is today. The road can wait.", 22)
		return
	if not game.shared.keeps():
		words(rows, "Whoever opened the room chooses the journey.", 22)
		return
	if hero.count == 0:
		words(rows, "The village is peaceful. Your enemies wait on the road: press the dark 1 to set out.", 21, 1.0, PaperTheme.SEAL)
	var there: VBoxContainer = slip(rows, 0.7)
	words(there, "Open land with many enemies and no story yet. Every new start of the game lays it out differently.", 18)
	var lands: HBoxContainer = HBoxContainer.new()
	there.add_child(lands)
	for id: String in StyleData.world()["areas"]:
		if World.is_zone(id) and game.area() != id and not World.area(id).get("inside", false):
			button(lands, World.area(id)["name"], func() -> void:
				close()
				game.walk_to(id), not game.in_fight())
	for id: String in StyleData.dungeons():
		var about: Dictionary = StyleData.dungeons()[id]
		if about.has("school"):
			continue  # on the page of the schools
		var card: VBoxContainer = slip(rows, 0.7)
		words(card, str(about["name"]), 26)
		words(card, about["about"], 18)
		var won: int = hero.runs.get(id, 0)
		if about.has("needs") and hero.runs.get(about["needs"], 0) < 1:
			words(card, Words.say("First reach the end of %s.") % StyleData.dungeons()[about["needs"]]["name"], 18, 1.0, PaperTheme.SEAL)
			continue
		var tiers: HBoxContainer = row(card, 8)
		plain(tiers, "Set out at difficulty")
		for tier: int in range(1, 6):
			tier_button(tiers, tier, won, func() -> void:
				close()
				game.set_out(id, tier), not game.in_fight())


## Starts a journey or a trial. The next one to win is dark.
static func tier_button(parent: Node, tier: int, won: int, action: Callable, open_now: bool = true) -> void:
	var go: Button = button(parent, "%d%s" % [tier, " 胜" if tier <= won else ""], action, open_now and tier <= won + 1)
	go.custom_minimum_size = Vector2(76, 48)
	if tier == won + 1 and open_now:
		PaperTheme.main(go)


# --- Attributes

func _points_page(hero: HeroRecord) -> void:
	var left: int = Attributes.earned(hero.level()) - Attributes.spent(_draft)
	var free: bool = game.may_change()
	var top: HBoxContainer = row(rows, 8)
	button(top, "Back", cancel)
	words(top, Words.say("%d points to spend. Every level brings %d; one attribute takes at most %d.") % [left, Attributes.EACH_LEVEL, Attributes.MOST], 19, 1.0, PaperTheme.SEAL if left > 0 else PaperTheme.INK)
	button(top, "Suggested", func() -> void:
		_draft = Attributes.suggest(hero.level(), hero.in_hands())
		refresh(), free and hero.level() > 1)
	button(top, "All back", func() -> void:
		_draft = {}
		refresh(), free and not _draft.is_empty())
	var keep: Button = button(top, "Confirm", func() -> void:
		hero.spread(_draft)
		changed()
		game.did("points"), free and not _same(_draft, hero.points))
	if not keep.disabled:
		PaperTheme.main(keep)
	if not free:
		words(rows, "Not in the middle of a fight.", 18, 0.75)
	var both: HBoxContainer = row(rows, 18)
	var list: VBoxContainer = VBoxContainer.new()
	list.custom_minimum_size.x = 790
	list.add_theme_constant_override("separation", 6)
	both.add_child(list)
	for id: String in Attributes.ids():
		_attribute(list, id, left, free)
	_compare(both, hero)


func _attribute(list: Node, id: String, left: int, free: bool) -> void:
	var about: Dictionary = StyleData.attributes()[id]
	var line: HBoxContainer = row(slip(list, 0.7), 6)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	var now: int = _draft.get(id, 0)
	var top: HBoxContainer = row(texts, 12)
	plain(top, str(about["name"]), 21)
	var worn: int = game.record.attributes().get(id, 0) - int(game.record.points.get(id, 0))
	if worn > 0:
		plain(top, Words.say("%+d worn") % worn, 16, 1.0, PaperTheme.GOOD)
	_feats(top, about["feats"], now + worn)
	words(texts, about["about"], 16, 0.75)
	var next: Dictionary = about["feats"][mini(Attributes.reached(now + worn), 2)]
	words(texts, "%s: %s" % [next["name"], next["about"]], 16, 0.75, PaperTheme.SEAL)
	for step: int in [-5, -1, 0, 1, 5]:
		if step == 0:
			var number: Label = words(line, str(now), 25)
			number.custom_minimum_size.x = 38
			number.size_flags_horizontal = Control.SIZE_FILL
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var by: int = maxi(step, -now) if step < 0 else mini(step, mini(left, Attributes.MOST - now))
		button(line, "%+d" % step, func() -> void:
			_draft[id] = now + by
			if _draft[id] == 0:
				_draft.erase(id)
			refresh(), free and by != 0).custom_minimum_size.x = 48


## The three things that an attribute brings on the way: those that are there in red.
func _feats(line: Node, feats: Array, now: int) -> void:
	for i: int in feats.size():
		var there: bool = now >= Attributes.FEATS_AT[i]
		var one: Label = plain(line, "%s %d" % [feats[i]["name"], Attributes.FEATS_AT[i]], 16, 1.0 if there else 0.55, PaperTheme.SEAL if there else PaperTheme.INK)
		one.tooltip_text = feats[i]["about"]


## What the hero can do now, and what the points on the page would make of it.
func _compare(parent: Node, hero: HeroRecord) -> void:
	var kept: Dictionary[String, int] = hero.points
	var before: Array[Array] = Attributes.sheet(hero.build(), hero.in_hands())
	hero.points = _draft
	var after: Array[Array] = Attributes.sheet(hero.build(), hero.in_hands())
	hero.points = kept
	var card: VBoxContainer = slip(parent, 0.5)
	for i: int in before.size():
		var line: HBoxContainer = row(card, 6)
		words(line, before[i][0], 17, 0.8)
		var other: bool = before[i][1] != after[i][1]
		var value: Label = words(line, ("%d → %d%s" % [before[i][1], after[i][1], after[i][2]]) if other else "%d%s" % [before[i][1], before[i][2]], 17, 1.0, PaperTheme.SEAL if other else PaperTheme.INK)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.size_flags_horizontal = Control.SIZE_FILL


static func _same(one: Dictionary, other: Dictionary) -> bool:
	return Attributes.ids().all(func(id: String) -> bool: return int(one.get(id, 0)) == int(other.get(id, 0)))
