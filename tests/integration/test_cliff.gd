extends "res://tests/integration/chapter_three.gd"
## The Book-Airing Cliff: up with the wind, down with nine chests.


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


func test_every_wind_carries_one_ledge_up() -> void:
	_cliff(5, ["race_seen"])
	_clear_the_land()
	var winds: Winds = game.zone.winds
	assert_gt(winds._drafts.size(), 12)
	for one: Dictionary in winds._drafts:
		var at: Vector3 = one["at"]
		var to: Vector3 = one["to"]
		_stand(at, 0.05)
		assert_almost_eq(game.hero.position.y, at.y, 0.1)
		assert_false(winds.at_hand().is_empty(), "no wind at %s" % at)
		(winds.at_hand()["call"] as Callable).call()
		_until(func() -> bool: return game.hero.leap == null, 3.0)
		_run(0.2)
		assert_lt(Fighter.flat(game.hero.position - to).length(), 0.8, "from %s" % at)
		assert_gt(game.hero.position.y, at.y + 9.0, "a whole ledge")


func test_the_way_to_the_top_hangs_together() -> void:
	_cliff(5)
	var reached: Dictionary = {0: true}
	for n: int in 6:
		var any: bool = game.zone.winds._drafts.any(func(one: Dictionary) -> bool: return roundi((one["at"] as Vector3).y / 10.0) == n and reached.has(n) and game.zone.winds._blows(one))
		assert_true(any, "ledge %d" % n)
		reached[n + 1] = any


func test_a_step_off_the_edge_hurts_a_little_and_a_leap_does_not() -> void:
	_cliff(5)
	_clear_the_land()
	var one: Dictionary = game.zone.winds._drafts[0]
	_stand(one["to"], 0.1)
	var hero: Fighter = game.hero
	hero.health = hero.most_health
	while Fighter.land.relief(Fighter.flat(hero.position)) > 5.0:
		hero.position.z += 0.2
	hero.position.z += 0.5
	_run(0.1)
	assert_not_null(hero.leap, "over the edge")
	_until(func() -> bool: return hero.leap == null, 3.0, false)
	_run(0.1)
	assert_eq(game.zone.winds.hard, 1)
	assert_gt(hero.health, hero.most_health * 0.9)


func test_nothing_lies_under_the_rock_or_on_its_edge() -> void:
	_cliff(5)
	for band: Band in game.bands:
		if band.about.get("called", false):
			continue
		var p: Vector2 = Fighter.flat(band.spot)
		var high: float = Fighter.land.relief(p)
		for turn: int in 8:
			assert_almost_eq(Fighter.land.relief(p + Vector2.from_angle(turn * TAU / 8.0) * 1.2), high, 0.1, "a band at the edge: %s" % p)


func test_the_girl_shows_her_way_and_can_be_beaten() -> void:
	_cliff(5)
	_clear_the_land()
	var race: CliffRace = _play(CliffRace)
	_stand(race._spot(0), 0.4)
	assert_false(race.at_hand().is_empty())
	(race.at_hand()["call"] as Callable).call()
	assert_true(race.running)
	assert_true(_until(func() -> bool: return race.lost > 0, 40.0))
	assert_true(_flag("race_seen"))
	assert_eq(game.zone.winds._drafts.filter(func(one: Dictionary) -> bool: return game.zone.winds._blows(one)).size(), game.zone.winds._drafts.size())
	_stand(race._spot(0), 0.3)
	(race.at_hand()["call"] as Callable).call()
	_run(0.3)
	_stand(race._spot(race._about["path"].size() - 1), 0.3)
	assert_true(race.spent())


func test_the_bridge_is_his_until_he_falls() -> void:
	_cliff(5)
	var bridge: SwingBridge = _play(SwingBridge)
	_stand(bridge.place(bridge._about["from"]) + Vector3(-2, 0, 0), 1.0)
	var he: Foe = bridge.man()
	assert_not_null(he)
	assert_gt(Fighter.flat(bridge.place([-9, 0])).distance_to(Fighter.flat(bridge.place([9, 0]))), Leap.REACH + 4.0, "nobody leaps over it")
	game.hero.position = Vector3(bridge.place([8, 0]).x, he.position.y, he.position.z)
	_run(0.2)
	assert_lt(game.hero.position.x, he.position.x, "nobody gets past him")
	var seen: Dictionary = {}
	for i: int in 50:
		_run(0.1)
		game.hero.health = game.hero.most_health
		seen[he.dull] = true
	assert_eq(seen.size(), 2, "now they tell, now they don't")
	var high: float = he.position.y
	assert_almost_eq(high, 30.0, 0.5)
	_fell(bridge.band())
	_run(0.5)
	assert_true(bridge.spent())
	game.hero.position = Vector3(bridge.place([8, 0]).x, high, bridge.middle().y)
	_run(0.2)
	assert_gt(game.hero.position.x, bridge.place([6, 0]).x)


func test_hold_the_rope() -> void:
	_cliff(5)
	var rope: HeldRope = _play(HeldRope)
	_stand(rope.place(rope._about["rope"]), 0.3)
	(rope.at_hand()["call"] as Callable).call()
	_until(func() -> bool: return rope.band().here, 4.0)
	assert_true(rope.band().here)
	game.hero.position += Vector3(2, 0, 0)
	_run(0.4)
	assert_lt(game.hero.position.distance_to(rope._at), 0.5, "the rope holds the hero too")
	_fell(rope.band())
	assert_false(rope.spent(), "he isn't up yet")
	assert_true(_until(func() -> bool: return rope.spent(), 16.0))


func test_the_eagle_takes_silver_once() -> void:
	_cliff(5)
	_clear_the_land()
	game.record.silver = 100
	var eagle: EagleNest = _play(EagleNest)
	_stand(eagle.place([0, 5]), 4.0)
	assert_true(eagle.took)
	assert_eq(game.record.silver, 70)
	_run(4.0)
	assert_eq(game.record.silver, 70)


func test_stones_fall_only_when_the_wind_drops() -> void:
	_cliff(5)
	_clear_the_land()
	var crack: StoneCrack = _play(StoneCrack)
	_stand(crack.place([0, 11]), 0.1)
	crack._time = 0.0
	crack._stones.clear()
	_run(StoneCrack.BLOWS - 0.3)
	assert_eq(crack._stones.size(), 0)
	_run(2.0)
	assert_gt(crack._stones.size() + crack.struck, 0)


func test_three_kites_go_home() -> void:
	_cliff(5, [], {"kites": 0})
	_clear_the_land()
	for id: String in ["kite_a", "kite_b", "kite_c"]:
		for i: int in game.zone.layout["spots"].size():
			if game.zone.layout["spots"][i]["piece"] != id:
				continue
			_stand(game.zone._place_of(i), 0.2)
			var can: Dictionary = game.nearby()
			assert_true(can.has("call"), "%s at %s, hero %s, fight %s, foes %s, used %s, talk %s" % [id, game.zone._place_of(i), game.hero.position, game.in_fight(), game.foes, game.zone.my["used"], game.talk.open()])
			if can.has("call"):
				(can["call"] as Callable).call()
				_run(0.2)
				await _listen()
			assert_true(_flag(id), id)
	assert_eq(game.record.story.tasks["kites"]["step"], 1)
	await _speak("kitemaker", -1)
	assert_true(game.record.story.done.has("kites"))
