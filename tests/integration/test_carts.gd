extends "res://tests/integration/chapter_two.gd"
## Three Carts of chapter two: both roads, what the friends of the hero do on them, and the two men named Luo.


func _on_the_road(short: bool, flags: Array) -> Carts:
	World.grounds["reeds"] = 5
	World.grounds["ridge"] = 5
	_chapter_two()
	var story: Story = game.record.story
	story.done.append_array(["rice", "nexttown", "unpaid"])
	story.flags.append_array(["valley_open", "luo_met", "luo_down", "luo_heard", "road_chosen", "road_short" if short else "road_long"] + flags)
	story.tasks["carts"] = {"step": 1 if short else 2, "count": 0}
	story.tasks["twoluo"] = {"step": 0, "count": 0}
	game.walk_to("reeds" if short else "ridge", "oldcamp")
	_run(0.3)
	return _play(Carts) as Carts


## Walks beside the carts to the end and does what they need. Enemies on the way are beaten as they come, until it is as it should be.
func _escort(it: Carts, seconds: float, until: Callable = func() -> bool: return false) -> void:
	var step: float = 0.5
	for i: int in int(seconds / step):
		if it.over or until.call():
			return
		game.hero.health = game.hero.most_health
		var beside: Vector3 = it.spot_of(1)
		game.hero.position = Fighter.land.footing(Fighter.flat(beside) + Vector2(1.4, 0.6), 9.0)
		if it.at_gap():
			for j: int in it.planks_needed():
				if it.planks & (1 << j) == 0:
					game.hero.position = it._plank(j)
			if it.planks == 3:
				game.hero.position = Fighter.land.footing(Terrain.pair(it._about["gap"]["edge"]), 0.6)
		var now: Dictionary = it.at_hand()
		if not now.is_empty() and (it.is_stuck() or it.at_gap() or not it.started or it.with_men()):
			now["call"].call()
		for foe: Foe in it._ours():
			if foe.position.distance_to(beside) < 15.0:
				foe.health = 0.0
				foe.fall()
		_run(step)


## Leaves out a quiet part of the road, and whoever waits there.
func _skip_to(it: Carts, metres: float) -> void:
	for i: int in it.bands():
		if float(it.band(i).about["after"]) < metres:
			it.band(i).paid = true
			it.band(i).gone = true
	it.head = metres


func test_the_short_road_with_big_luo() -> void:
	var it: Carts = _on_the_road(true, ["luo_asked"])
	assert_not_null(it)
	assert_true(it.on())
	_stand(it.front() + Vector3(0, 0, 2))
	assert_eq(it._men.size(), Carts.MEN)
	assert_eq(it.at_hand().get("text", ""), Words.say("Set off with the carts"))
	_skip_to(it, 56.0)
	_escort(it, 30.0, func() -> bool: return it.freed == 1)
	assert_eq(it.freed, 1, "lifted by hand")
	_skip_to(it, 196.0)
	_escort(it, 90.0)
	assert_true(it.over, "they arrive: %d of %d" % [it.head, it.long()])
	assert_eq(it.left(), 3)
	assert_true(_flag("carts_home"))
	assert_true(_flag("carts_3"))
	assert_eq(_step("carts"), 3)
	game.walk_to("library", "reeds")
	_run(1.0)
	await _speak("lib_steward")
	assert_true(game.record.story.done.has("carts"))
	assert_true(game.record.story.done.has("twoluo"))


func test_the_long_road_and_its_bridge() -> void:
	var it: Carts = _on_the_road(false, ["luo_sent", "column_all"])
	_stand(it.front() + Vector3(0, 0, 2))
	assert_true(it.with_shovels())
	assert_eq(it._men.size(), 0)
	var from: Vector3 = Fighter.land.footing(Vector2(9.0, -10.0), 0.6)
	var to: Vector3 = Fighter.land.landing(from, from - Vector3(8.5, 0, 0))
	assert_gt(to.x, 3.0, "nobody leaps over the gap")
	_skip_to(it, 53.0)
	_escort(it, 30.0, func() -> bool: return it.freed == 1)
	assert_eq(it.freed, 1, "the shovels dig it out")
	_skip_to(it, 94.0)
	_escort(it, 30.0, func() -> bool: return it.laid)
	assert_true(it.laid)
	_skip_to(it, 187.0)
	_escort(it, 60.0)
	assert_eq(it.freed, 2)
	assert_true(it.over, "they arrive: %d of %d" % [it.head, it.long()])
	assert_eq(_step("carts"), 3)
	var told: int = 0
	for i: int in it.bands():
		told += int(it.band(i).about.get("told", false) and not it.band(i).here)
	assert_eq(told, 3, "three of the ambushes never came")
	game.walk_to("library", "ridge")
	_run(1.0)
	await _speak("lib_steward")
	assert_true(game.record.story.done.has("twoluo"))


