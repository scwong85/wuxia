extends "res://tests/integration/chapter_four.gd"
## What happens on the way through the Bamboo Sea: seven things, each with a way of its own.


func _at(one: SetPiece, x: float, z: float) -> Vector3:
	return Fighter.land.footing(one.middle() + Vector2(x, z), 0.6)


func test_a_monkey_swaps_what_it_took() -> void:
	_sea()
	_clear_the_land()
	game.record.pouch["salve"] = 3
	game.record.remedy = "salve"
	game.record.silver = 100
	var apes: Monkeys = _play(Monkeys)
	_stand(_at(apes, 0, 2.2), 0.2)
	_until(func() -> bool: return apes.has_it() != "", 4.0)
	assert_eq(apes.has_it(), "salve")
	assert_eq(game.record.pouch["salve"], 2)
	_until(func() -> bool: return apes._trip < 0.0, 3.0)
	apes.did("strike")
	assert_eq(apes._stones.size(), 3, "stones for whoever goes for them")
	_until(func() -> bool: return apes._stones.is_empty(), 3.0)
	_stand(_at(apes, 0, 2.2), 0.1)
	assert_eq(_hand(), Words.say("Put down something shiny"))
	_until(func() -> bool: return apes.spent(), 3.0)
	assert_true(apes.spent())
	assert_eq(game.record.silver, 88)
	assert_eq(game.record.pouch["salve"], 4, "the one it took, and one from somebody else")


func test_the_bent_one_throws_raiders_away_and_the_hero_to_the_chest() -> void:
	_sea()
	var bent: BentOne = _play(BentOne)
	_stand(_at(bent, 2.2, 1.0), 0.3)
	assert_gt(bent.band().foes.size(), 2)
	var foe: Foe = bent.band().foes[0]
	foe.position = bent.place([0, 0])
	assert_eq(_hand(), Words.say("Cut through the rope"))
	assert_gt(bent.flung, 0)
	_until(func() -> bool: return not foe.alive(), 4.0)
	assert_false(foe.alive())
	_clear_the_land()
	_until(func() -> bool: return bent._up <= 0.0, 14.0)
	_stand(bent.place([0, 0]), 0.1)
	assert_eq(_hand(), Words.say("Cut the rope you're standing on"))
	_until(func() -> bool: return game.hero.leap == null, 4.0)
	_run(0.3)
	assert_almost_eq(game.hero.position.y, 8.4, 0.1, "no leap gets up there")
	assert_gt(8.4, Leap.CLIMB + 0.5)
	assert_false(game.zone.nearby().is_empty(), "the chest is within reach")


func test_shoots_come_up_under_whoever_steps_on_them() -> void:
	_sea()
	var shoots: Shoots = _play(Shoots)
	_stand(_at(shoots, 0, 9.5), 0.3)
	var foe: Foe = shoots.band().foes[0]
	var health: float = foe.health
	shoots._come_up(foe.position)
	assert_lt(foe.health, health)
	assert_gt(shoots.struck, 0)
	_clear_the_land()
	_stand(shoots._bumps[0]["at"], 0.05)
	assert_gt(float(shoots._bumps[0]["since"]), -0.5, "it wakes")
	game.hero.health = game.hero.most_health
	var struck: Array = [0]
	var seen: Callable = func(hit: Dictionary) -> void: struck[0] += int(hit["target"] == game.hero)
	Events.hit_landed.connect(seen)
	_run(Shoots.WARNS + 0.15)
	Events.hit_landed.disconnect(seen)
	assert_eq(struck[0], 1)
	_stand(_at(shoots, 0, 9.5), 7.0)
	assert_eq(float(shoots._bumps[0]["since"]), -1.0, "and sleeps again")


func test_one_stone_sets_the_hornets_on_the_camp() -> void:
	_sea()
	var nest: Hornets = _play(Hornets)
	_stand(_at(nest, 0, 11), 0.3)
	assert_eq(_hand(), Words.say("Throw a stone at the nest"))
	_until(func() -> bool: return nest.thrown, 2.0)
	var before: float = 0.0
	for foe: Foe in nest.band().foes:
		before += foe.health
	_run(5.0)
	var after: float = 0.0
	for foe: Foe in nest.band().foes:
		after += maxf(foe.health, 0.0) if foe.alive() else 0.0
		assert_true(foe.hushed or not foe.alive(), "they are busy")
	assert_lt(after, before * 0.75)
	_fell(nest.band())
	_run(0.5)
	assert_true(nest.spent())


func test_one_of_ten_stalks_is_hollow() -> void:
	_sea()
	_clear_the_land()
	var ten: HollowOne = _play(HollowOne)
	_stand(_at(ten, 0, 0), 0.2)
	var other: int = (ten.which + 3) % 10
	for i: int in [other, ten.which]:
		game.hero.position = ten._stalks[i].position + (ten.place([0, 0]) - ten._stalks[i].position).normalized() * 0.9
		assert_eq(_hand(), Words.say("Tap it"))
		assert_eq(_hand(), Words.say("Split this one"))
		assert_eq(ten.spent(), i == ten.which)
	assert_eq(ten.wrong, 1)


func test_rice_is_done_when_it_pops() -> void:
	_sea()
	_clear_the_land()
	var rice: RiceTube = _play(RiceTube)
	_stand(_at(rice, 0, 1.4), 0.3)
	assert_eq(_hand(), Words.say("Put some rice on"))
	_run(1.0)
	_hand()
	assert_eq(rice.failed, 1, "raw")
	_hand()
	_run(RiceTube.LATEST + RiceTube.WINDOW + 0.5)
	assert_eq(rice.failed, 2, "charcoal")
	_hand()
	_until(func() -> bool: return rice._popped, 12.0)
	_hand()
	assert_true(rice.spent())
	assert_eq(game.record.meal, "bamboorice")


func test_the_chair_follows_the_road_that_is_cut_for_it() -> void:
	_sea()
	_clear_the_land()
	var chair: RedSedan = _play(RedSedan)
	_stand(_at(chair, 0, 3.2), 1.0)
	assert_gt(chair.stalks_ahead() , 0, "stuck")
	assert_eq(chair.part, RedSedan.Part.STUCK)
	chair.stalk_fell(chair._chair.position - Vector3(3, 0, 0), Vector3.RIGHT, 7.0)
	assert_eq(chair.hits, 1)
	var cut: int = 0
	for cell: Vector2i in Fighter.land.canes.keys():
		var p: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * Terrain.CANE
		for gone: int in 15:
			if p.distance_to(Fighter.flat(RedSedan._on(chair._path, gone))) < 2.0:
				Fighter.land.canes.erase(cell)
				cut += 1
				break
	assert_gt(cut, 8, "there is a road to be cut")
	game.hero.position = chair._path[-1] + Vector3(0, 0, 3.0)
	assert_true(_until(func() -> bool: return chair.part == RedSedan.Part.THERE, 20.0))
	_until(func() -> bool: return game.talk.open(), 2.0)
	assert_eq(game._playing, "sedan")
	game.record.story.act(["flag:bride_asked"], game.record)
	game.talk.hush()
	game._end_scene()
	_run(0.5)
	assert_true(chair.spent())
	assert_not_null(chair._bride, "she walks")
	_run(3.0)
	assert_gt(chair._bride.position.distance_to(chair._chair.position), 2.0, "they can't keep up")
