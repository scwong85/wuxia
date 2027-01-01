extends GutTest
## Each language alone: no page may show English in Mandarin or Mandarin in English.

## What is written on keys, and names that belong to others.
const ALLOWED: String = "Start|Back|Esc|LB|RB|LT|RT|Safari|Godot|JSON|Space|Tab|Shift|Test|English|中文"

var game: Journey


func before_each() -> void:
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	var hero: HeroRecord = HeroRecord.begin("Test", 0, "qingyan")
	hero.xp = HeroRecord.xp_for(9) + 5.0
	hero.learn("duanjiang")
	hero.pages["gudeng"] = 2
	hero.pages["tingyu"] = 1
	hero.styles["tingyu"]["points"] = 700.0
	hero.styles["tingyu"]["opened"] = 2
	hero.styles["tingyu"]["ways"] = [0, 1, -1]
	hero.inners[hero.inner]["points"] = 120.0
	hero.schools["qingyan"]["standing"] = 80
	hero.story.act(["start:roadhome", "start:soup", "start:letter", "step:roadhome=4"], hero)
	hero.story.done.append("first_lesson")
	hero.story.ahead.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 20:
		hero.take(Loot.roll(rng, 1 + i % 5, 0.4))
	game._on_chosen(0, hero)


## Without saving it: other tests may run at the same time.
func _speak(which: String) -> void:
	Words.use(which)
	Settings.view_changed.emit()


func after_all() -> void:
	_speak("zh")


func _look_at(where: Node, page: String) -> void:
	var wrong: RegEx = RegEx.create_from_string("[A-Za-z]{2,}" if Words.language == "zh" else "[\\x{4e00}-\\x{9fff}]")
	var fine: RegEx = RegEx.create_from_string("\\b(%s)\\b|中文" % ALLOWED)
	for one: Node in where.find_children("*", "Control", true, false):
		var text: String = str(one.get("text")) if one is Label or one is Button else str(one.get("placeholder_text")) if one is LineEdit else ""
		text = fine.sub(Words.say(text) if text != "" else "", "", true)
		if wrong.search(text) != null:
			fail_test("%s, %s: %s" % [Words.language, page, text.c_escape()])


