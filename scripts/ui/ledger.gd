class_name Ledger
extends Screen
## The hero's own book: arts, equipment, schools, journeys and the save.

const TABS: Dictionary[String, String] = {"way": "出行 Journey", "self": "属性 Attributes", "arts": "武学 Arts", "gear": "行囊 Equipment", "schools": "门派 Schools", "save": "存档 Save"}

var tab: String = "way"
var _chart: String = ""  ## the art whose 经脉图 is open
var _point: int = 1
var _draft: Dictionary[String, int] = {}  ## the points on the page, before they are confirmed
var _game: Journey


func _init(game: Journey) -> void:
	super(Vector2(1010, 610))
	_game = game


func open(which: String = tab) -> void:
	tab = which
	_chart = ""
	if _game.record != null:
		_draft = _game.record.points.duplicate()
	visible = true
	refresh()


func close() -> void:
	visible = false
	get_viewport().gui_release_focus()


func cancel() -> void:
	if _chart != "":
		_chart = ""
		refresh()
	else:
		close()


func turn(by: int) -> void:
	open(TABS.keys()[posmod(TABS.keys().find(tab) + by, TABS.size())])


func refresh() -> void:
	clear()
	var top: HBoxContainer = row(rows, 8)
	for id: String in TABS:
		var here: Button = button(top, TABS[id], open.bind(id))
		here.set_meta("tab", true)
		here.modulate.a = 1.0 if id == tab else 0.55
		if id == "self" and _game.record != null and _game.record.points_left() > 0:
			here.text += " •"
			here.modulate.a = 1.0
		if id == "arts" and _game.record != null and _calls(_game.record):
			here.text += " •"
			here.modulate.a = 1.0
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(space)
	button(top, "Close", close).set_meta("tab", true)
	var hero: HeroRecord = _game.record
	if hero == null:
		return
	if tab == "arts" and not hero.art(_chart).is_empty():
		_chart_page(hero, _chart)  # it needs the whole page
		return
	var line: HBoxContainer = row(rows)
	words(line, "%s   ·   level %d   ·   health %d   ·   %d silver" % [hero.name, hero.level(), roundi(hero.life()), hero.silver], 21)
	bar(line, hero.level_share())
	match tab:
		"way":
			_way(hero)
		"self":
			_attributes(hero)
		"arts":
			_arts(hero)
		"gear":
			_gear(hero)
		"schools":
			_schools(hero)
		"save":
			_save(hero)


## Something in the arts waits for a decision.
static func _calls(hero: HeroRecord) -> bool:
	return (hero.styles.keys() + hero.inners.keys()).any(func(id: String) -> bool: return not hero.ways_to_break(id).is_empty() or not hero.ways_unpicked(id).is_empty())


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


# --- Attributes

func _attributes(hero: HeroRecord) -> void:
	var left: int = Attributes.earned(hero.level()) - Attributes.spent(_draft)
	var free: bool = _game.may_change()
	var top: HBoxContainer = row(rows, 8)
	words(top, "%d points to spend. Every level brings %d; one attribute takes at most %d." % [left, Attributes.EACH_LEVEL, Attributes.MOST], 19, 1.0, PaperTheme.SEAL if left > 0 else PaperTheme.INK)
	button(top, "Suggested", func() -> void:
		_draft = Attributes.suggest(hero.level(), hero.hands)
		refresh(), free and hero.level() > 1)
	button(top, "All back", func() -> void:
		_draft = {}
		refresh(), free and not _draft.is_empty())
	var keep: Button = button(top, "Confirm", func() -> void:
		hero.spread(_draft)
		_changed(), free and not _same(_draft, hero.points))
	if not keep.disabled:
		PaperTheme.stand_out(keep)
	if not free:
		words(rows, "Not in the middle of a fight.", 18, 0.75)
	var both: HBoxContainer = row(rows, 18)
	var list: VBoxContainer = VBoxContainer.new()
	list.custom_minimum_size.x = 590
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
	words(texts, "%s  %s" % [about["name"], about["english"]], 21)
	words(texts, about["about"], 16, 0.75)
	var now: int = _draft.get(id, 0)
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


## What the hero can do now, and what the points on the page would make of it.
func _compare(parent: Node, hero: HeroRecord) -> void:
	var kept: Dictionary[String, int] = hero.points
	var before: Array[Array] = Attributes.sheet(hero.build(), hero.hands)
	hero.points = _draft
	var after: Array[Array] = Attributes.sheet(hero.build(), hero.hands)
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


# --- Arts

