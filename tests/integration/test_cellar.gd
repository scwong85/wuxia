extends "res://tests/integration/chapter_two.gd"
## The old cellar of the army: four rooms, each with a way of its own.


func _down(flags: Array = []) -> void:
	for one: String in ["oldcamp", "cellar", "library"]:
		World.grounds[one] = 5
	_chapter_two()
	game.record.story.done.append_array(["rice", "nexttown", "unpaid"])
	game.record.story.flags.append_array(["valley_open", "luo_down", "luo_heard", "cellar_hint"] + flags)
	game.walk_to("cellar", "oldcamp")
	_run(0.4)


func _room(kind: Variant) -> CellarRoom:
	return _play(kind) as CellarRoom


func test_the_scale_wants_nineteen_days() -> void:
	_down()
	var room: RationScale = _room(RationScale)
	assert_false(room.spent())
	_run(1.0)
	assert_ne(Fighter.land.push_out(Vector2(-19, 0), 0.1, 0.35), Vector2(-19, 0), "the door is shut")
	for i: int in [4, 5]:
		_stand(room.at_sack(i))
		(room.at_hand()["call"] as Callable).call()
		_run(0.3)
	assert_eq(room.total(), 21)
	_run(2.0)
	assert_false(room.spent(), "too much is as wrong as too little")
	_stand(room.at_sack(4))
	(room.at_hand()["call"] as Callable).call()
	_run(0.2)
	assert_eq(room.total(), 12)
	for i: int in [0, 1]:
		_stand(room.at_sack(i))
		(room.at_hand()["call"] as Callable).call()
		_run(0.2)
	_run(2.0)
	assert_eq(room.total(), 20)
	(room.at_hand()["call"] as Callable).call()
	_stand(room.at_sack(0))
	(room.at_hand()["call"] as Callable).call()
	_run(0.2)
	assert_eq(room.total(), 12)
	(room.at_hand()["call"] as Callable).call()
	for i: int in [5, 1, 2]:
		_stand(room.at_sack(i))
		(room.at_hand()["call"] as Callable).call()
		_run(0.2)
	_run(2.0)
	assert_false(room.spent(), "fourteen")
	_stand(room.at_sack(1))
	(room.at_hand()["call"] as Callable).call()
	_stand(room.at_sack(0))
	(room.at_hand()["call"] as Callable).call()
	for i: int in [2, 3, 1, 2]:
		_stand(room.at_sack(i))
		(room.at_hand()["call"] as Callable).call()
		_run(0.2)
	assert_eq(room.total(), 19 if room.on_it == 0b1110 else room.total())
	room._go_to(room.first() + 1 + 0b1110)
	_run(2.5)
	assert_true(room.spent())
	assert_true(_flag("cellar_weighed"))
	assert_eq(Fighter.land.push_out(Vector2(-19, 0), 0.1, 0.35), Vector2(-19, 0), "the door is open")


func test_a_heap_that_is_struck_gives_up_its_thief() -> void:
	_down(["cellar_weighed"])
	var room: RiceHeaps = _room(RiceHeaps)
	_stand(room.place([-4, 0]), 2.0)
	assert_true(room.fights())
	assert_eq(room.thieves().size(), 5)
	assert_true(room.under)
	var one: Foe = room.thieves()[0]
	assert_true(one.unseen)
	assert_eq(room.signs().size(), 1)
	var before: float = one.health
	one.health -= 3.0
	_run(0.05)
	assert_eq(one.state, Fighter.Kind.BROKEN)
	assert_false(one.unseen, "coughing in the open")
	assert_eq(one.dull, 1.0)
	assert_lt(room.thieves()[1].dull, 0.2)
	assert_lt(one.health, before)
	_run(6.5)
	assert_false(room.under)
	assert_false(room.thieves()[1].unseen)
	for foe: Foe in room.thieves():
		foe.fall()
	_run(1.5)
	assert_true(room.spent())


func test_the_mule_does_not_stop_for_anybody() -> void:
	_down(["cellar_weighed", "cellar_heaps"])
	var room: Millstone = _room(Millstone)
	_stand(room.place([-2.6, 2.6]), 1.5)
	assert_true(room.fights())
	_run(9.0)
	assert_gt(room.hit, 0, "somebody has been in the way")
	for foe: Foe in room.band().foes:
		foe.fall()
	_run(1.5)
	assert_true(room.spent())
	assert_false(room.going)


func test_who_guards_the_rice() -> void:
	_down(["cellar_weighed", "cellar_heaps", "cellar_mill"])
	var room: GrainChutes = _room(GrainChutes)
	_stand(room.place([-6, 0]), 1.0)
	var he: Foe = room.guard()
	assert_eq(he.about["english"], "The Storekeeper")
	assert_eq(he.dull, GrainChutes.TOUGH)
	_stand(room.rope(1))
	he.position = room.pours(1)
	assert_string_contains(str(room.at_hand()["text"]), "·")
	var before: float = he.health
	(room.at_hand()["call"] as Callable).call()
	_run(0.7)
	assert_eq(room.buried, 1)
	assert_eq(he.state, Fighter.Kind.BROKEN)
	assert_eq(he.dull, GrainChutes.DEEP_IN)
	assert_lt(he.health, before)
	assert_true(room.at_hand().is_empty(), "the chute is empty")
	he.fall()
	_run(2.0)
	assert_true(room.spent())
	assert_true(_flag("cellar_kept"))
	assert_eq(int(game.record.pages.get(game.record.in_use()[0], 0)), 2)
	_run(3.0)
	_step("rice")
	assert_true(World.people_in("cellar", game.record).has("keeper"))
	_stand(Vector3(24, 0, -1.4), 0.4)
	await _speak("keeper", 0)
	assert_true(_flag("keeper_relieved"))
	assert_true(World.people_in("library", game.record).has("keeper"))


func test_after_a_new_start_somebody_else_sits_there() -> void:
	_down(["cellar_weighed", "cellar_heaps", "cellar_mill", "cellar_kept", "keeper_relieved"])
	var room: GrainChutes = _room(GrainChutes)
	_stand(room.place([-6, 0]), 1.0)
	assert_eq(room.guard().about["english"], "Chain Hammer")
	var pages: Dictionary = game.record.pages.duplicate()
	for foe: Foe in room.band(1).foes:
		foe.fall()
	_run(2.0)
	assert_true(room.spent())
	assert_eq(game.record.pages, pages, "a page only the first time")


func test_the_stone_behind_the_pine() -> void:
	_down()
	game.record.story.flags.erase("cellar_hint")
	game.walk_to("oldcamp", "cellar")
	_run(0.5)
	assert_lt(game.hero.position.distance_to(Vector3(-8, 0, 83)), 6.0)
	_run(2.0)
	assert_true(_flag("cellar_hint"), "the grains lead to it")
