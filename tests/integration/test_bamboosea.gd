extends "res://tests/integration/chapter_four.gd"
## The Bamboo Sea: stalks that fall the way they are struck, and the gullies that only an old one bridges.


func test_every_gully_can_be_bridged_and_none_can_be_leapt() -> void:
	_sea()
	_clear_the_land()
	assert_eq(_stalks()._crossings.size(), 6)
	for i: int in _stalks()._crossings.size():
		var one: Dictionary = _stalks()._crossings[i]
		assert_gt(float(one["wide"]), Leap.REACH * 1.35 + 0.5, "wider than any leap, also with the aunt's shoes")
		assert_eq(_stalks()._standing(i).size(), 6, "three on each side")
		var side: int = 3 * (i % 2)
		var stalk: Dictionary = one["stalks"][side + 1]
		var at: Vector2 = stalk["at"]
		var over: Vector2 = stalk["over"]
		_stand(Vector3(at.x - over.x * 1.6, 0, at.y - over.y * 1.6), 0.05)
		_cut(_stalks()._thing(stalk), over)
		var time: float = 0.0
		while not _stalks().crossed(i) and time < 6.0:
			_run(0.1)
			time += 0.1
		assert_true(_stalks().crossed(i), "crossing %d" % i)
		assert_lt(time, 2.6, "it does not take its time, crossing %d took %.1f" % [i, time])
		for share: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var p: Vector2 = at + over * lerpf(0.4, float(one["wide"]) + 2.4, share)
			assert_false(Fighter.land.over_water(p, 0.4), "crossing %d at %.2f" % [i, share])


func test_a_stalk_falls_the_way_it_is_struck_and_on_whoever_stands_there() -> void:
	_sea()
	var foe: Foe = null
	for band: Band in game.bands:
		if band.about["foes"].has("raider") and not band.about.get("hidden", false):
			_stand(Vector3(band.about["at"][0], 0, float(band.about["at"][1]) + 9.0), 0.1)
			if not band.foes.is_empty():
				foe = band.foes[0]
				break
	assert_not_null(foe)
	var before: float = foe.health
	_stalks()._strike(foe.position - Vector3(3, 0, 0), Vector3.RIGHT, 7.0, false)
	assert_almost_eq(foe.health, before - foe.most_health * Stalks.LIGHT, 1.0)
	var hit: int = _stalks().felled
	assert_gt(hit, 0)
	_stalks()._strike(foe.position - Vector3(3, 0, 0), Vector3.RIGHT, 7.0, false)
	assert_almost_eq(foe.health, before - foe.most_health * Stalks.LIGHT, 1.0, "not twice in a moment")
	assert_eq(_stalks().felled, hit)


func test_cutting_opens_a_path_and_nobody_walks_through_a_thicket() -> void:
	_sea()
	_clear_the_land()
	var cell: Vector2i = Fighter.land.canes.keys()[0]
	assert_gt(Fighter.land.canes.size(), 8000)
	var p: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * Terrain.CANE
	assert_ne(Fighter.land.push_out(p, 0.0, 0.4), p)
	var there: PackedInt32Array = game.things().near("Cane", Vector3(p.x, 0, p.y), 0.7)
	assert_false(there.is_empty())
	_stand(Vector3(p.x, 0, p.y - 2.0), 0.05)
	_cut(there[0], Vector2(0, 1))
	_run(0.1)
	assert_false(Fighter.land.canes.has(cell))


func test_old_stalks_cut_for_nothing_grow_again() -> void:
	_sea()
	_clear_the_land()
	var one: Dictionary = _stalks()._crossings[0]
	for stalk: Dictionary in one["stalks"]:
		_cut(_stalks()._thing(stalk), -(stalk["over"] as Vector2))
	_run(1.0)
	assert_false(_stalks().crossed(0))
	assert_eq(_stalks()._standing(0).size(), 0)
	_run(Stalks.GROWS + 0.5)
	assert_eq(_stalks()._standing(0).size(), 6, "nobody can get stuck")


func test_the_stone_bridge_is_reached_only_over_a_gully() -> void:
	_sea()
	assert_eq(game.zone.layout["spots"].filter(func(one: Dictionary) -> bool: return one.has("play")).size(), 9)
	for spot: Dictionary in game.zone.layout["spots"]:
		var at: Vector2 = Terrain.pair(spot["at"])
		assert_false(Fighter.land.over_water(at, 0.5) and not spot["piece"].begins_with("bridge_"), spot["piece"])


func test_the_aunt_has_her_stand_and_the_way_home_is_open() -> void:
	_sea()
	assert_true(game._people.has("aunt"))
	assert_true(game._people.has("guchi"))
	assert_true(game.followers.any(func(one: Follower) -> bool: return one.id == "shu"))


func test_no_leap_leads_to_the_bridge_before_a_stalk_has_fallen() -> void:
	_sea()
	var land: Terrain = Fighter.land
	land.canes.clear()  # as if everything else was cut
	var ways: Array[Vector3] = [land.footing(Vector2(-126, 104), 0.0)]
	var known: Dictionary[Vector2i, bool] = {}
	var next: int = 0
	while next < ways.size():
		var from: Vector3 = ways[next]
		next += 1
		for i: int in 8:
			for far: float in [2.0, 5.5]:
				var there: Vector3 = land.landing(from, from + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 8.0), true)
				var cell: Vector2i = Vector2i(roundi(there.x / 1.5), roundi(there.z / 1.5)) if there != Vector3.INF else Vector2i.ZERO
				if there != Vector3.INF and not known.has(cell) and not land.wet(Vector2(there.x, there.z), there.y):
					known[cell] = true
					ways.append(there)
	assert_gt(ways.size(), 1000)
	var bridge: Vector2 = Vector2(-67.4, -3)
	assert_true(ways.all(func(one: Vector3) -> bool: return Vector2(one.x, one.z).distance_to(bridge) > 12.0))
