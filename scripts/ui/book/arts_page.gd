class_name ArtsPage
extends RefCounted
## The page of the book with the arts: three large cards for what is in use, the choice of another, the 经脉图 of each,
## and the guide, which tells of everything that was learned how it is used.

const ROLES: PackedStringArray = ["Set 1", "Set 2", "内功"]

var _book: Ledger
var _chart: String = ""  ## the art whose 经脉图 is open
var _place: int = -1  ## the hand (0, 1) or 内功 (2) for which another art is being chosen
var _point: int = 1
var _guide: String = ""  ## the art whose guide is open


func _init(book: Ledger) -> void:
	_book = book


func leave() -> void:
	_chart = ""
	_place = -1
	_guide = ""


## One step back. False when there is none.
func back() -> bool:
	var was: bool = _chart != "" or _place >= 0 or _guide != ""
	if _guide != "":
		_guide = ""
	elif _chart != "":
		_chart = ""
	else:
		_place = -1
	return was


func show_in(hero: HeroRecord) -> void:
	if hero.opening():
		Screen.words(_book.rows, "At the Spring Trial you fight with borrowed weapons, and without 内功. Once you have a master, their arts stand here.", 22)
		return
	if not hero.art(_guide).is_empty():
		_guide_page(hero)
	elif not hero.art(_chart).is_empty():
		_chart_page(hero, _chart)
	elif _place >= 0:
		_change_page(hero)
	else:
		_cards(hero)


# --- In use

func _cards(hero: HeroRecord) -> void:
	var all: HBoxContainer = _book.columns()
	for place: int in 3:
		var id: String = hero.inner if place == 2 else hero.hand(place)
		_card(all, hero, place, id)


## How the damage of a style is shared, to choose a weapon against 甲 and 罡.
static func kinds_of(id: String) -> String:
	var share: Vector2 = StyleData.shares(id)
	return Words.say("外功 %d%% · 内劲 %d%%") % [roundi(share.x * 100.0), roundi(share.y * 100.0)]


static func ink_of(id: String) -> Color:
	return Color(str(StyleData.inner(id)["ink"])) if StyleData.inners().has(id) else PaperTheme.INK


func _card(all: Node, hero: HeroRecord, place: int, id: String) -> void:
	var card: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = PaperTheme.edged(PaperTheme.CARD, PaperTheme.LINE)
	look.border_color = ink_of(id) if id != "" else PaperTheme.LINE
	look.set_border_width_all(0)
	look.border_width_top = 7
	look.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", look)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	Screen.words(box, ROLES[place], 17, 0.7)
	var others: Array = _others(hero, place)
	if place != 2:
		_weapon_line(box, hero, place)
	if id == "":
		Screen.words(box, "Empty", 28, 0.5)
		if place != 2:
			Screen.words(box, _why_empty(hero, place), 18, 1.0 if hero.fitting(place).is_empty() else 0.8, PaperTheme.SEAL if not hero.weapon_at(place).is_empty() and hero.fitting(place).is_empty() else PaperTheme.INK)
		Screen.space(box)
		_change_button(Screen.row(box, 8), hero, place, others, "Choose")
		return
	var about: Dictionary = StyleData.inner(id) if place == 2 else StyleData.load_style(id)
	Screen.words(box, about["name"], 31)
	var text: VBoxContainer = Screen.column(box, 1.0, 6)
	Screen.words(text, about["about"], 17, 0.9)
	if place != 2:
		Screen.words(text, kinds_of(id), 17, 1.0, PaperTheme.SEAL)
		_about_sign(text, hero, id)
	_steps(text, hero, id)
	for gate: int in 3:
		if not HeroRecord.ways_at(id, gate).is_empty():
			_way_line(text, hero, id, gate)
	var foot: HBoxContainer = Screen.row(box, 8)
	var guide: Button = Screen.main_button(foot, "How to use", open_guide.bind(id))
	guide.name = "Guide%d" % place
	if place == 0:  # new styles that no weapon in use suits can only be found there
		Badge.pin(guide, Array(hero.fresh).filter(func(one: String) -> bool: return hero.styles.has(one) and not hero.fits(0, one) and not hero.fits(1, one)).size())
	guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chart: Button = Screen.button(foot, "经脉图", _open_chart.bind(id))
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hero.calls(id):
		PaperTheme.stand_out(chart)
	_change_button(foot, hero, place, others, "Change")


