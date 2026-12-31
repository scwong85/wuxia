extends "res://tests/integration/chapter_two.gd"
## The White Reeds of chapter two: what hides in them, the people who walk to the next town, and what else happens there.


func test_the_chapter_begins_after_the_first() -> void:
	_chapter_two("hanting")
	assert_true(game.record.story.done.has("watch"), "what came before has happened")
	assert_false(game.record.art(StyleData.schools()["hanting"]["styles"][1]).is_empty(), "the second style of the sect")
	assert_false(game.record.art(StyleData.schools()["hanting"]["inner"]).is_empty(), "and its 内功")
	assert_gte(game.record.level(), 7)
	assert_eq(_step("rice"), 0)
	_go(0, 8, 1.0)
	await _listen()
	assert_eq(_step("rice"), 1)
	for who: String in ["lib_steward", "yan", "shu"]:
		await _speak(who)
	assert_eq(_step("rice"), 2)
	game.walk_to("reeds", "library")
	_run(1.0)
	assert_eq(_step("rice"), 3)
	_go(1, -5, 0.5)
	await _speak("aunt")
	await _listen()
	if _step("rice") == 3:
		await _speak("aunt")
		await _listen()
	assert_true(game.record.story.done.has("rice"))
	assert_eq(_step("nexttown"), 0)


func test_the_road_there_opens_with_the_errand() -> void:
	_chapter_two()
	var way: Dictionary = World.area("library")["exits"].filter(func(one: Dictionary) -> bool: return one["to"] == "reeds")[0]
	assert_false(Story.all_hold(way["needs"], game.record))
	game.record.story.tasks["rice"] = {"step": 2, "count": 0}
	assert_true(Story.all_hold(way["needs"], game.record))


func test_reeds_hide_whoever_stands_in_them() -> void:
	_in_the_reeds()
	_clear_the_land()
	var things: Breakables = game.things()
	var deep: Vector3 = Vector3.INF
	for i: int in range(0, things._things.size(), 7):
		var at: Vector3 = things.spot(i)
		if things._things[i]["kind"] == "Rushes" and things.covers(at) and things.covers(at + Vector3(2, 0, 0)) and absf(at.x) < 120.0 and absf(at.z) < 80.0:
			deep = at
			break
	assert_ne(deep, Vector3.INF)
	var foe: Foe = Foe.make("raider", 1, 0)
	game.add_foe(foe)
	foe.position = deep
	_stand(deep + Vector3(9, 0, 0), 0.4)
	foe.position = deep
	_run(0.2)
	assert_true(foe.unseen, "state %d, covered %s" % [foe.state, foe.covered])
	assert_false(game.map_points().any(func(one: Dictionary) -> bool: return one["kind"] == "foe" and one["at"] == foe.position))
	game.hero.position = deep + Vector3(2.5, 0, 0)
	_run(0.2)
	assert_false(foe.unseen, "close by one sees them")
	game.hero.position = deep + Vector3(9, 0, 0)
	for i: int in things.near("Rushes", deep, 4.0):
		things.strike(i, game.hero, Vector3.RIGHT, true)
	_run(1.5)
	foe.position = deep
	_run(0.3)
	assert_false(things.covers(deep), "what is cut stays cut")
	assert_false(foe.unseen)


func test_the_ring_wakes_them() -> void:
	_in_the_reeds(["column_met"], 1)
	_clear_the_land()
	var march: March = _play(March)
	_stand(march.place([0, -26]), 12.0)
	assert_eq(march.at_hand(), {})
	assert_eq(march.in_ring(), -1.0, "they wait at the first post until it has been turned")
	for i: int in 3:
		_stand(march._posts[i].position + Vector3(0.6, 0, 0.6))
		assert_ne(march.at_hand(), {}, "post %d" % i)
		assert_eq(game.nearby().get("text", ""), Words.say("Turn the signpost"))
		march.at_hand()["call"].call()
		_run(0.3)
		assert_eq(march.at_hand(), {})
	assert_eq(_step("nexttown"), 3)
	for i: int in 800:
		if march.awake:
			break
		for foe: Foe in game.foes.duplicate():
			if is_instance_valid(foe) and foe.alive():
				foe.fall()
				Events.felled.emit(foe)
		game.hero.position = march.front() + Vector3(0, 0, 4)
		_run(0.25)
	assert_true(march.awake)
	assert_eq(march.count(), 40)
	assert_true(_flag("column_all"))
	assert_false(game.foes.any(func(foe: Foe) -> bool: return foe.alive()), "the raiders have run")
	assert_false(march._seated)
	await _listen()
	_run(0.2)
	assert_true(march._seated)
	assert_eq(_step("nexttown"), 4)
	_stand(World.person("feng")["at"][0] * Vector3.RIGHT + World.person("feng")["at"][1] * Vector3.BACK)
	await _speak("feng")
	_run(1.0)
	assert_true(game.record.story.done.has("nexttown"))
