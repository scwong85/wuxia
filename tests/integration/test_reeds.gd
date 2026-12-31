extends "res://tests/integration/test_library.gd"
## The White Reeds of chapter two: what hides in them, the people who walk to the next town, and what else happens there.


# The tests of the library run in their own file.
func test_the_way_to_the_ferry_and_back() -> void:
	pass_test("")


func test_nobody_gets_stuck_when_the_ice_breaks() -> void:
	pass_test("")


func test_the_ship_and_the_kitchen() -> void:
	pass_test("")


func test_the_house_is_full_of_people() -> void:
	pass_test("")


func _chapter_two(school: String = "qingyan") -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	Chapters.begin("two", hero)
	hero.story.ahead.clear()
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(1.0)


func _in_the_reeds(flags: Array = [], step: int = -1) -> void:
	World.grounds["reeds"] = 5
	_chapter_two()
	game.record.story.flags.append_array(flags)
	if step >= 0:
		game.record.story.tasks["nexttown"] = {"step": step, "count": 0}
		game.record.story.done.append("rice")
	game.walk_to("reeds", "library")
	_run(0.5)


func _flag(id: String) -> bool:
	return game.record.story.flags.has(id)


func _play(kind: Variant) -> SetPiece:
	for one: SetPiece in game.zone.plays:
		if is_instance_of(one, kind):
			return one
	return null


func _stand(at: Vector3, seconds: float = 0.2) -> void:
	game.hero.position = at
	_run(seconds)


func _clear_the_land() -> void:
	for band: Band in game.bands:
		if not band.about.has("wave"):
			band.gone = true
			game.take_away(band.scatter())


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


func test_raiders_drag_some_of_them_off_when_nobody_helps() -> void:
	_in_the_reeds(["column_met", "post_one", "ring_closed"], 3)
	_clear_the_land()
	var march: March = _play(March)
	var seals: Dictionary = {}
	for i: int in 800:
		if march.awake:
			break
		game.hero.health = game.hero.most_health
		game.hero.position = march.place([0, 0])
		_run(0.25)
		for one: Dictionary in march.signs():
			seals[one["seal"]] = one["text"]
	assert_true(march.awake, "it goes on all the same")
	assert_lt(march.count(), 40)
	assert_true(seals.has("打"), "a sign over the raider says what to do")
	assert_gte(march.count(), March.FEWEST)
	assert_false(_flag("column_all"))
	assert_eq(_play(Captives).many(), mini(march.lost, Captives.MOST_SEEN))


func test_those_who_were_taken() -> void:
	_in_the_reeds(["column_awake", "column_lost_2", "feng_told"])
	_clear_the_land()
	assert_eq(_play(Captives)._who.size(), 0)
	game.record.story.done.append("nexttown")
	assert_true(Story.all_hold(World.words_of("feng", game.record)["if"], game.record))
	game.record.story.act(["start:taken"], game.record)  # from Feng, also for those who finished the quest before this one was there
	assert_ne(game.quest_spot("taken"), Vector3.INF)
	var them: Captives = _play(Captives)
	them.band().gone = false
	_stand(them.post() + Vector3(0, 0, 1.6), 0.5)
	assert_eq(them._who.size(), 2)
	assert_false(them.fights(), "one can get there without being seen")
	for i: int in 2:
		assert_eq(game.nearby().get("text", ""), Words.say("Cut the rope"))
		them.at_hand()["call"].call()
		_run(0.3)
	assert_eq(them.at_hand(), {})
	assert_eq(them.freed(), 2)
	assert_false(them.home)
	for i: int in 40:
		game.hero.health = game.hero.most_health
		_stand(them.place([0, 0]), 0.25)
		if them.band().foes.any(func(foe: Foe) -> bool: return foe.state == Fighter.Kind.BROKEN):
			break
	assert_true(them.band().foes.any(func(foe: Foe) -> bool: return foe.state == Fighter.Kind.BROKEN), "a shovel came down")
	for foe: Foe in them.band().foes.duplicate():
		if foe.alive():
			foe.fall()
			Events.felled.emit(foe)
	_run(2.0)
	assert_true(them.home)
	assert_true(_flag("column_brought"))
	assert_eq(_step("taken"), 1)
	_stand(World.person("feng")["at"][0] * Vector3.RIGHT + World.person("feng")["at"][1] * Vector3.BACK)
	await _speak("feng")
	_run(1.0)
	assert_true(game.record.story.done.has("taken"))
	assert_true(_flag("column_all"))


