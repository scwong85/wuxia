class_name SchoolPage
extends RefCounted
## The page of the book with the schools: joining, learning, pages and the duel with a master.

var _book: Ledger


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord) -> void:
	var ids: Array = StyleData.schools().keys().filter(hero.is_member)
	ids.append_array(StyleData.schools().keys().filter(func(id: String) -> bool: return not hero.is_member(id)))
	for id: String in ids:
		var school: Dictionary = StyleData.schools()[id]
		var card: VBoxContainer = Screen.slip(_book.rows, 0.7)
		var line: HBoxContainer = Screen.row(card)
		Screen.words(line, str(school["name"]), 24, 1.0, Color(str(school["ink"])))
		if hero.is_member(id):
			Screen.words(line, Words.say("贡献 %d") % hero.standing(id), 21)
		Screen.words(card, school["about"], 18)
		_school_body(hero, id, school, card)


func _school_body(hero: HeroRecord, id: String, school: Dictionary, card: VBoxContainer) -> void:
	var home: bool = not _book.game.in_run()
	if not hero.is_member(id):
		Screen.words(card, "%s   ·   %s" % [Screen.art_name(school["inner"]), "   ·   ".join(PackedStringArray(school["styles"].map(Screen.art_name)))], 17, 0.75)
		var rival: String = hero.rival_in_the_way(id)
		if rival != "":
			Screen.words(card, Words.say("Closed to you while you belong to %s. Leave it first.") % StyleData.schools()[rival]["name"], 18, 1.0, PaperTheme.SEAL)
		else:
			Screen.button(card, Words.say("拜师: join %s") % school["name"], _ask_to_join.bind(id), home)
		return
	for style: String in school["styles"]:
		var line: HBoxContainer = Screen.row(card)
		if hero.art(style).is_empty():
			Screen.words(line, "%s   ·   %s" % [Screen.art_name(style), StyleData.load_style(style)["about"]], 18)
			Screen.button(line, Words.say("Learn for 贡献 %d") % HeroRecord.STYLE_STANDING, func() -> void:
				hero.be_taught(style)
				_book.changed(), home and hero.can_be_taught(style))
		else:
			Screen.words(line, "%s   ·   %s" % [Screen.art_name(style), Mastery.name_of(hero.level_in(style))], 18)
			if hero.ripe(style):
				Screen.words(line, "ready for a 突破", 18, 1.0, PaperTheme.SEAL)
			elif hero.tier(style) < Build.TOP:
				Screen.button(line, Words.say("A lesson for 贡献 %d") % hero.lesson_price(style), func() -> void:
					hero.have_lesson(style)
					_book.changed(), home and hero.can_have_lesson(style))
	var pages: HBoxContainer = Screen.row(card, 8)
	Screen.words(pages, Words.say("秘籍 pages for %d silver") % HeroRecord.PAGE_PRICE, 18)
	for art: String in [school["inner"]] + school["styles"]:
		Screen.button(pages, (StyleData.inner(art) if StyleData.inners().has(art) else StyleData.load_style(art))["name"], func() -> void:
			hero.buy_page(art)
			_book.changed(), home and hero.silver >= HeroRecord.PAGE_PRICE)
	Screen.words(card, Words.say("试炼: fight through two rooms, then duel %s. Winning gives one 突破, and the last 突破 of an art of this school that you use in the duel%s.") % [school["master"]["name"], Words.say(" (won and unused: %d)") % int(hero.schools[id]["trials"]) if int(hero.schools[id]["trials"]) > 0 else ""], 18)
	var duel: HBoxContainer = Screen.row(card, 8)
	Screen.plain(duel, "Challenge at difficulty")
	var won: int = hero.runs.get("trial_" + id, 0)
	for tier: int in range(1, 6):
		Ledger.tier_button(duel, tier, won, func() -> void:
			_book.close()
			_book.game.set_out("trial_" + id, tier), home and _book.game.shared.keeps())
	Screen.button(card, "Leave the school", _ask_to_leave.bind(id), home)


## Says which door closes before anybody walks through the other one.
func _ask_to_join(id: String) -> void:
	var school: Dictionary = StyleData.schools()[id]
	_book.clear()
	Screen.words(_book.rows, Words.say("拜师: %s") % school["name"], 34, 1.0, Color(str(school["ink"])))
	Screen.words(_book.rows, Words.say("%s will teach you %s and %s.") % [school["master"]["name"], Screen.art_name(school["inner"]), Screen.art_name(school["styles"][0])], 21)
	if school["rival"] != "":
		Screen.words(_book.rows, Words.say("%s closes to you for as long as you stay.") % StyleData.schools()[school["rival"]]["name"], 21, 1.0, PaperTheme.SEAL)
	else:
		Screen.words(_book.rows, "This school has no rival. No other door closes.", 21)
	var both: HBoxContainer = Screen.row(_book.rows)
	Screen.button(both, "Not now", _book.refresh)
	Screen.button(both, "Become a pupil", func() -> void:
		_book.game.record.join(id)
		_book.game.hud.announce("拜师", school["name"])
		_book.changed())


func _ask_to_leave(id: String) -> void:
	var school: Dictionary = StyleData.schools()[id]
	_book.clear()
	Screen.words(_book.rows, Words.say("Leave %s?") % school["name"], 34, 1.0, PaperTheme.SEAL)
	Screen.words(_book.rows, Words.say("You keep what you have learned, but it grows at half speed. Your 贡献 of %d is lost, and the trial closes.") % _book.game.record.standing(id), 21)
	if school["rival"] != "":
		Screen.words(_book.rows, Words.say("%s would then take you.") % StyleData.schools()[school["rival"]]["name"], 21)
	var both: HBoxContainer = Screen.row(_book.rows)
	Screen.button(both, "Stay", _book.refresh)
	Screen.button(both, "Leave", func() -> void:
		_book.game.record.leave(id)
		_book.changed())
