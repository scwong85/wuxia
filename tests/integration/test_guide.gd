extends GutTest
## The guide to the arts, the notes on the story and the page between two chapters.

var game: Journey


func before_each() -> void:
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	var hero: HeroRecord = HeroRecord.begin("Guide", 0, "qingyan")
	hero.xp = HeroRecord.xp_for(9)
	hero.story.ahead.clear()
	game._on_chosen(0, hero)


func _texts(where: Node) -> String:
	return "\n".join(where.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))


func test_every_art_is_explained_at_every_tier() -> void:
	for id: String in Array(StyleData.player_styles()) + StyleData.inners().keys():
		for tier: int in 4:
			var box: VBoxContainer = add_child_autofree(VBoxContainer.new())
			ArtGuide.show_art(box, id, {"tier": tier, "ways": [0, 1, 0], "way": 1, "known": null, "styles": Array(StyleData.player_styles())})
			var said: String = _texts(box)
			for part: String in ["play", "good", "mind"]:
				assert_true(said.contains(ArtGuide.usage(id)[part]), "%s: %s" % [id, part])
			if not StyleData.inners().has(id):
				var style: Dictionary = StyleData.load_style(id)
				for move: String in Kit.chain(style, tier) + Kit.strong(style, tier, "plain") + [Kit.ultimate(style, tier)]:
					assert_true(said.contains(style["moves"][move]["name"]), "%s %s" % [id, move])


func test_the_guide_in_the_book_goes_back_one_step() -> void:
	game.ledger.open("arts")
	(game.ledger.find_child("Guide0", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_not_null(game.ledger.find_child("Guide", true, false))
	assert_not_null(game.ledger.find_child("Guide_" + game.record.inner, true, false), "the 内功 is in the list")
	game.ledger.cancel()
	assert_true(game.ledger.visible)
	await wait_process_frames(2)
	assert_null(game.ledger.find_child("Guide", true, false))


func test_the_practice_panel_explains_what_is_in_use() -> void:
	game.practice.visible = true
	game.practice._refresh()
	assert_true(_texts(game.practice).contains(ArtGuide.usage(game.hero.styles[0]["id"])["play"]))
	(game.practice.find_child("Tab2", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	assert_true(_texts(game.practice).contains(ArtGuide.usage(game.hero.build.inner)["play"]))


func test_a_note_comes_only_with_what_happened() -> void:
	assert_eq(Notes.of(game.record).size(), 0)
	game._go_ahead()
	game.record.story.act(["flag:read_inn_wall"], game.record)
	assert_eq(Array(Notes.ids(game.record)), ["inn"])
	QuestPage.on_notes = true
	game.ledger.open("quests")
	assert_true(_texts(game.ledger).contains(Notes.of(game.record)[0]["doubt"]))
	QuestPage.on_notes = false
	Chapters.begin("one", game.record)
	assert_eq(Notes.of(game.record).size(), 0, "a chapter that starts over takes its notes back")


func test_the_buttons_open_the_notes_and_the_quests() -> void:
	game._go_ahead()
	game.record.story.act(["flag:read_inn_wall"], game.record)
	QuestPage.on_notes = false
	game.ledger.open("quests")
	var doubt: String = Notes.of(game.record)[0]["doubt"]
	for notes: bool in [true, false]:
		(game.ledger.find_child("Notes" if notes else "Quests", true, false) as Button).pressed.emit()
		await wait_process_frames(2)
		assert_eq(_texts(game.ledger).contains(doubt), notes)
	game.ledger.press_x()
	assert_true(_texts(game.ledger).contains(doubt))
	QuestPage.on_notes = false


func test_a_chapter_begins_with_its_page() -> void:
	Chapters.begin("one", game.record)
	assert_eq(Array(game.record.story.ahead), ["card:one"])
	game._on_chosen(0, game.record)
	game.title.visible = false
	for i: int in 240:
		game._process(1.0 / 60.0)
		if game.card.open():
			break
	assert_true(game.card.open())
	var said: String = _texts(game.card)
	assert_true(said.contains(Chapters.about("one")["motto"]) and said.contains(Chapters.about("one")["name"]))
	game.card._process(0.05)
	assert_eq(game.record.story.ahead[0], "card:one", "as long as the game can still be seen")
	game.card.clock = 1.0
	game.card._process(0.01)
	assert_false(game.record.story.ahead.has("card:one"))
	game.card.clock = 2.0
	game.card.press()
	for i: int in 30:
		game.card._process(0.05)
	assert_false(game.card.open())
