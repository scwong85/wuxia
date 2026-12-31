extends GutTest
## A controller alone reaches every panel, and never brings the game down.

var game: Stage


func after_each() -> void:
	Settings._use(false)
	Settings.in_menu = false


func _open(scene: String) -> void:
	game = (load("res://scenes/%s.tscn" % scene) as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 8.0)


func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_process_frames(2)
	await wait_process_frames(6)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _focus_text() -> String:
	return str(_focus().get("text")) if _focus() != null else ""


## Walks to a button with the cross alone.
func _walk_to(text: String, way: JoyButton, most: int = 14) -> bool:
	for i: int in most:
		if _focus_text().begins_with(text):
			return true
		await _press(way)
	return _focus_text().begins_with(text)


func test_from_the_title_to_a_fight() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	await _press(JOY_BUTTON_DPAD_DOWN)
	assert_true(Settings.on_pad, "the title notices the controller")
	assert_not_null(_focus())
	assert_true(journey.title.is_ancestor_of(_focus()))
	journey.title._make(1)
	await wait_process_frames(6)
	assert_true(journey.title.is_ancestor_of(_focus()), "a page that was built anew has the focus again")
	assert_false(_focus() is LineEdit)
	await _press(JOY_BUTTON_B)
	assert_string_contains(" ".join(journey.title.find_children("*", "Button", true, false).map(func(one: Button) -> String: return one.text)), "Training ground")


func test_the_map_and_back() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	journey.title.visible = false
	journey._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	await _press(JOY_BUTTON_DPAD_UP)
	assert_true(journey.ledger.shows_map())
	await _press(JOY_BUTTON_B)
	assert_false(journey.ledger.visible)


func test_the_book_and_the_settings() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	var one: HeroRecord = HeroRecord.begin("Test", 0, "qingyan")
	one.count = 1
	journey.title.visible = false
	journey._on_chosen(0, one)
	assert_eq(journey.hero.styles.size(), 1, "one weapon: this is where the game broke down")
	await _press(JOY_BUTTON_START)
	assert_true(journey.ledger.visible)
	assert_true(journey.ledger.is_ancestor_of(_focus()))
	assert_true(Settings.in_menu)
	assert_eq(Settings.stick(), Vector2.ZERO)
	assert_eq(journey.ledger.tab, "self")
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(journey.ledger.tab, "arts")
	assert_string_contains(_focus_text(), "兵器", "first the weapon of the first hand")
	assert_true(await _walk_to("经脉图", JOY_BUTTON_DPAD_DOWN))
	await _press(JOY_BUTTON_A)
	assert_ne(journey.ledger.arts._chart, "", "A presses")
	assert_not_null(_focus())
	await _press(JOY_BUTTON_B)
	assert_eq(journey.ledger.arts._chart, "", "B goes one step back")
	assert_true(journey.ledger.visible)
	await _press(JOY_BUTTON_B)
	assert_false(journey.ledger.visible)
	assert_null(_focus())
	assert_null(journey.hero.form)
	assert_eq(journey.hero.state, Fighter.Kind.FREE, "and B did not dash")
	await _press(JOY_BUTTON_BACK)
	assert_true(journey.hud.settings.visible)
	assert_eq(_focus_text(), "Go on")
	assert_true(await _walk_to("Main menu", JOY_BUTTON_DPAD_DOWN))
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(journey.hud.settings.tab, "view")
	assert_true(journey.hud.settings.is_ancestor_of(_focus()))
	await _press(JOY_BUTTON_B)
	assert_false(journey.hud.settings.visible)
	Settings._use(false)
	await wait_process_frames(3)
	assert_false(Settings.in_menu)


func test_a_choice_and_a_banner() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	journey.title.visible = false
	journey._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	journey.ledger.close()
	var taken: Array[int] = []
	var finds: Array[Dictionary] = []
	for i: int in 3:
		finds.append({"title": "Find", "lines": [], "take": func() -> void: taken.append(i)})
	journey.choice.offer("Finds", "", finds)
	await _press(JOY_BUTTON_DPAD_RIGHT)  # wakes the controller, and the focus lands on the first
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	assert_eq(taken.size(), 1)
	assert_gt(taken[0], 0, "the cross moved on from the first")
	journey._banner.open("胜", "", {"One": func() -> void: taken.append(8), "Two": func() -> void: taken.append(9)})
	await wait_process_frames(6)
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	assert_eq(taken[-1], 9)


