class_name Ledger
extends Screen
## The hero's own book: arts, equipment, schools, journeys and the save.

const TABS: Dictionary[String, String] = {"way": "出行 Journey", "arts": "武学 Arts", "gear": "行囊 Equipment", "schools": "门派 Schools", "save": "存档 Save"}

var tab: String = "way"
var _game: Journey


func _init(game: Journey) -> void:
	super(Vector2(1010, 610))
	_game = game


func open(which: String = tab) -> void:
	tab = which
	visible = true
	refresh()


func close() -> void:
	visible = false
	get_viewport().gui_release_focus()


func refresh() -> void:
	clear()
	var top: HBoxContainer = row(rows, 8)
	for id: String in TABS:
		button(top, TABS[id], open.bind(id)).modulate.a = 1.0 if id == tab else 0.55
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(space)
	button(top, "Close", close)
	var hero: HeroRecord = _game.record
	if hero == null:
		return
	var line: HBoxContainer = row(rows)
	words(line, "%s   ·   level %d   ·   health %d   ·   %d silver" % [hero.name, hero.level(), roundi(hero.life()), hero.silver], 21)
	bar(line, hero.level_share())
	match tab:
		"way":
			_way(hero)
		"arts":
			_arts(hero)
		"gear":
			_gear(hero)
		"schools":
			_schools(hero)
		"save":
			_save(hero)
	focus_first()


func _changed() -> void:
	_game.wear_record()
	_game.save()
	refresh()


# --- Journey

func _way(hero: HeroRecord) -> void:
	if _game.in_run():
		words(rows, "On the road: " + _game.status(), 24)
		words(rows, "What you have found stays yours, even when you turn back.")
		button(rows, "Turn back", func() -> void:
			close()
			_game.go_home(), _game.shared.keeps())
		return
	if not _game.shared.keeps():
		words(rows, "Whoever opened the room chooses the journey.", 22)
		return
	if hero.count == 0:
		words(rows, "The village is peaceful. Your enemies wait on the road: press the red 1 to set out.", 21, 1.0, PaperTheme.SEAL)
	for id: String in StyleData.dungeons():
		var about: Dictionary = StyleData.dungeons()[id]
		if about.has("school"):
			continue  # on the page of the schools
		var card: VBoxContainer = slip(rows, 0.7)
		words(card, "%s  %s" % [about["name"], about["english"]], 26)
		words(card, about["about"], 18)
		var won: int = hero.runs.get(id, 0)
		if about.has("needs") and hero.runs.get(about["needs"], 0) < 1:
			words(card, "First reach the end of %s." % StyleData.dungeons()[about["needs"]]["name"], 18, 1.0, PaperTheme.SEAL)
			continue
		var tiers: HBoxContainer = row(card, 8)
		_plain(tiers, "Set out at difficulty")
		for tier: int in range(1, 6):
			_tier_button(tiers, tier, won, func() -> void:
				close()
				_game.set_out(id, tier))


## Words that never wrap: beside buttons a label that may wrap gives way until one letter is left.
static func _plain(parent: Node, text: String) -> void:
	var label: Label = words(parent, text, 20)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_FILL


## Starts a journey or a trial. The next one to win is red.
static func _tier_button(parent: Node, tier: int, won: int, action: Callable, open_now: bool = true) -> void:
	var go: Button = button(parent, "%d%s" % [tier, " 胜" if tier <= won else ""], action, open_now and tier <= won + 1)
	go.custom_minimum_size = Vector2(76, 48)
	if tier == won + 1 and open_now:
		PaperTheme.stand_out(go)


# --- Arts

func _arts(hero: HeroRecord) -> void:
	words(rows, "内功: one is active, and the passives of mastered ones stay.", 18, 0.75)
	for id: String in hero.inners:
		var card: VBoxContainer = _art_card(hero, id)
		words(card, StyleData.inner(id)["about"], 18)
		for i: int in Build.TIERS.size():
			words(card, "%s   %s" % [Build.TIERS[i], StyleData.inner(id)["milestones"][i]], 17, 1.0 if i <= hero.tier(id) else 0.5)
		words(card, "When mastered: " + str(StyleData.inner(id)["passiveText"]), 17, 0.75)
	words(rows, "Styles: two weapons at most.", 18, 0.75)
	for id: String in hero.styles:
		var card: VBoxContainer = _art_card(hero, id)
		var style: Dictionary = StyleData.load_style(id)
		words(card, style["about"], 18)
		for i: int in Build.TIERS.size():
			words(card, "%s   %s" % [Build.TIERS[i], "   ·   ".join(Kit.news(style, i))], 17, 1.0 if i <= hero.tier(id) else 0.5)
	var loose: PackedStringArray = []
	for id: String in hero.pages:
		if hero.pages[id] > 0 and hero.art(id).is_empty():
			var line: HBoxContainer = row(rows)
			words(line, "%s: %d of %d pages. With all of them you can piece it together (偷学); it grows at half speed until its school accepts you." % [
				art_name(id), hero.pages[id], HeroRecord.PAGES_TO_LEARN], 18)
			button(line, "Piece together", func() -> void:
				hero.piece_together(id)
				_changed(), hero.can_piece_together(id))
			loose.append(id)