## The weapon of this hand. It decides which styles fit, and a touch leads to the bag.
func _weapon_line(box: Node, hero: HeroRecord, place: int) -> void:
	var weapon: Dictionary = hero.weapon_for(place)
	var one: Button = Screen.button(box, Words.say("Weapon: %s") % (Loot.name_of(weapon) if not weapon.is_empty() else Words.say("none")), func() -> void:
		_book.bag.look_at_place(Loot.HANDS[place])
		_book.open("gear"))
	one.name = "Weapon%d" % place


## Why nothing is in this hand, and what can be done about it.
static func _why_empty(hero: HeroRecord, place: int) -> String:
	var weapon: Dictionary = hero.weapon_at(place)
	var fitting: Array[String] = hero.fitting(place)
	if fitting.any(func(id: String) -> bool: return id != hero.hand(1 - place)):
		return "You know a style that could go here."
	if weapon.is_empty():
		return "Equip a weapon here first. An empty set can only use fists and feet, or a second style for the weapon of the other set."
	if fitting.is_empty():
		return Words.say("No suitable style: you have equipped %s, but have not learned any style for this kind of weapon. Learn one, or equip another weapon.") % Loot.name_of(weapon)
	return Words.say("The only style you know for %s is in your other set. Learn another one, or equip another weapon.") % Loot.name_of(weapon)


func _change_button(foot: Node, hero: HeroRecord, place: int, others: Array, text: String) -> void:
	var change: Button = Screen.button(foot, text, func() -> void:
		_place = place
		_book.refresh(), not others.is_empty())
	change.name = "%s%d" % [text, place]
	change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var calling: int = others.filter(func(id: String) -> bool: return (hero.calls(id) or hero.fresh.has(id)) and not hero.hands.has(id)).size()
	Badge.pin(change, calling if place != 1 else 0)
	if others.any(func(id: String) -> bool: return hero.fresh.has(id)):
		PaperTheme.stand_out(change)


## The small rule of a style, and the 内功 that it goes with best.
static func _about_sign(parent: Node, hero: HeroRecord, id: String) -> void:
	var style: Dictionary = StyleData.load_style(id)
	Screen.words(parent, "%s: %s" % [style["sign"]["name"], style["sign"]["about"]], 17, 0.9)
	var pair: Dictionary = style["accord"]
	var with: String = StyleData.inner(pair["inner"])["name"]
	var on: bool = hero.inner == pair["inner"]
	if on or not hero.art(pair["inner"]).is_empty():
		var needs: String = "" if not on or hero.tier(id) >= Signature.FROM and hero.tier(hero.inner) >= Signature.FROM else " (%s)" % Words.say("both from 登堂入室 on")
		Screen.words(parent, "%s   %s: %s%s" % [Words.say("相合 with %s") % with, pair["name"], pair["about"], needs], 17, 1.0 if on else 0.6, SignGauge.GOLD if on and needs == "" else PaperTheme.INK)
	else:
		Screen.words(parent, Words.say("相合 with %s") % "?", 17, 0.5)


## Ten steps, the three breakthroughs a little higher.
func _steps(parent: Node, hero: HeroRecord, id: String) -> void:
	var level: int = hero.level_in(id)
	var one: Dictionary = hero.art(id)
	var line: HBoxContainer = Screen.row(parent)
	Screen.words(line, Mastery.name_of(level), 22)
	Screen.plain(line, Build.TIERS[hero.tier(id)], 17, 0.75)
	var steps: ArtSteps = ArtSteps.new()
	steps.level = level
	steps.share = Mastery.progress(one["points"], one["opened"])
	steps.ink = ink_of(id)
	parent.add_child(steps)
	if hero.ripe(id):
		Screen.words(parent, "A 突破 waits." if hero.calls(id) else "Needs a 突破 to go on.", 17, 1.0, PaperTheme.SEAL if hero.calls(id) else PaperTheme.INK)
	elif level < Mastery.TOP:
		Screen.words(parent, Words.say("%d of %d practice to level %d") % [int(one["points"]), int(Mastery.NEEDS[level + 1]), level + 1], 16, 0.75)


