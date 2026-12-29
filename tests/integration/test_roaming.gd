extends GutTest
## Walking through a zone: who is there, what is uncovered, what the open spots give, and where one wakes up.

const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	World.grounds["shallows"] = 7
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	var hero: HeroRecord = HeroRecord.begin("Test", 0, "qingyan")
	World.forget("Test")
	game._on_chosen(0, hero)
	game.ledger.close()
	game.title.visible = false
	game.walk_to("shallows", "tea")


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _stand(at: Vector3) -> void:
	game.hero.position = at + Vector3(0, 0, 0.6)


func _beat(band: Band) -> void:
	for foe: Foe in band.foes.duplicate():
		if foe.alive():
			foe.fall()
			Events.felled.emit(foe)


## Until its members have come together.
func _go_to(band: Band) -> void:
	game.hero.position = band.spot + Vector3(0, 0, 14)
	for i: int in 90:
		if not band.here:
			game._process(STEP)
	game._process(STEP)
	game._process(STEP)


func test_only_who_is_near_exists() -> void:
	assert_not_null(game.zone)
	_run(1.0)
	assert_lt(game.foes.size(), 45)
	assert_eq(game.everyone.size(), game.foes.size() + 1)
	var far: Band = game.bands.filter(func(band: Band) -> bool: return not band.here)[0]
	_go_to(far)
	assert_true(far.here)
	assert_eq(far.foes.size(), far.kinds.size())
	for foe: Foe in far.foes:
		assert_eq(game.numbered[foe.number], foe)
		assert_true(foe.alive())
	game.hero.position = game.start_at
	_run(0.5)
	assert_eq(far.here, game.start_at.distance_to(far.spot) < Roaming.FAR)


func test_who_has_fallen_stays_away_and_the_others_come_back() -> void:
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.kinds.size() > 4 and one.spot.distance_to(game.start_at) > 80.0)[0]
	_go_to(band)
	var one: Foe = band.foes[1]
	one.fall()
	Events.felled.emit(one)
	game.hero.position = game.start_at
	band._be(Band.Mood.CALM)
	_run(0.5)
	assert_false(band.here)
	_go_to(band)
	assert_eq(band.foes.size(), band.kinds.size() - 1)
	var before: float = game.record.xp
	_beat(band)
	_run(0.2)
	assert_gt(game.record.xp, before)
	assert_true(band.gone)
	assert_eq(game.zone.my["felled"], band.kinds.size())
	game.walk_to("tea", "shallows")
	assert_null(game.zone)
	game.walk_to("shallows", "tea")
	assert_eq(game.zone.my["felled"], band.kinds.size(), "it is still the same ground")
	assert_true(game.bands.any(func(other: Band) -> bool: return other.gone and other.spot == band.spot), "and they stay away")


func test_friends_beat_a_band_out_of_sight() -> void:
	var band: Band = game.bands.filter(func(one: Band) -> bool: return not one.here)[-1]
	for i: int in band.kinds.size():
		game.on_death(band.first + i)
	assert_true(band.gone)
	assert_eq(game.all_fallen().size(), band.kinds.size())


func test_the_map_is_uncovered_on_the_way() -> void:
	_run(0.3)
	var first: float = game.zone.seen_share()
	assert_between(first, 0.001, 0.03)
	assert_false(game.zone.has_seen(Vector3(60, 0, 0)))
	game.hero.position = Vector3(60, 0, -4)
	_run(0.3)
	assert_true(game.zone.has_seen(Vector3(60, 0, 0)))
	assert_gt(game.zone.seen_share(), first)
	assert_not_null(game.map_veil())
	game.ledger.open("map")
	game.ledger.close()


func test_marks_are_where_one_wakes_up() -> void:
	game.hero.position = game.zone._mark(1)
	_run(0.4)
	assert_true(game.zone.my["marks"].has(1))
	game.hero.position = Vector3(60, 0, -4)
	game.hero.fall()
	_run(3.0)
	assert_true(game.hero.alive())
	assert_lt(game.hero.position.distance_to(game.zone._mark(1)), 4.0)
	assert_eq(game.area(), "shallows")


func test_every_piece_gives_what_it_should() -> void:
	var met: Dictionary[String, bool] = {}
	for ground: int in 12:
		World.grounds["shallows"] = ground
		game.walk_to("shallows", "tea")
		for i: int in game.zone.layout["spots"].size():
			var spot: Dictionary = game.zone.layout["spots"][i]
			if spot["act"].is_empty() or met.has(spot["piece"]):
				continue
			met[spot["piece"]] = true
			var at: Vector3 = Roaming._spot(spot["act"]["at"])
			for index: int in spot["bands"]:
				_go_to(game.bands[index])
				_stand(at)
				assert_true(game.zone.nearby().is_empty(), "%s waits until nobody is left" % spot["piece"])
				_beat(game.bands[index])
				game._process(STEP)
				game._process(STEP)
			_stand(at)
			var silver: int = game.record.silver
			var there: Dictionary = game.zone.nearby()
			assert_false(there.is_empty(), spot["piece"])
			(there["call"] as Callable).call()
			if spot["act"]["kind"] == "wager":
				assert_true(game.talk.open())
				game.zone.wager = i
				game.zone.left = 60.0
				game.zone._due = 0
				game.talk.hush()
				_run(0.1)
			elif spot["act"]["kind"] == "rescue":
				game.talk.cancel()
			assert_true(game.zone.my["used"].has(i), spot["piece"])
			if spot["act"].has("gives"):
				assert_gt(game.record.silver, silver, spot["piece"])
			else:
				assert_gt(game.hero.build.extra.get("damage", 0.0), 0.3)
				game.zone.blessed = 0.01
				_run(0.1)
				assert_lt(game.hero.build.extra.get("damage", 0.0), 0.3)
	assert_eq(met.size(), 5, "camp, cart, shrine, wager and perch: %s" % [met.keys()])


func test_leaders_stand_out() -> void:
	for id: String in StyleData.zones()["traits"]:
		var foe: Foe = Foe.make("hammerer")
		var plain: Foe = Foe.make("hammerer")
		foe.stand_out(id)
		assert_ne(foe.title(), plain.title())
		assert_eq(StyleData.enemies()["hammerer"]["speed"], plain.about["speed"], "the others stay as they are")
		foe.free()
		plain.free()


func test_leaders_help_those_around_them() -> void:
	var pair: Array[Foe] = [Foe.make("hammerer"), Foe.make("cutter")]
	for foe: Foe in pair:
		add_child_autofree(foe)
		foe.friends = pair
	var plain: float = pair[1].vigour()
	pair[0].stand_out("rousing")
	pair[0]._lead_on(0.1)
	assert_almost_eq(pair[1].vigour(), plain * 1.2, 0.001)
	pair[0].stand_out("mending")
	pair[1].health = 1.0
	pair[0]._lead_on(1.0)
	assert_gt(pair[1].health, 1.0)
	pair[0].position = Vector3(20, 0, 0)
	pair[1].health = 1.0
	pair[0]._lead_on(1.0)
	assert_eq(pair[1].health, 1.0, "too far away")