func _art_card(hero: HeroRecord, id: String) -> VBoxContainer:
	var card: VBoxContainer = slip(rows, 0.7)
	var line: HBoxContainer = row(card)
	var one: Dictionary = hero.art(id)
	words(line, "%s   ·   %s" % [art_name(id), Build.TIERS[hero.tier(id)]], 23)
	bar(line, Mastery.progress(one["points"], one["opened"]))
	if StyleData.inners().has(id):
		button(line, "Active" if hero.inner == id else "Use", func() -> void:
			hero.inner = id
			_changed(), hero.inner != id and _game.may_change())
	else:
		for place: int in 2:
			var here: bool = place < hero.hands.size() and hero.hands[place] == id
			button(line, ["First hand", "Second hand"][place] if not here else ["In first hand", "In second hand"][place], func() -> void:
				hero.hold(place, id)
				_changed(), not here and _game.may_change() and (place < hero.hands.size() or not hero.hands.has(id)))
	if hero.ripe(id):
		var ways: HBoxContainer = row(card)
		words(ways, "Practice alone leads no further: 突破 needs a 秘籍 page of this art (you have %d), its teacher, or a trial won." % hero.pages.get(id, 0), 18, 1.0, PaperTheme.SEAL)
		for way: String in hero.ways_to_break(id):
			button(ways, {"page": "突破 with a page", "teacher": "突破 with the teacher", "trial": "突破 from the trial"}[way], func() -> void:
				hero.break_through(id, way)
				_game.hud.announce("突破", art_name(id))
				_changed())
	return card


# --- Equipment

func _gear(hero: HeroRecord) -> void:
	var top: HBoxContainer = row(rows)
	for slot: String in Loot.SLOTS:
		var card: VBoxContainer = slip(top, 0.8)
		words(card, StyleData.gear()["slots"][slot]["name"] + "  " + StyleData.gear()["slots"][slot]["english"], 17, 0.7)
		if hero.worn.has(slot):
			_item(card, hero.worn[slot])
			button(card, "Take off", func() -> void:
				hero.take_off(slot)
				_changed(), _game.may_change())
		else:
			words(card, "nothing", 19, 0.5)
	words(rows, "In the bag: %d of %d" % [hero.gear.size(), Loot.MOST], 18, 0.75)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	rows.add_child(grid)
	for i: int in hero.gear.size():
		var card: VBoxContainer = slip(grid, 0.6)
		_item(card, hero.gear[i])
		var both: HBoxContainer = row(card, 8)
		button(both, "Wear", func() -> void:
			hero.wear(i)
			_changed(), _game.may_change())
		button(both, "Sell for %d" % Loot.price(hero.gear[i]), func() -> void:
			hero.sell(i)
			_changed())


static func _item(card: Node, item: Dictionary) -> void:
	words(card, "%s  %s" % [Loot.title(item), Loot.about(item)["english"]], 20, 1.0, grade_ink(item))
	for text: String in Loot.lines(item):
		words(card, text, 17)


# --- Schools

func _schools(hero: HeroRecord) -> void:
	var ids: Array = StyleData.schools().keys().filter(hero.is_member)
	ids.append_array(StyleData.schools().keys().filter(func(id: String) -> bool: return not hero.is_member(id)))
	for id: String in ids:
		var school: Dictionary = StyleData.schools()[id]
		var card: VBoxContainer = slip(rows, 0.7)
		var line: HBoxContainer = row(card)
		words(line, "%s  %s" % [school["name"], school["english"]], 24, 1.0, Color(str(school["ink"])))
		if hero.is_member(id):
			words(line, "贡献 %d" % hero.standing(id), 21)
		words(card, school["about"], 18)
		_school_body(hero, id, school, card)