func test_the_training_ground() -> void:
	await _open("arena")
	await _press(JOY_BUTTON_START)
	assert_true(game.hud.pad_menu)
	assert_true(await _walk_to("内功 and styles", JOY_BUTTON_DPAD_DOWN))
	await _press(JOY_BUTTON_A)
	assert_true(game.practice.visible)
	assert_false(game.hud.pad_menu)
	assert_true(game.practice.is_ancestor_of(_focus()))
	await _press(JOY_BUTTON_A)
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	assert_ne(game.hero.build.inner, "", "a list opens, moves and closes")
	await _press(JOY_BUTTON_DPAD_DOWN)
	var spot: Vector2 = _focus().get_global_rect().get_center()
	game.practice._refresh()
	await wait_process_frames(6)
	assert_almost_eq(_focus().get_global_rect().get_center().y, spot.y, 8.0, "the place is kept when the panel builds itself anew")
	await _press(JOY_BUTTON_B)
	assert_false(game.practice.visible)
	assert_eq(game.hero.state, Fighter.Kind.FREE)
	game.practice.visible = true
	await wait_process_frames(6)
	Settings._use(false)
	await wait_process_frames(3)
	assert_null(_focus(), "the keyboard fights on while the panel is open")
	assert_eq((game.practice.find_child("Done", true, false) as Button).focus_mode, Control.FOCUS_NONE)
	await _press(JOY_BUTTON_START)
	assert_false(game.practice.visible)
	game.hud.party.show()
	await wait_process_frames(6)
	assert_true(game.hud.party.is_ancestor_of(_focus()))
	await _press(JOY_BUTTON_B)
	assert_false(game.hud.party.visible)


## A speaks, picks up and enters. Start only opens the book. With nobody near, and in a fight, A leaps.
func test_a_speaks_and_start_does_not() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	journey.title.visible = false
	journey._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	await wait_process_frames(30)
	var who: String = journey._people.keys()[0]
	var beside: Vector3 = Fighter.land.footing(Fighter.flat(journey._people[who].position) + Vector2(0.9, 0.9), 0.6)
	journey.hero.position = beside
	await _press(JOY_BUTTON_START)
	assert_true(journey.ledger.visible, "Start is the book, whoever is near")
	assert_false(journey.talk.open())
	await _press(JOY_BUTTON_START)
	assert_false(journey.ledger.visible)
	await wait_seconds(0.5)
	assert_ne(journey.nearby(), {})
	assert_string_contains(journey._set_out.text, "(A)")
	assert_true(journey.signs().any(func(one: Dictionary) -> bool: return str(one["text"]).ends_with("A")))
	assert_eq(Journey._what_to_press("talk"), "A")
	await _press(JOY_BUTTON_A)
	assert_true(journey.talk.open())
	assert_null(journey.hero.leap, "the same press does not leap")
	journey.talk.hush()
	await wait_process_frames(2)
	assert_null(journey.hero.leap)
	await wait_seconds(0.5)
	for x: int in range(-24, 24, 2):
		journey.hero.position = Fighter.land.footing(Vector2(x, 12), 0.6)
		if journey.nearby().is_empty():
			break
	await wait_process_frames(3)
	assert_eq(journey.nearby(), {})
	assert_string_contains(journey._set_out.text, "(Start)")
	var leaps: Array[String] = []
	journey.hero.acted.connect(func(what: String, _id: String, _dash: float) -> void: leaps.append(what))
	await _press(JOY_BUTTON_A)
	assert_true(leaps.has("leap"), "far from everybody A leaps")
	await wait_seconds(1.2)
	journey.hero.position = beside
	var band: Band = Band.new()
	band.mood = Band.Mood.FIGHT
	journey.bands.append(band)
	assert_true(journey.in_fight())
	leaps.clear()
	await _press(JOY_BUTTON_A)
	assert_false(journey.talk.open(), "nobody chats in a fight")
	journey.bands.erase(band)


func test_a_picks_up_without_a_leap() -> void:
	await _open("journey")
	var journey: Journey = game as Journey
	journey.title.visible = false
	var one: HeroRecord = HeroRecord.begin("Test", 0, "")
	one.story.ahead.clear()
	journey._on_chosen(0, one)
	await wait_seconds(0.5)
	assert_gt(journey._finds.size(), 0)
	journey.hero.position = journey._finds.values()[0].position + Vector3(0.5, 0, 0.5)
	await wait_process_frames(3)
	var before: int = journey._finds.size()
	await _press(JOY_BUTTON_A)
	assert_eq(journey._finds.size(), before - 1)
	assert_null(journey.hero.leap)