func _way_line(parent: Node, hero: HeroRecord, id: String, gate: int) -> void:
	var line: HBoxContainer = Screen.row(parent, 10)
	Screen.plain(line, Mastery.name_of(Mastery.GATES[gate]), 16, 0.7).custom_minimum_size.x = 62
	var pick: int = hero.way(id, gate)
	if hero.tier(id) <= gate:
		Screen.words(line, "a 变招 opens here", 17, 0.6)
	elif pick == Ways.NONE:
		Screen.words(line, "A 变招 waits for your choice", 18, 1.0, PaperTheme.SEAL)
	else:
		var way: Dictionary = HeroRecord.ways_at(id, gate)[pick]
		Screen.words(line, str(way["name"]), 18)


# --- Another one

## Arts that could go to this place: styles that suit its weapon, and the one in the other hand, which then changes with its weapon.
func _others(hero: HeroRecord, place: int) -> Array:
	var now: String = hero.inner if place == 2 else hero.hand(place)
	return (hero.inners if place == 2 else hero.styles).keys().filter(func(id: String) -> bool: return id != now and (place == 2 or hero.hand(1 - place) == id and now != "" or hero.hand(1 - place) != id and hero.fits(place, id))) \
		+ (_pieces(hero) if place != 2 else hero.pages.keys().filter(func(id: String) -> bool: return StyleData.inners().has(id) and hero.pages[id] > 0 and hero.art(id).is_empty()))


## Unknown styles of which pages were found.
static func _pieces(hero: HeroRecord) -> Array:
	return hero.pages.keys().filter(func(id: String) -> bool: return not StyleData.inners().has(id) and hero.pages[id] > 0 and hero.art(id).is_empty())


func _change_page(hero: HeroRecord) -> void:
	var top: HBoxContainer = Screen.row(_book.rows)
	Screen.button(top, "Back", _book.cancel)
	Screen.words(top, Words.say("Choose for: %s") % Words.say(ROLES[_place]), 24)
	if not _book.game.may_change():
		Screen.plain(top, "Not in the middle of a fight.", 18, 0.8)
	if _place != 2:
		_weapon_line(_book.rows, hero, _place)
	if _place == 2:
		Screen.words(_book.rows, "One 内功 is active. A part of the passive of every other one stays as well, a third for each 突破.", 18, 0.75)
	for id: String in _others(hero, _place):
		var card: VBoxContainer = Screen.slip(_book.rows)
		var line: HBoxContainer = Screen.row(card)
		Screen.words(line, Screen.art_name(id), 23)
		if hero.fresh.has(id):
			Screen.plain(line, "New", 18, 1.0, PaperTheme.SEAL)
		if hero.art(id).is_empty():
			Screen.plain(line, Words.say("%d of %d pages") % [hero.pages[id], HeroRecord.PAGES_TO_LEARN], 18)
			Screen.button(line, "Piece together", func() -> void:
				hero.piece_together(id)
				_book.changed(), hero.can_piece_together(id))
			Screen.words(card, "With all pages you can piece it together. No sect teaches it, so it grows at full speed." if hero.wanders(id) else "With all pages you can piece it together (偷学). What belongs to another sect then grows at half speed.", 17, 0.8)
			continue
		Screen.plain(line, Mastery.name_of(hero.level_in(id)), 18, 0.8)
		Screen.button(line, "How to use", open_guide.bind(id))
		var chart: Button = Screen.button(line, "经脉图", _open_chart.bind(id))
		if hero.calls(id):
			PaperTheme.stand_out(chart)
		Screen.main_button(line, "Use" if not hero.hands.has(id) else "Swap sets", _take.bind(hero, id), _book.game.may_change())
		Screen.words(card, (StyleData.inner(id) if _place == 2 else StyleData.load_style(id))["about"], 18, 0.85)
		if _place != 2:
			_about_sign(card, hero, id)
	if _place != 2:
		_elsewhere(hero)


