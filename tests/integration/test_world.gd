extends GutTest
## The world between the journeys: walking from area to area, people, tasks, and what is saved of it.

const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	StyleData.problems.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	game.ledger.close()
	game.title.visible = false


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _exit(to: String) -> Dictionary:
	return World.area(game.area())["exits"].filter(func(one: Dictionary) -> bool: return one["to"] == to)[0]


func _walk(to: String) -> void:
	_run(0.1)
	game.hero.position = game.exit_spot(_exit(to))
	_run(0.6)


## Presses the answer at this place.
func _answer(index: int) -> void:
	(game.talk.find_children("*", "Button", true, false)[index] as Button).pressed.emit()
	await wait_process_frames(2)


func test_the_data_is_sound() -> void:
	assert_gt(StyleData.world()["areas"].size(), 2)
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = StyleData.world().duplicate(true)
	wrong["areas"]["tea"]["exits"].remove_at(0)
	wrong["tasks"]["road"]["steps"][1]["goal"] = "talk:nobody"
	wrong["people"]["monk"]["talk"][1]["then"] = ["fly:x"]
	assert_eq(DataCheck.world("f", wrong).size(), 3)


func test_everybody_can_be_reached() -> void:
	for id: String in StyleData.world()["areas"]:
		var land: Terrain = Terrain.from_layout(StyleData.place(World.area(id)["place"]))
		for spot: Dictionary in StyleData.place(World.area(id)["place"]).get("spots", []) if World.is_zone(id) else []:
			if spot.has("opens"):
				land.add(spot["opens"])  # as if whoever keeps that way shut was beaten
		var spots: Array = World.area(id)["exits"].map(func(one: Dictionary) -> Array: return one["at"])
		spots.append_array(World.area(id).get("gates", []).map(func(one: Dictionary) -> Array: return one["at"]))
		for who: String in StyleData.world()["people"]:
			if World.person(who)["area"] == id and not World.person(who).get("high", false):  # up on a bookcase, spoken to from below
				spots.append(World.person(who)["at"])
		for other: String in StyleData.world()["areas"]:
			if World.area(other)["exits"].any(func(one: Dictionary) -> bool: return one["to"] == id):
				var at: Vector2 = World.arrival({"area": id, "from": other})
				spots.append([at.x, at.y])
		var start: Array = StyleData.place(World.area(id)["place"])["start"]
		var reached: Array[Vector3] = [Vector3(start[0], 0, start[1])]
		var known: Dictionary[Vector2i, bool] = {}
		var next: int = 0
		while next < reached.size():
			var from: Vector3 = reached[next]
			next += 1
			for i: int in 8:
				for far: float in [2.0, 5.5]:
					var there: Vector3 = land.landing(from, from + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 8.0), true)
					if there == Vector3.INF or land.wet(Vector2(there.x, there.z), there.y):
						continue
					var cell: Vector2i = Vector2i(roundi(there.x / 1.5), roundi(there.z / 1.5))
					if not known.has(cell):
						known[cell] = true
						reached.append(there)
		for spot: Array in spots:
			var stand: Vector3 = land.footing(Terrain.pair(spot), 0.6)
			assert_lt(Vector2(stand.x - spot[0], stand.z - spot[1]).length(), 0.8, "%s: nobody can stand at %s" % [id, spot])
			assert_true(reached.any(func(one: Vector3) -> bool: return one.distance_to(stand) < 1.8), "%s: %s cannot be reached" % [id, spot])


func test_a_walk_to_the_next_area_and_back() -> void:
	assert_eq(game.area(), "village")
	assert_eq(Array(game.record.story.seen), ["village"])
	_walk("tea")
	assert_eq(game.area(), "tea")
	assert_eq(game.record.area, "tea")
	assert_false(game.in_run())
	assert_eq(game._teachers.size(), 0)
	assert_true(game._people.has("innkeeper"))
	_run(1.0)
	assert_eq(game.area(), "tea", "nobody is sent back at once")
	_walk("village")
	assert_eq(game.area(), "village")
	assert_eq(game._teachers.size(), 5)
	assert_lt(game.hero.position.distance_to(game.exit_spot(_exit("tea"))), 6.0, "at the end that leads back")


func test_nobody_leaves_before_stepping_away() -> void:
	game.hero.position = game.exit_spot(_exit("tea"))
	game._may_leave = false
	_run(1.0)
	assert_eq(game.area(), "village")


func test_a_closed_way_opens_with_the_story() -> void:
	_walk("tea")
	_walk("mountain")
	assert_eq(game.area(), "tea")
	game.record.runs["bamboo"] = 1
	game.hero.position = Vector3.ZERO
	_walk("mountain")
	assert_eq(game.area(), "mountain")


