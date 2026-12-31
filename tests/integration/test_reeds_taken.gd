extends "res://tests/integration/chapter_two.gd"
## The forty walkers when something goes wrong: who is dragged off, and how one gets them back.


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