## The styles that this hand cannot use now, by the weapon that they need.
func _elsewhere(hero: HeroRecord) -> void:
	for family: String in hero.families():
		var there: Array = hero.styles_for(family).filter(func(id: String) -> bool: return not hero.hands.has(id) and not hero.fits(_place, id))
		if not there.is_empty():
			Screen.words(_book.rows, Words.say("Needs another weapon (%s): %s") % [Loot.kind_name(family), Words.say(", ").join(PackedStringArray(there.map(Screen.art_name)))], 17, 0.7)


func _take(hero: HeroRecord, id: String) -> void:
	if _place == 2:
		hero.inner = id
	else:
		hero.hold(_place, id)
	hero.look_at_art(id)
	_place = -1
	_book.changed()


# --- How to use it

func open_guide(id: String) -> void:
	_guide = id
	_book.game.record.look_at_art(id)
	_book.refresh()


## On the left everything that the hero has learned, on the right all about one of them.
func _guide_page(hero: HeroRecord) -> void:
	var both: HBoxContainer = _book.columns()
	var list: VBoxContainer = Screen.column(both, 0.34, 6)
	Screen.button(list, "Back", _book.cancel).size_flags_horizontal = Control.SIZE_FILL
	for part: Array in [["Styles", hero.styles.keys()], ["内功", hero.inners.keys()]]:
		Screen.words(list, part[0], 17, 0.7)
		for id: String in part[1]:
			var one: Button = Screen.option(list, Screen.art_name(id), open_guide.bind(id), id == _guide)
			one.name = "Guide_" + id
			one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if hero.fresh.has(id):
				Screen.words(list, "New", 14, 1.0, PaperTheme.SEAL)
			if id in [hero.inner, hero.hand(0), hero.hand(1)]:
				Screen.words(list, "in use", 14, 0.6)
	var side: VBoxContainer = Screen.column(both, 1.0, 10)
	side.name = "Guide"
	var place: int = hero.in_hands().find(_guide)
	var opts: Dictionary = {"tier": hero.tier(_guide), "ways": range(3).map(func(i: int) -> int: return hero.way(_guide, i)), "way": hero.way(_guide, Ways.INNER_TIER - 1),
		"inner": hero.inner, "known": hero.inners.keys(), "styles": hero.styles.keys()}
	if place >= 0 and not _book.game.in_run() and _book.game.may_change():
		opts["show"] = _show_move.bind(place)
	ArtGuide.show_art(side, _guide, opts)


# --- 经脉图

## The point that says most now: a breakthrough that waits, a choice, or the next level.
func _open_chart(id: String) -> void:
	_chart = id
	var hero: HeroRecord = _book.game.record
	var unpicked: Array[int] = hero.ways_unpicked(id)
	_point = Mastery.GATES[unpicked[0]] if not unpicked.is_empty() and not hero.ripe(id) else mini(hero.level_in(id) + 1, Mastery.TOP)
	_book.refresh()


func _chart_page(hero: HeroRecord, id: String) -> void:
	var one: Dictionary = hero.art(id)
	var level: int = hero.level_in(id)
	var line: HBoxContainer = Screen.row(_book.rows)
	Screen.button(line, "Back", func() -> void:
		_chart = ""
		_book.refresh())
	Screen.words(line, "%s   ·   %s  %s" % [Screen.art_name(id), Mastery.name_of(level), Words.say(Build.TIERS[hero.tier(id)])], 22)
	var both: HBoxContainer = Screen.row(_book.rows, 20)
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
		_book.refresh())
	chart.wants.connect(func(place: int, _pick: int) -> void:
		_point = Mastery.GATES[place]
		_book.refresh())
	both.add_child(chart)
	var side: VBoxContainer = Screen.slip(both, 0.6)
	_about_point(side, hero, id, level)