func test_a_run_begins_at_a_gate_and_ends_there() -> void:
	_walk("tea")
	_walk("valley")
	var gate: Array = World.area("valley")["gates"][0]["at"]
	game.hero.position = Fighter.land.footing(Terrain.pair(gate), 0.6)
	assert_eq(game.gate_near(), "bamboo")
	assert_true(game._turn_to())
	assert_true(game.ledger.visible)
	game.set_out("bamboo", 1, 7)
	assert_true(game.in_run())
	assert_eq(game._people.size(), 0)
	game.go_home()
	assert_eq(game.area(), "valley")


func test_a_task_from_its_first_word_to_its_reward() -> void:
	var record: HeroRecord = game.record
	assert_true(game._has_news("elder"))
	game.hero.position = game._people["elder"].position + Vector3(0, 0, 1.2)
	assert_eq(game.person_near(), "elder")
	assert_true(game._turn_to())
	assert_true(game.talk.open())
	await _answer(1)
	assert_false(game.talk.open())
	assert_true(record.story.tasks.is_empty())
	game.speak_to("elder")
	await _answer(0)
	assert_true(game.talk.open(), "and an answer to that")
	game.talk.cancel()
	assert_eq(int(record.story.tasks["road"]["step"]), 0)
	_walk("tea")
	assert_eq(int(record.story.tasks["road"]["step"]), 1)
	assert_true(game._has_news("innkeeper"))
	game.speak_to("innkeeper")
	await _answer(0)
	assert_eq(int(record.story.tasks["road"]["step"]), 2)
	record.runs["bamboo"] = 1
	record.story.happened("win", "bamboo", record)
	assert_eq(int(record.story.tasks["road"]["step"]), 3)
	_walk("village")
	var had: int = record.silver
	game.speak_to("elder")
	await _answer(0)
	assert_true(record.story.done.has("road"))
	assert_eq(record.silver, had + 80)
	assert_true(record.story.start("road", record).is_empty(), "only once")


func test_enemies_are_counted_and_old_deeds_too() -> void:
	var record: HeroRecord = game.record
	record.story.start("guests", record)
	for i: int in 11:
		record.story.happened("fell", "cutter", record)
	assert_true(record.story.tasks.has("guests"))
	record.story.happened("fell", "archer", record)
	assert_true(record.story.done.has("guests"))
	record.runs["bamboo"] = 1
	record.story.happened("visit", "tea", record)
	record.story.start("road", record)
	assert_eq(int(record.story.tasks["road"]["step"]), 1, "the teahouse was seen before")
	record.story.happened("talk", "innkeeper", record)
	assert_eq(int(record.story.tasks["road"]["step"]), 3, "and the valley won")


func test_it_is_saved() -> void:
	var record: HeroRecord = game.record
	record.story.start("road", record)
	record.story.act(["flag:met_monk"], record)
	record.area = "tea"
	var again: HeroRecord = Saves.read(Saves.write(record))
	assert_eq(again.area, "tea")
	assert_true(again.story.holds("flag:met_monk", again))
	assert_true(again.story.holds("task:road=0", again))
	assert_true(again.story.holds("!done:road", again))
	var old: Dictionary = record.to_data()
	old.erase("story")
	old["area"] = "nowhere"
	assert_eq(HeroRecord.from_data(old).area, "village")
	old["story"] = {"flags": 4, "seen": ["moon"], "tasks": {"road": {"step": 99}, "x": 1}, "done": [null]}
	var clean: Story = HeroRecord.from_data(old).story
	assert_eq(clean.seen.size() + clean.tasks.size() + clean.done.size(), 0)


func test_plans_from_other_games() -> void:
	assert_true(Journey.makes_sense({"area": "tea", "from": "village"}))
	assert_true(Journey.makes_sense({"area": "tea"}))
	for bad: Dictionary in [{"area": "moon"}, {"area": 4}, {"area": "tea", "from": 1}, {"area": "tea", "dungeon": "bamboo"}]:
		assert_false(Journey.makes_sense(bad), str(bad))


func test_the_map_and_the_book() -> void:
	game.record.story.start("road", game.record)
	game.ledger.open("way")
	game.ledger.open("map")
	var names: Array = game.ledger.find_children("*", "Button", true, false).map(func(one: Button) -> String: return one.text)
	assert_true(names.has("?"), str(names))
	game.ledger.cancel()
	assert_true(game.ledger.visible, "back to the travel page")
	assert_false(game.ledger.shows_map())
	game.ledger.close()
	game.open_map()
	assert_true(game.ledger.shows_map())
	game.ledger.cancel()
	assert_false(game.ledger.visible, "who came with the button of the map goes straight back")
	_walk("tea")
	game.walk_to("village")
	assert_eq(game.area(), "village")


func test_talking_can_be_closed() -> void:
	game.speak_to("elder")
	assert_true(game.back())
	assert_false(game.talk.open())


func test_bamboo_counts_for_a_task() -> void:
	game.record.story.start("bamboo", game.record)
	game.walk_to("grove")
	assert_eq(game.area(), "grove")
	var things: Breakables = game.things()
	for i: int in 40:
		things.strike(i, game.hero, Vector3.BACK, false)
	_run(0.3)
	assert_true(game.record.story.done.has("bamboo"))
