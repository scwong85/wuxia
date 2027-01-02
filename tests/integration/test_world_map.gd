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
			for wide: int in [1280, 1560]:
				game.ledger.refresh()
				await wait_process_frames(3)
				var sheet: Control = _places()[0].get_parent()
				sheet.custom_minimum_size = Vector2(0, 520)
				sheet.size = Vector2(wide - 30, sheet.custom_minimum_size.y)
				sheet.call("_lay")
				var all: Array[Node] = _places()
				assert_eq(all.size(), 13)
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
	for id: String in ["night", "rain", "flood", "roofs", "crossing", "ship", "brickyard", "bluedoor", "cellar", "village"]:
		assert_false(ids.has(id), id)
	for other: Button in game.ledger.find_children("*", "Button", true, false):
		if other.text in ["The other map", Words.say("The other map")]:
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


func test_every_land_leads_somewhere() -> void:
	for id: String in StyleData.world()["areas"]:
		if World.is_zone(id):
			var layout: Dictionary = StyleData.place(World.area(id)["place"])
			var about: Dictionary = StyleData.zones()["zones"][World.area(id)["zone"]]
			if about.has("like"):
				about = (StyleData.zones()["zones"][about["like"]] as Dictionary).merged(about, true)
			assert_lt(int(about["goal"]), (layout["marks"] as Array).size(), "%s: the map of the land opens" % id)


func _can(id: String) -> bool:
	return not (game.ledger.find_children("place_" + id, "Button", true, false)[0] as Button).disabled


func test_no_way_out_of_a_quest_or_past_a_closed_road() -> void:
	_open_all()
	game.record.story.flags.erase("roof_heard")
	game.ledger.refresh()
	await wait_process_frames(2)
	assert_true(_can("library"))
	assert_false(_can("reeds"), "nobody has told this hero of the reeds")
	game.record.story.flags.append("roof_heard")
	game.ledger.refresh()
	await wait_process_frames(2)
	assert_true(_can("reeds"))
	game.ledger.close()
	game.record.story.tasks["barefeet"] = {"step": 0, "count": 0}
	game.walk_to("night")
	_run(0.5)
	game.ledger.open("map")
	game.ledger.world = true
	game.ledger.refresh()
	await wait_process_frames(2)
	for one: Node in _places():
		assert_true((one as Button).disabled, "%s, while somebody is up" % one.name)
	game.record.story.tasks.erase("barefeet")
	game.ledger.refresh()
	await wait_process_frames(2)
	assert_true(_can("library"))


func test_lands_of_earlier_chapters_are_open_to_whoever_begins_later() -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, "qingyan")
	Chapters.begin("four", hero)
	hero.story.flags.append("four_begun")
	var open: PackedStringArray = World.open_from("library", hero)
	for id: String in ["oldroad", "shallows", "terraces", "hamlet", "claypits", "reeds", "oldcamp", "landing", "papercreek", "cliff", "bamboosea"]:
		assert_true(open.has(id), id)
	for id: String in ["night", "rain", "flood"]:
		assert_false(open.has(id), id)