func _about_point(side: VBoxContainer, hero: HeroRecord, id: String, level: int) -> void:
	var one: Dictionary = hero.art(id)
	var gate: int = Mastery.GATES.find(_point)
	var top_line: HBoxContainer = Screen.row(side)
	Screen.words(top_line, Mastery.name_of(_point) + ("   %s" % Words.say(Build.TIERS[gate + 1]) if gate >= 0 else ""), 25)
	var place: int = hero.in_hands().find(id)
	if gate >= 0 and place >= 0 and not _book.game.in_run():
		var move: String = _new_move(id, gate + 1)
		Screen.button(top_line, Words.say("Show %s") % StyleData.find_move(move)["name"], _show_move.bind(move, place))
	if _point <= level:
		Screen.words(side, "Reached.", 18, 0.7)
	elif float(one["points"]) < Mastery.NEEDS[_point]:
		Screen.words(side, Words.say("%d of %d practice.") % [int(one["points"]), int(Mastery.NEEDS[_point])], 18, 0.7)
	for text: String in _brings(id, _point):
		Screen.words(side, text, 19)
	if gate < 0:
		return
	if hero.ripe(id) and _point == level + 1:
		_offer_breakthrough(side, hero, id)
	elif _point > level:
		Screen.words(side, Words.say("Its 突破 needs %s") % _what_it_takes(hero, id, gate), 17, 0.75)
	var ways: Array = HeroRecord.ways_at(id, gate)
	if ways.is_empty():
		return
	Screen.words(side, "变招: choose one of two. It can be changed at any time outside a fight." if _point <= level else "变招: then you choose one of two.", 17, 1.0, PaperTheme.SEAL)
	for one_of: int in 2:
		var card: VBoxContainer = Screen.slip(side, 0.9)
		var top: HBoxContainer = Screen.row(card)
		Screen.words(top, str(ways[one_of]["name"]), 20)
		if _point <= level:
			var mine: bool = hero.way(id, gate) == one_of
			Screen.option(top, "Chosen" if mine else "Choose", func() -> void:
				hero.choose_way(id, gate, one_of)
				_book.changed(), mine, not mine and _book.game.may_change())
		Screen.words(card, ways[one_of]["about"], 17, 0.85)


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
func _show_move(move: String, place: int) -> void:
	_book.close()
	if _book.game.hero.state == Fighter.Kind.FREE and _book.game.hero.leap == null:
		_book.game.hero.slot = place
		_book.game.hero.arm(place, _book.game.hero.styles[place]["id"])
		_book.game.hero.start(move, _book.game.hero.facing(), float(StyleData.find_move(move)["dash"]["metres"]))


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
			found.append(Words.say("Stays with every 内功, %s: %s") % [Words.say(["a third of", "two thirds of", "in full"][gate]), StyleData.inner(id)["passiveText"]])
		return found
	if at > 1:
		found.append(Words.say("Damage +%d%% in all") % roundi((Build.DAMAGE[at] - 1.0) * 100.0))
	if at == 1 or gate >= 0:
		found.append_array(Kit.news(StyleData.load_style(id), gate + 1))
	return found


static func _what_it_takes(hero: HeroRecord, id: String, gate: int) -> String:
	var pages: int = HeroRecord.BREAK_PAGES[gate]
	if hero.by_deeds(id):
		var needs: int = HeroRecord.deeds_to_break(id, gate)
		return "%s (%d/%d)" % [Words.say(HeroRecord.deed_of(id)["text"]) % needs, mini(hero.deeds(id), needs), needs] + Words.say(", or %d 秘籍 pages.") % pages
	if not hero.is_member(HeroRecord.school_of(id)):
		return Words.say("%d 秘籍 pages.") % pages
	if gate < 2:
		return Words.say("%d 秘籍 pages, its teacher (贡献 %d), or a trial won.") % [pages, HeroRecord.BREAK_STANDING[gate]]
	return Words.say("a won duel with %s, with this art in use.") % StyleData.schools()[HeroRecord.school_of(id)]["master"]["name"]


func _offer_breakthrough(side: VBoxContainer, hero: HeroRecord, id: String) -> void:
	Screen.words(side, Words.say("突破 needs %s You have %d pages.") % [_what_it_takes(hero, id, _point / 3 - 1), hero.pages.get(id, 0)], 18, 1.0, PaperTheme.SEAL)
	var line: HBoxContainer = Screen.row(side, 8)
	for how: String in hero.ways_to_break(id):
		var go: Button = Screen.button(line, {"page": "突破 with pages", "teacher": "突破 with the teacher", "trial": "突破 from the duel", "deed": "突破 by practice"}[how], func() -> void:
			hero.break_through(id, how)
			_book.game.hud.announce("突破", Screen.art_name(id))
			_book.changed())
		PaperTheme.stand_out(go)