func _school_body(hero: HeroRecord, id: String, school: Dictionary, card: VBoxContainer) -> void:
	var home: bool = not _game.in_run()
	if not hero.is_member(id):
		words(card, "%s   ·   %s" % [art_name(school["inner"]), "   ·   ".join(PackedStringArray(school["styles"].map(art_name)))], 17, 0.75)
		var rival: String = hero.rival_in_the_way(id)
		if rival != "":
			words(card, "Closed to you while you belong to %s. Leave it first." % StyleData.schools()[rival]["name"], 18, 1.0, PaperTheme.SEAL)
		else:
			button(card, "拜师: join %s" % school["name"], _ask_to_join.bind(id), home)
		return
	for style: String in school["styles"]:
		var line: HBoxContainer = row(card)
		if hero.art(style).is_empty():
			words(line, "%s   ·   %s" % [art_name(style), StyleData.load_style(style)["about"]], 18)
			button(line, "Learn for 贡献 %d" % HeroRecord.STYLE_STANDING, func() -> void:
				hero.be_taught(style)
				_changed(), home and hero.can_be_taught(style))
		else:
			words(line, "%s   ·   %s" % [art_name(style), Build.TIERS[hero.tier(style)]], 18)
			if hero.ripe(style):
				words(line, "ready for a 突破", 18, 1.0, PaperTheme.SEAL)
			elif hero.tier(style) < Build.TOP:
				button(line, "A lesson for 贡献 %d" % hero.lesson_price(style), func() -> void:
					hero.have_lesson(style)
					_changed(), home and hero.can_have_lesson(style))
	var pages: HBoxContainer = row(card, 8)
	words(pages, "秘籍 pages for %d silver" % HeroRecord.PAGE_PRICE, 18)
	for art: String in [school["inner"]] + school["styles"]:
		button(pages, (StyleData.inner(art) if StyleData.inners().has(art) else StyleData.load_style(art))["name"], func() -> void:
			hero.buy_page(art)
			_changed(), home and hero.silver >= HeroRecord.PAGE_PRICE)
	words(card, "试炼: fight through two rooms, then duel %s. Winning gives one 突破%s." % [school["master"]["name"], " (won and unused: %d)" % int(hero.schools[id]["trials"]) if int(hero.schools[id]["trials"]) > 0 else ""], 18)
	var duel: HBoxContainer = row(card, 8)
	_plain(duel, "Challenge at difficulty")
	var won: int = hero.runs.get("trial_" + id, 0)
	for tier: int in range(1, 6):
		_tier_button(duel, tier, won, func() -> void:
			close()
			_game.set_out("trial_" + id, tier), home and _game.shared.keeps())
	button(card, "Leave the school", _ask_to_leave.bind(id), home)


## Says which door closes before anybody walks through the other one.
func _ask_to_join(id: String) -> void:
	var school: Dictionary = StyleData.schools()[id]
	clear()
	words(rows, "拜师: %s" % school["name"], 34, 1.0, Color(str(school["ink"])))
	words(rows, "%s will teach you %s and %s." % [school["master"]["name"], art_name(school["inner"]), art_name(school["styles"][0])], 21)
	if school["rival"] != "":
		words(rows, "%s closes to you for as long as you stay." % StyleData.schools()[school["rival"]]["name"], 21, 1.0, PaperTheme.SEAL)
	else:
		words(rows, "This school has no rival. No other door closes.", 21)
	var both: HBoxContainer = row(rows)
	button(both, "Not now", refresh)
	button(both, "Become a pupil", func() -> void:
		_game.record.join(id)
		_game.hud.announce("拜师", school["name"])
		_changed())
	focus_first()


func _ask_to_leave(id: String) -> void:
	var school: Dictionary = StyleData.schools()[id]
	clear()
	words(rows, "Leave %s?" % school["name"], 34, 1.0, PaperTheme.SEAL)
	words(rows, "You keep what you have learned, but it grows at half speed. Your 贡献 of %d is lost, and the trial closes." % _game.record.standing(id), 21)
	if school["rival"] != "":
		words(rows, "%s would then take you." % StyleData.schools()[school["rival"]]["name"], 21)
	var both: HBoxContainer = row(rows)
	button(both, "Stay", refresh)
	button(both, "Leave", func() -> void:
		_game.record.leave(id)
		_changed())
	focus_first()


# --- Save

func _save(hero: HeroRecord) -> void:
	words(rows, "The game saves by itself after every room, on this device only. Take the hero along to another device as a file or as text.")
	var both: HBoxContainer = row(rows)
	button(both, "Save as a file", func() -> void: Saves.give_file(self, hero))
	button(both, "Copy as text", func() -> void:
		DisplayServer.clipboard_set(Saves.code(hero))
		_game.hud.toast("The hero's text is copied."))
	button(rows, "Other heroes", func() -> void:
		close()
		_game.leave_hero(), not _game.in_run())