func test_no_page_mixes_the_languages() -> void:
	for which: String in Words.LANGUAGES:
		_speak(which)
		for tab: String in ["self", "points", "arts", "gear", "schools", "quests", "way", "map"]:
			game.ledger.open(tab)
			_look_at(game.ledger, tab)
		var kept: Dictionary = game.record.to_data()
		game.record.wear(game.record.gear.find(game.record.gear.filter(func(item: Dictionary) -> bool: return Loot.slot_of(item) == "weapon" and not Loot.family_of(item) in game.record.families())[0]), 1)
		game.record.worn.erase("jade")
		for tab: String in ["self", "arts"]:
			game.ledger.open(tab)
			_look_at(game.ledger, "%s without a style" % tab)
		game.record = HeroRecord.from_data(kept)
		game.ledger.open("arts")
		for place: int in 3:
			game.ledger.arts._place = place
			game.ledger.refresh()
			_look_at(game.ledger, "change %d" % place)
		game.ledger.arts._place = -1
		for id: String in ["tingyu", "duanjiang", game.record.inner]:
			game.ledger.arts._open_chart(id)
			for point: int in range(1, 11):
				game.ledger.arts._point = point
				game.ledger.refresh()
				_look_at(game.ledger, "%s %d" % [id, point])
		game.record.learn("huijing")
		game.record.learn("beishuo")
		for id: String in game.record.styles.keys() + game.record.inners.keys():
			game.ledger.arts._open_guide(id)
			_look_at(game.ledger, "guide, " + id)
		game.ledger.arts.leave()
		var flags: PackedStringArray = game.record.story.flags.duplicate()
		QuestPage.on_notes = true
		game.ledger.open("quests")
		_look_at(game.ledger, "no notes")
		for note: Dictionary in Notes.all():
			for what: String in note["if"]:
				if what.begins_with("flag:"):
					game.record.story.flags.append(what.get_slice(":", 1))
		game.ledger.refresh()
		_look_at(game.ledger, "notes")
		assert_gt(Notes.of(game.record).size(), 20)
		QuestPage.on_notes = false
		game.record.story.flags = flags
		for one: Dictionary in Chapters.all():
			game.card.show_chapter(one["id"])
			_look_at(game.card, "card " + one["id"])
			game.card.visible = false
		game.ledger.open("gear")
		for item: Dictionary in game.record.gear.duplicate():
			game.ledger.bag._choose(item)
			_look_at(game.ledger, Loot.title(item))
		game.ledger.open("schools")
		game.ledger.school._ask_to_join("beishuo")
		_look_at(game.ledger, "join")
		game.ledger._change_look(game.record)
		for step: String in game.ledger._looks.steps():
			game.ledger._looks.open(step)
			_look_at(game.ledger, step)
		game.ledger.open("self")
		game.ledger.close()
		for tab: String in ["game", "view", "controls", "touch"]:
			game.hud.settings.open(tab)
			_look_at(game.hud.settings, tab)
		game.hud.settings.close()
		game.record.pouch.assign({"iron": 3, "salve": 2, "stew": 1, "lode": 1})
		game.ledger.bag.kind = BagPage.POUCH
		for id: String in game.record.pouch:
			game.ledger.open("gear")
			game.ledger.bag._pouch._chosen = id
			game.ledger.refresh()
			_look_at(game.ledger, "pouch, " + id)
		game.ledger.bag.kind = ""
		game.ledger.close()
		game.record.bounties.assign([{"kind": "bandits", "ease": 1, "tier": 1, "count": 99}, {"kind": "medicine", "ease": 0, "tier": 2, "count": 0}])
		game.board.open()
		_look_at(game.board, "board")
		game.board.close()
		for who: String in ["peddler", "smith", "innkeeper"]:
			game.shop.open(who)
			_look_at(game.shop, who)
			for side: String in ["sell", "temper"]:
				game.shop._turn(side)
				_look_at(game.shop, who + ", " + side)
		game.shop.close()
		game.title.show_heroes()
		_look_at(game.title, "title")
		game.title.show_chapters(1, game.record)
		_look_at(game.title, "chapters")
		for one: Dictionary in Chapters.all():
			for who: HeroRecord in [game.record, HeroRecord.begin("Test", 0, "")]:
				game.title._ask_chapter(1, who, one["id"])
				_look_at(game.title, "chapter " + one["id"])
		game.title._make(3)
		for step: String in LookPage.STEPS:
			game.title._maker.open(step)
			_look_at(game.title, "new, " + step)
		game.title.visible = false
		game.hud._shown = ""
		game.hud._process(0.01)
		await wait_process_frames(2)
		_look_at(game.hud, "hud")
		_look_at(game.practice, "practice")
		for quest: Dictionary in game.quests():
			for part: String in ["tag", "name", "text"]:
				var line: Label = add_child_autofree(Label.new())
				line.text = quest[part]
				var paper: Node = add_child_autofree(Node.new())
				line.reparent(paper)
				_look_at(paper, "quest " + quest["id"])
		for text: String in [game._next_step(), game.status(), game.leaving(), Settings.label("leap"), Settings.label("light")]:
			var one: Label = Label.new()
			one.text = text
			var box: Node = add_child_autofree(Node.new())
			box.add_child(one)
			_look_at(box, "line")
	assert_eq(Words.language, "en")


func test_every_text_in_the_data_has_both_languages() -> void:
	for which: String in Words.LANGUAGES:
		_speak(which)
		var wrong: RegEx = RegEx.create_from_string("[A-Za-z]{2,}" if which == "zh" else "[\\x{4e00}-\\x{9fff}]")
		var button: RegEx = RegEx.create_from_string("\\{\\w+\\}")  # replaced by the button on this device
		for one: Array in Words._texts:
			var text: String = button.sub(str(one[0][one[1]]).replace("%d", ""), "", true)
			assert_null(wrong.search(text), "%s: %s" % [which, text])


func test_patterns_keep_their_places() -> void:
	var holes: RegEx = RegEx.create_from_string("%[-+.0-9]*[sdf%]")
	var words: Dictionary = StyleData.read("res://data/words.json")
	for which: String in Words.LANGUAGES:
		for key: String in words[which]:
			var kinds: Callable = func(text: String) -> String: return " ".join(holes.search_all(text).map(func(one: RegExMatch) -> String: return one.get_string()))
			assert_eq(kinds.call(words[which][key]), kinds.call(key), "%s: %s" % [which, key])


func test_the_language_changes_at_once_and_back() -> void:
	_speak("zh")
	assert_eq(StyleData.load_style("tingyu")["name"], "听雨剑法")
	_speak("en")
	assert_eq(StyleData.load_style("tingyu")["name"], "Listening to Rain")
	_speak("zh")
	assert_eq(StyleData.load_style("tingyu")["name"], "听雨剑法")
	assert_eq(Words.plain("真气 returns"), "Qi returns")


## The engine warns of it, and the website is not built while anything warns.
func test_no_entry_is_empty() -> void:
	var all: Dictionary = StyleData.read("res://data/words.json")
	for part: String in ["zh", "en", "glossary"]:
		assert_false(all[part].has(""), "%s has an entry for no text" % part)
