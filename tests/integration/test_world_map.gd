extends "res://tests/integration/chapter_four.gd"
## The map of the world: every place can be seen, and hit with a thumb.


func _places() -> Array[Node]:
	return game.ledger.find_children("place_*", "Button", true, false)


func _open_all() -> void:
	_sea()
	for id: String in StyleData.world()["areas"]:
		if not World.in_opening(id) and not game.record.story.seen.has(id):
			game.record.story.seen.append(id)
	game.ledger.open("map")
	game.ledger.world = true
	game.ledger.refresh()


func test_no_two_places_touch() -> void:
	_open_all()
	for which: String in Words.LANGUAGES:
		Words.use(which)
		for touch: bool in [false, true]:
			Settings.on_touch = touch
			for wide: int in [1280, 960]:
				game.ledger.refresh()
				await wait_process_frames(3)
				var sheet: Control = _places()[0].get_parent()
				sheet.custom_minimum_size = Vector2(0, 560 if wide == 1280 else 420)
				sheet.size = Vector2(wide - 30, sheet.custom_minimum_size.y)
				sheet.call("_lay")
				var all: Array[Node] = _places()
				assert_eq(all.size(), 17)
				for i: int in all.size():
					var one: Rect2 = (all[i] as Button).get_rect()
					assert_true(Rect2(Vector2.ZERO, sheet.size).encloses(one), "%s lies on the paper" % all[i].name)
					assert_gte(one.size.y, 48.0)
					for j: int in i:
						assert_false(one.grow(4.0).intersects((all[j] as Button).get_rect().grow(4.0)), "%s, %d: %s and %s" % [which, wide, all[i].name, all[j].name])
	Settings.on_touch = false
	Words.use("en")


func test_scenes_of_the_story_have_no_place_of_their_own() -> void:
	_open_all()
	await wait_process_frames(2)
	var ids: Array = _places().map(func(one: Node) -> String: return String(one.name).trim_prefix("place_"))
	for id: String in ["night", "rain", "flood", "roofs", "crossing", "village"]:
		assert_false(ids.has(id), id)
	for other: Button in game.ledger.find_children("*", "Button", true, false):
		if other.text == Words.say("The other map"):
			other.pressed.emit()
			break
	await wait_process_frames(3)
	assert_eq(_places().map(func(one: Node) -> String: return String(one.name).trim_prefix("place_")).size(), 5, "the first villages")


func test_a_tap_on_a_place_goes_there() -> void:
	_open_all()
	await wait_process_frames(2)
	for one: Node in _places():
		if one.name == "place_library":
			(one as Button).pressed.emit()
	await wait_process_frames(3)
	_run(0.5)
	assert_eq(game.area(), "library")