func _arts(hero: HeroRecord) -> void:
	words(rows, "内功: one is active. A part of the passive of every other one stays as well, a third for each 突破.", 18, 0.75)
	for id: String in hero.inners:
		words(_art_card(hero, id), StyleData.inner(id)["about"], 18)
	words(rows, "Styles: two weapons at most.", 18, 0.75)
	for id: String in hero.styles:
		words(_art_card(hero, id), StyleData.load_style(id)["about"], 18)
	for id: String in hero.pages:
		if hero.pages[id] > 0 and hero.art(id).is_empty():
			var line: HBoxContainer = row(rows)
			words(line, "%s: %d of %d pages. With all of them you can piece it together (偷学); it grows at half speed until its school accepts you." % [
				art_name(id), hero.pages[id], HeroRecord.PAGES_TO_LEARN], 18)
			button(line, "Piece together", func() -> void:
				hero.piece_together(id)
				_changed(), hero.can_piece_together(id))


func _art_card(hero: HeroRecord, id: String) -> VBoxContainer:
	var card: VBoxContainer = slip(rows, 0.7)
	var line: HBoxContainer = row(card)
	var one: Dictionary = hero.art(id)
	words(line, "%s   ·   %s" % [art_name(id), Mastery.name_of(hero.level_in(id))], 23)
	bar(line, Mastery.progress(one["points"], one["opened"]))
	_hold_buttons(line, hero, id)
	var calls: bool = hero.ripe(id) or not hero.ways_unpicked(id).is_empty()
	var open_it: Button = button(line, "经脉图", _open_chart.bind(id))
	if calls:
		PaperTheme.stand_out(open_it)
		words(card, "A 突破 waits." if hero.ripe(id) else "A 变招 can be chosen.", 18, 1.0, PaperTheme.SEAL)
	return card


func _hold_buttons(line: Node, hero: HeroRecord, id: String) -> void:
	if StyleData.inners().has(id):
		button(line, "Active" if hero.inner == id else "Use", func() -> void:
			hero.inner = id
			_changed(), hero.inner != id and _game.may_change())
		return
	for place: int in 2:
		var here: bool = place < hero.hands.size() and hero.hands[place] == id
		button(line, ["First hand", "Second hand"][place] if not here else ["In first hand", "In second hand"][place], func() -> void:
			hero.hold(place, id)
			_changed(), not here and _game.may_change() and (place < hero.hands.size() or not hero.hands.has(id)))


# --- 经脉图

## The point that says most now: a breakthrough that waits, a choice, or the next level.
func _open_chart(id: String) -> void:
	_chart = id
	var hero: HeroRecord = _game.record
	var unpicked: Array[int] = hero.ways_unpicked(id)
	_point = Mastery.GATES[unpicked[0]] if not unpicked.is_empty() and not hero.ripe(id) else mini(hero.level_in(id) + 1, Mastery.TOP)
	refresh()


func _chart_page(hero: HeroRecord, id: String) -> void:
	var one: Dictionary = hero.art(id)
	var level: int = hero.level_in(id)
	var line: HBoxContainer = row(rows)
	button(line, "Back", func() -> void:
		_chart = ""
		refresh())
	words(line, "%s   ·   %s  %s" % [art_name(id), Mastery.name_of(level), Build.TIERS[hero.tier(id)]], 22)
	var both: HBoxContainer = row(rows, 20)
	var chart: MeridianChart = MeridianChart.new()
	chart.level = level
	chart.chosen = _point
	chart.ripe = hero.ripe(id)
	chart.share = Mastery.progress(one["points"], one["opened"])
	chart.ink = Color(str(StyleData.inner(id)["ink"])) if StyleData.inners().has(id) else PaperTheme.INK
	for place: int in 3:
		var ways: Array = HeroRecord.ways_at(id, place)
		if not ways.is_empty():
			chart.forks[Mastery.GATES[place]] = [ways[0]["name"], ways[1]["name"], hero.way(id, place)]
	chart.touched.connect(func(at: int) -> void:
		_point = at
		refresh())
	chart.wants.connect(func(place: int, _pick: int) -> void:
		_point = Mastery.GATES[place]
		refresh())
	both.add_child(chart)
	var side: VBoxContainer = slip(both, 0.6)
	_about_point(side, hero, id, level)


