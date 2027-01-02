extends GutTest
## A new art gets a page of its own and a mark in the book, and the book can be read to its end with a controller.


const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	Words.use("zh")
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _begin() -> void:
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	game.title.visible = false
	game.record.story.ahead.clear()
	_run(0.2)


func test_a_new_neigong_says_so() -> void:
	_begin()
	game._after_talk(game.record.story.act(["learn:yangxi"], game.record))
	_run(0.5)
	assert_true(game.learned.visible)
	assert_eq(game.learned.art, "yangxi")
	assert_true(game.rests(), "alone, the world waits")
	assert_eq(Array(game.record.fresh), ["yangxi"])
	assert_gt(game.waiting(), 0, "the book has a mark")
	var again: HeroRecord = HeroRecord.from_data(game.record.to_data())
	assert_eq(Array(again.fresh), ["yangxi"], "the mark is saved")
	game.learned._use()
	assert_false(game.learned.visible)
	assert_eq(game.record.inner, "yangxi")
	assert_true(game.record.fresh.is_empty())


func test_a_new_style_is_shown_in_the_book() -> void:
	_begin()
	game.record.story.act(["learn:wenmai"], game.record)
	_run(0.5)
	assert_true(game.learned.visible)
	game.learned._look()
	assert_true(game.ledger.visible)
	assert_eq(game.ledger.arts._guide, "wenmai")
	assert_true(game.record.fresh.is_empty(), "looked at")


func test_not_in_a_talk() -> void:
	_begin()
	game.talk.say("", "Wait.", {}, func() -> void: pass)
	game.record.story.act(["learn:yangxi"], game.record)
	_run(0.5)
	assert_false(game.learned.visible)
	game.talk.cancel()
	_run(0.5)
	assert_true(game.learned.visible or game.talk.open())


func _hold(way: String, seconds: float) -> void:
	Input.action_press(way)
	for i: int in roundi(seconds * 60.0):
		await wait_process_frames(1)
	Input.action_release(way)
	await wait_process_frames(3)


func _push(way: String) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = way
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_process_frames(2)


func test_both_sides_can_be_read_with_the_left_stick() -> void:
	_begin()
	Chapters.begin("four", game.record)
	game.record.story.ahead.clear()
	Settings._use(true)
	QuestPage.on_notes = true
	game.ledger.open("quests")
	game.ledger.visible = true
	await wait_process_frames(8)
	var pages: Array = game.ledger.find_children("*", "ScrollContainer", true, false).filter(func(one: ScrollContainer) -> bool: return one.is_visible_in_tree())
	assert_eq(pages.size(), 2)
	var more: Control = Control.new()  # longer than any screen
	more.custom_minimum_size.y = 3000.0
	pages[1].get_child(0).add_child(more)
	await wait_process_frames(4)
	var focus: Callable = func() -> Control: return get_viewport().gui_get_focus_owner()
	assert_true(pages[0].is_ancestor_of(focus.call()))
	for i: int in 3:
		if focus.call() != pages[1]:
			await _push("ui_right")
	assert_eq(focus.call(), pages[1], "the side without a button can be entered")
	await _hold("ui_down", 0.5)
	assert_gt(pages[1].scroll_vertical, 30)
	assert_eq(pages[0].scroll_vertical, 0)
	await _push("ui_left")
	assert_true(pages[0].is_ancestor_of(focus.call()))
	await _hold("ui_down", 0.5)
	assert_gt(pages[0].scroll_vertical, 30)
	QuestPage.on_notes = false
	Settings._use(false)
