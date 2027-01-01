extends "res://tests/integration/chapter_three.gd"
## The Book-Airing Cliff: under an umbrella, and down with nine chests.


func _cliff(step: int, flags: Array = [], tasks: Dictionary = {}) -> void:
	_later(["barefeet", "suspects", "blank"], "accused", step, ["mender_asked"] + flags)
	for id: String in tasks:
		game.record.story.tasks[id] = {"step": tasks[id], "count": 0}
	game.walk_to("cliff", "library")
	_run(0.3)


func _until(so: Callable, seconds: float, steady: bool = true) -> bool:
	for i: int in ceili(seconds / 0.1):
		if so.call():
			return true
		if steady:
			game.hero.health = game.hero.most_health
		_run(0.1)
	return so.call()


func test_an_umbrella_goes_where_it_is_steered() -> void:
	_cliff(5)
	_clear_the_land()
	var flight: UmbrellaFlight = _play(UmbrellaFlight)
	_stand(flight.place(flight._about["lies"]), 0.3)
	var from: Vector3 = game.hero.position
	(flight.at_hand()["call"] as Callable).call()
	assert_true(flight.busy())
	_until(func() -> bool: return not flight.busy(), 40.0)
	assert_lt(game.hero.position.y, from.y - 5.0)
	assert_gt(game.hero.position.z, from.z + 20.0)
	assert_null(game.hero.leap)


func _ropes(told: bool = false) -> RopeGuard:
	_cliff(6, ["cave_seen", "ropes_begun", "told/cliff/windlass", "told/cliff/windlass2", "told/cliff/noword"] + (["cliff_told"] if told else []))
	var guard: RopeGuard = _play(RopeGuard)
	for band: Band in game.bands:
		if not guard.has(band):
			band.gone = true
			game.take_away(band.scatter())
	_stand(guard.place([0, -3]), 0.5)
	return guard


func test_nine_chests_come_down_if_somebody_guards_them() -> void:
	var guard: RopeGuard = _ropes()
	assert_true(guard.busy())
	for i: int in 800:
		if guard.spent():
			break
		game.hero.health = game.hero.most_health
		if guard.blowing():
			for foe: Foe in guard._men():
				if foe.leap == null:
					game.hero.position = foe.position + Vector3(0, 0, -0.9)
					guard.did("strike")
					break
		_run(0.1)
	assert_true(guard.spent())
	assert_gt(guard.blown, 5)
	assert_gt(guard._saved(), 6)
	assert_true(_flag("chests_down"))
	assert_true(_flag("saved_%d" % guard._saved()))


func test_nobody_guards_them_and_it_still_ends() -> void:
	var guard: RopeGuard = _ropes(true)
	assert_eq(guard._saved(), 0)
	assert_true(_until(func() -> bool: return guard.spent(), 90.0))
	assert_lt(guard._saved(), 5)
	assert_gt(guard._saved(), -1)
	assert_true(_flag("chests_down"))


func test_the_dry_book_and_the_way_up() -> void:
	_later(["barefeet", "suspects", "blank"], "accused", 0)
	game.walk_to("library", "papercreek")
	_stand(Vector3(0, 0, 40), 0.4)
	await _listen()
	_stand(Vector3(0, 0, -11), 0.5)
	await _listen()
	assert_true(_flag("shu_taken"))
	await _speak("lib_steward", -1)
	assert_true(_flag("airing_known"))
	await _speak("aunt", -1)
	assert_true(_flag("aunt_cliff"))
	assert_true((game.record.gear + game.record.worn.values()).any(func(one: Dictionary) -> bool: return one.get("base", "") == "aunt_shoes"))
	await _speak("mender", 0)
	assert_true(_flag("cliff_told"))
	assert_eq(game.record.story.tasks["accused"]["step"], 4)


func test_she_sits_in_the_cave_and_they_go_back() -> void:
	_cliff(5, ["said_war"])
	_clear_the_land()
	_stand(Vector3(0, 60, -86), 0.5)
	await _listen()
	_run(0.5)
	await _listen()
	assert_true(_flag("cave_seen"))
	assert_true(_flag("told/cliff/word"))
	assert_false(_flag("told/cliff/noword"))
	_stand(Vector3(0, 60, -67), 0.6)
	await _listen()
	assert_true(_flag("ropes_begun"))


func test_one_foot() -> void:
	_later(["barefeet", "suspects", "blank"], "accused", 7, ["shu_taken", "shoes_given", "chests_down"])
	game.walk_to("library", "cliff")
	_stand(Vector3(0, 0, 9), 0.5)
	await _listen()
	assert_true(_flag("foot_shown"))
	assert_true(game.record.story.done.has("accused"))
	assert_true(game.record.story.tasks.has("fourroofs"))


func test_the_first_leap_of_a_fight_is_free() -> void:
	var item: Dictionary = Loot.named("aunt_shoes")
	assert_eq(Loot.name_of(item), "姑母的鞋")
	assert_gt(Loot.extra(item)["freeLeap"], 0.0)
	_cliff(5)
	_clear_the_land()
	var hero: Fighter = game.hero
	hero.build.extra["freeLeap"] = 1.0
	for fights: bool in [true, false]:
		hero.given_leap = fights
		hero.leap = null
		hero.leap_goal = hero.position + Vector3(0, 0, -3)
		hero.qi = 90.0
		var before: float = hero.qi
		hero._spring()
		assert_eq(hero.qi < before, not fights)
		assert_false(hero.given_leap)