func test_an_unturned_post_only_costs_time() -> void:
	_in_the_reeds(["column_met", "post_one"], 2)
	_clear_the_land()
	var march: March = _play(March)
	_stand(march.place([0, -20]), 50.0)
	var far: Vector2 = Terrain.pair(Zone.piece("reedmarch")["play"]["posts"][1]["wrong"][1])
	assert_true(Array(march._trail).any(func(at: Vector2) -> bool: return at.distance_to(march.middle() + far) < 0.1), "they went the wrong way round")
	assert_true(march.busy())
	assert_eq(march.gone_round, 0)


func test_the_scarecrow_that_breathes() -> void:
	for right: bool in [true, false]:
		_in_the_reeds()
		var play: Scarecrows = _play(Scarecrows)
		_stand(play.place([0, 0]), 0.5)
		assert_false(play.band().here, "they lie in wait")
		var which: int = play._breathes if right else (play._breathes + 1) % 7
		var there: PackedInt32Array = game.things().near("Scarecrow", play.place(play._about["spots"][which]), 0.6)
		assert_eq(there.size(), 1)
		var silver: int = game.record.silver
		game.things().strike(there[0], game.hero, Vector3.RIGHT, true)
		_run(3.0)
		assert_true(play.spent())
		assert_eq(play.band().here, not right)
		if right:
			assert_gt(game.record.silver, silver)
		World.forget(game.record.name)


func test_hide_and_seek() -> void:
	_in_the_reeds()
	_clear_the_land()
	var play: HideAndSeek = _play(HideAndSeek)
	for i: int in 3:
		assert_false(play.spent())
		_stand(play.place(play._about["spots"][i]) + Vector3(0.5, 0, 0), 3.0)
	assert_true(play.spent())


func test_the_fourth_mallet() -> void:
	_in_the_reeds()
	_clear_the_land()
	var play: MatBeat = _play(MatBeat)
	_stand(play.place([0, 1.9]), 0.5)
	assert_ne(play.at_hand(), {})
	play.at_hand()["call"].call()
	for i: int in 200:  # whoever only strikes gets nowhere
		play.did("strike")
		_run(0.1)
	assert_false(play.spent())
	for i: int in 3000:
		if play.spent():
			break
		if play.off() < 0.04:
			play.did("strike")
		_run(1.0 / 60.0)
	assert_true(play.spent())


func test_a_gap_stops_the_fire() -> void:
	for cut: bool in [false, true]:
		_in_the_reeds()
		_clear_the_land()
		var play: ReedFire = _play(ReedFire)
		_stand(play.place([0, 3]), 0.3)
		assert_true(play.busy())
		if cut:
			for i: int in play._all:
				if absf(game.things().spot(i).z - play.place([0, 3]).z) < 1.5:
					game.things().strike(i, game.hero, Vector3.RIGHT, true)
		var silver: int = game.record.silver
		game.hero.position = play.place([10, 8])
		for i: int in 200:
			if play.spent():
				break
			_run(0.25)
		assert_true(play.spent())
		assert_eq(play._lost, not cut)
		assert_eq(game.record.silver > silver, cut)
		World.forget(game.record.name)


func test_the_peddler_with_clean_shoes() -> void:
	_in_the_reeds()
	assert_true(game._people.has("clean_man"))
	game.record.story.flags.append("clean_robbed")
	game._after_talk([])
	assert_false(game._people.has("clean_man"))