func test_the_bridge_stays_mended() -> void:
	_chapter_two()
	game.record.story.flags.append_array(["road_chosen", "road_long", "carts_home"])
	game.walk_to("ridge", "library")
	_run(1.0)
	var gap: Dictionary = Zone.piece("ridgecarts")["play"]["gap"]
	assert_gt(Fighter.land.surface(Terrain.pair(gap["solid"]["at"])), 0.0)


func test_nobody_gets_through_the_wall_and_a_cart_can_be_lost() -> void:
	var it: Carts = _on_the_road(true, ["luo_asked"])
	_stand(it.front() + Vector3(0, 0, 2))
	it.at_hand()["call"].call()
	while it._ours().is_empty() or not it.fights():
		_stand(it.spot_of(1) + Vector3(1.4, 0, 0))
	for i: int in 40:
		_stand(it.spot_of(1) + Vector3(1.4, 0, 0))
		if it._fitting() == Carts.Order.STAND:
			break
	it._call(Carts.Order.STAND)
	assert_eq(it.order, Carts.Order.STAND)
	var pushed: bool = false
	for i: int in 36:
		_stand(it.spot_of(1) + Vector3(1.4, 0, 0))
		if it._fitting() == Carts.Order.PUSH:
			var before: int = it._before_the_wall().size()
			it._call(Carts.Order.PUSH)
			pushed = before > 0 and it._ours().any(func(foe: Foe) -> bool: return foe.state == Fighter.Kind.BROKEN)
			break
	assert_true(pushed, "they stand before the shields, and are thrown down")
	it._baits[2].health = 0.5
	_stand(it.spot_of(1))
	assert_eq(it.left(), 2)
	it._baits[1].health = 0.5
	_stand(it.spot_of(0))
	it._baits[0].health = 0.5
	_stand(it.spot_of(0))
	assert_eq(it.left(), 1, "one always arrives")
	game.walk_to("oldcamp", "reeds")
	_run(0.3)
	game.walk_to("reeds", "oldcamp")
	_run(0.3)
	it = _play(Carts) as Carts
	assert_eq(it.left(), 1, "that is remembered")
	assert_true(it.started)


func test_after_a_fall_the_quest_shows_where_the_carts_stand() -> void:
	var it: Carts = _on_the_road(false, ["luo_sent", "column_all"])
	_stand(it.front() + Vector3(0, 0, 2))
	it.at_hand()["call"].call()
	_skip_to(it, 97.5)
	_stand(it.front() + Vector3(0, 0, 2))
	assert_true(it.at_gap())
	game.hero.position = it._plank(0)
	_run(0.2)
	it.at_hand()["call"].call()
	assert_eq(it.planks, 1)
	assert_eq(game.quest_spot("carts"), it._plank(1), "the other plank is next")
	game.zone.wake_up()
	_run(0.5)
	assert_eq(it.planks, 1, "what was found stays found")
	assert_eq(it._boards.map(func(one: Node3D) -> bool: return one.visible), [false, true])
	assert_eq(game.quest_spot("carts"), it._plank(1))
	game.hero.position = it._plank(1)
	_run(0.2)
	it.at_hand()["call"].call()
	assert_eq(it.planks, 3)
	assert_lt(game.quest_spot("carts").distance_to(Vector3(10.5, 0, -10)), 1.5)
	it.laid = true
	it.head = 120.0
	game.zone.wake_up()
	_run(0.5)
	assert_gt(game.hero.position.distance_to(it.front()), Carts.SEEN, "they are out of sight")
	assert_eq(game.quest_spot("carts"), it.front())
	assert_eq(game.quests().filter(func(one: Dictionary) -> bool: return one["id"] == "carts")[0]["text"], Words.say("The carts are waiting where you left them. Go back to them"))