func _about_point(side: VBoxContainer, hero: HeroRecord, id: String, level: int) -> void:
	var one: Dictionary = hero.art(id)
	var gate: int = Mastery.GATES.find(_point)
	var top_line: HBoxContainer = row(side)
	words(top_line, Mastery.name_of(_point) + ("   %s" % Build.TIERS[gate + 1] if gate >= 0 else ""), 25)
	var place: int = hero.hands.find(id)
	if gate >= 0 and place >= 0 and not _game.in_run():
		var move: String = _new_move(id, gate + 1)
		button(top_line, "Show %s" % StyleData.find_move(move)["name"], _show_move.bind(place, move))
	if _point <= level:
		words(side, "Reached.", 18, 0.7)
	elif float(one["points"]) < Mastery.NEEDS[_point]:
		words(side, "%d of %d practice." % [int(one["points"]), int(Mastery.NEEDS[_point])], 18, 0.7)
	for text: String in _brings(id, _point):
		words(side, text, 19)
	if gate < 0:
		return
	if hero.ripe(id) and _point == level + 1:
		_offer_breakthrough(side, hero, id)
	elif _point > level:
		words(side, "Its 突破 needs " + _what_it_takes(hero, id, gate), 17, 0.75)
	var ways: Array = HeroRecord.ways_at(id, gate)
	if ways.is_empty():
		return
	words(side, "变招: choose one of two. It can be changed at any time outside a fight." if _point <= level else "变招: then you choose one of two.", 17, 1.0, PaperTheme.SEAL)
	for pick: int in 2:
		var card: VBoxContainer = slip(side, 0.9)
		var top: HBoxContainer = row(card)
		words(top, "%s  %s" % [ways[pick]["name"], ways[pick]["english"]], 20)
		if _point <= level:
			var mine: bool = hero.way(id, gate) == pick
			button(top, "Chosen" if mine else "Choose", func() -> void:
				hero.choose_way(id, gate, pick)
				_changed(), not mine and _game.may_change())
		words(card, ways[pick]["about"], 17, 0.85)


## The most striking move that a tier brings.
static func _new_move(id: String, tier: int) -> String:
	var style: Dictionary = StyleData.load_style(id)
	if Kit.ultimate(style, tier) != Kit.ultimate(style, tier - 1):
		return Kit.ultimate(style, tier)
	for when: String in Kit.WHENS:
		if Kit.strong(style, tier, when) != Kit.strong(style, tier - 1, when):
			return Kit.strong(style, tier, when)[0]
	return Kit.chain(style, tier)[-1]


## Closes the book, and the hero performs it.
func _show_move(place: int, move: String) -> void:
	close()
	if _game.hero.state == Fighter.Kind.FREE and _game.hero.leap == null:
		_game.hero.slot = place
		_game.hero.arm(place, _game.hero.styles[place]["id"])
		_game.hero.start(move, _game.hero.facing(), float(StyleData.find_move(move)["dash"]["metres"]))


## What a level adds, in words.
static func _brings(id: String, at: int) -> PackedStringArray:
	var gate: int = Mastery.GATES.find(at)
	var found: PackedStringArray = []
	if StyleData.inners().has(id):
		if at == 1 or gate >= 0:
			found.append(str(StyleData.inner(id)["milestones"][gate + 1]))
		else:
			found.append("Its effect is 2% stronger")
		if gate >= 0:
			found.append("Stays with every 内功, %s: %s" % [["a third of", "two thirds of", "in full"][gate], StyleData.inner(id)["passiveText"]])
		return found
	if at > 1:
		found.append("Damage +%d%% in all" % roundi((Build.DAMAGE[at] - 1.0) * 100.0))
	if at == 1 or gate >= 0:
		found.append_array(Kit.news(StyleData.load_style(id), gate + 1))
	return found


static func _what_it_takes(hero: HeroRecord, id: String, gate: int) -> String:
	var pages: int = HeroRecord.BREAK_PAGES[gate]
	if gate < 2:
		return "%d 秘籍 page%s, its teacher (贡献 %d), or a trial won." % [pages, "s" if pages > 1 else "", HeroRecord.BREAK_STANDING[gate]]
	if hero.is_member(HeroRecord.school_of(id)):
		return "a won duel with %s, with this art in use." % StyleData.schools()[HeroRecord.school_of(id)]["master"]["name"]
	return "%d 秘籍 pages, or its school and a won duel with the master." % pages


func _offer_breakthrough(side: VBoxContainer, hero: HeroRecord, id: String) -> void:
	words(side, "突破 needs %s You have %d page%s." % [_what_it_takes(hero, id, _point / 3 - 1), hero.pages.get(id, 0), "" if hero.pages.get(id, 0) == 1 else "s"], 18, 1.0, PaperTheme.SEAL)
	var line: HBoxContainer = row(side, 8)
	for how: String in hero.ways_to_break(id):
		var go: Button = button(line, {"page": "突破 with pages", "teacher": "突破 with the teacher", "trial": "突破 from the duel"}[how], func() -> void:
			hero.break_through(id, how)
			_game.hud.announce("突破", art_name(id))
			_changed())
		PaperTheme.stand_out(go)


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
			words(line, "%s   ·   %s" % [art_name(style), Mastery.name_of(hero.level_in(style))], 18)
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
	words(card, "试炼: fight through two rooms, then duel %s. Winning gives one 突破, and the last 突破 of an art of this school that you use in the duel%s." % [school["master"]["name"], " (won and unused: %d)" % int(hero.schools[id]["trials"]) if int(hero.schools[id]["trials"]) > 0 else ""], 18)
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
