extends "res://tests/integration/test_library.gd"
## The Old Camp Valley of chapter two: sentries who see what they see, the ways in, Big Luo and his flags, and what else happens there.


# The tests of the library run in their own file.
func test_the_way_to_the_ferry_and_back() -> void:
	pass_test("")


func test_nobody_gets_stuck_when_the_ice_breaks() -> void:
	pass_test("")


func test_the_ship_and_the_kitchen() -> void:
	pass_test("")


func test_the_house_is_full_of_people() -> void:
	pass_test("")


func _in_the_valley(flags: Array = [], step: int = 1) -> void:
	World.grounds["oldcamp"] = 5
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, "qingyan")
	Chapters.begin("two", hero)
	hero.story.ahead.clear()
	hero.story.tasks.erase("rice")
	hero.story.done.append_array(["rice", "nexttown"])
	hero.story.flags.append("valley_open")
	hero.story.flags.append_array(flags)
	hero.story.tasks["unpaid"] = {"step": step, "count": 0}
	hero.area = "oldcamp"
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(0.5)


func _flag(id: String) -> bool:
	return game.record.story.flags.has(id)


func _play(kind: Variant) -> SetPiece:
	for one: SetPiece in game.zone.plays:
		if is_instance_of(one, kind):
			return one
	return null


func _stand(x: float, z: float, seconds: float = 0.2) -> void:
	game.hero.position = Fighter.land.footing(Vector2(x, z), 9.0)
	game.hero.leap = null
	_run(seconds)


## The band of the camp that is made of these and lies nearest to here.
func _near(x: float, z: float) -> Band:
	var best: Band = null
	for band: Band in game.bands:
		if band.about.get("camp", false) and (best == null or Vector2(band.about["at"][0], band.about["at"][1]).distance_to(Vector2(x, z)) < Vector2(best.about["at"][0], best.about["at"][1]).distance_to(Vector2(x, z))):
			best = band
	return best


func test_the_road_there_opens_after_the_walkers() -> void:
	World.grounds["reeds"] = 5
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, "qingyan")
	Chapters.begin("two", hero)
	hero.story.ahead.clear()
	hero.story.tasks.erase("rice")
	hero.story.done.append_array(["rice", "nexttown"])
	hero.area = "reeds"
	game._on_chosen(0, hero)
	game.title.visible = false
	_go(2, 2, 1.0)
	assert_eq(_step("unpaid"), 0)
	game.hero.position = Vector3(147.5, 0, 12)
	_run(2.0)
	assert_eq(game.area(), "oldcamp")
	assert_eq(_step("unpaid"), 1)


func test_a_sentry_sees_what_is_painted_on_the_ground() -> void:
	_in_the_valley()
	_stand(-10, 58, 3.0)
	var gate: Band = _near(0, 38)
	assert_true(gate.here)
	var foe: Foe = gate.foes[0]
	assert_eq(foe.stance(), "hold_tall", "nobody stands on guard for hours in a fighting stance")
	var watch: Watch = game.zone.watch
	assert_true(watch.sees(foe, foe.position + foe.facing() * 6.0))
	assert_false(watch.sees(foe, foe.position + foe.facing() * 12.0), "not so far")
	assert_false(watch.sees(foe, foe.position - foe.facing() * 3.0), "nor behind")
	assert_false(watch.sees(foe, foe.position + foe.facing() * 5.0 + Vector3.UP * 2.4), "nor up there")
	game.hero.position = foe.position - foe.facing() * 2.0
	var before: float = foe.health
	HitResolver.land(game.hero, foe, StyleData.find_move(game.hero.style()["chain"][0]), foe.facing(), true, game.hero.style()["chain"][0], 0)
	var first: float = before - foe.health
	before = foe.health
	_run(0.1)
	assert_eq(gate.mood, Band.Mood.FIGHT)
	foe.state = Fighter.Kind.FREE
	HitResolver.land(game.hero, foe, StyleData.find_move(game.hero.style()["chain"][0]), foe.facing(), true, game.hero.style()["chain"][0], 0)
	assert_gt(first, (before - foe.health) * 1.7, "the first blow counts more")


func test_walls_and_terraces_end_what_they_see() -> void:
	_in_the_valley()
	assert_almost_eq(Watch.reach(Vector2(0, 38), Vector2(0, 1), 11.0, 0.0), 11.0, 0.01)
	assert_lt(Watch.reach(Vector2(20, 40), Vector2(0, -1), 11.0, 0.0), 7.0, "the palisade")
	assert_lt(Watch.reach(Vector2(14, -14), Vector2(0, 1), 11.0, 2.7), 8.5, "the edge of the terrace")


func test_who_is_seen_hears_the_gong() -> void:
	_in_the_valley()
	_stand(0, 48, 3.0)
	var gate: Band = _near(0, 38)
	var watch: Watch = game.zone.watch
	for i: int in 60:
		game.hero.position = gate.foes[0].position + gate.foes[0].facing() * 5.0
		_run(0.1)
		if gate.mood == Band.Mood.FIGHT:
			break
	assert_eq(gate.mood, Band.Mood.FIGHT)
	assert_between(watch.gong_in(), 6.0, 8.0)
	assert_string_contains(game.zone.status(), Words.say("They've seen you. The gong in %d") % ceili(watch.gong_in()))
	for i: int in 60:
		game.hero.position = Vector3(0, 0, 46)
		_run(0.2)
	assert_true(game.bands.any(func(band: Band) -> bool: return band.alarm > 0.0 and band != gate), "somebody comes")
	assert_lte(game.bands.filter(func(band: Band) -> bool: return band.alarm > 0.0).size(), 2)


func test_a_gong_that_is_not_struck_in_time() -> void:
	_in_the_valley()
	_stand(0, 48, 3.0)
	var gate: Band = _near(0, 38)
	gate.notice()
	_run(3.0)
	_beat_band(gate)
	_run(8.0)
	assert_false(game.bands.any(func(band: Band) -> bool: return band.alarm > 0.0))


func _beat_band(band: Band) -> void:
	for foe: Foe in band.foes.duplicate():
		if foe.alive():
			foe.fall()
			Events.felled.emit(foe)


func test_the_password() -> void:
	_in_the_valley()
	var talk: Overheard = _play(Overheard)
	_stand(44, 14, 2.5)
	for i: int in 100:
		game.hero.position = Fighter.land.footing(Vector2(44, 13.4), 3.0)
		_run(0.2)
		if talk.spent():
			break
	assert_true(talk.spent())
	assert_true(_flag("valley_word"))
	assert_eq(_near(44, 8).mood, Band.Mood.CALM, "and nobody has noticed")
	_stand(0, 48, 3.0)
	var gate: Band = _near(0, 38)
	for i: int in 80:
		game.hero.position = gate.foes[0].position + gate.foes[0].facing() * 4.0
		_run(0.1)
		if not game.zone.at_hand().is_empty():
			break
	assert_false(game.zone.at_hand().is_empty())
	game.zone.at_hand()["call"].call()
	for i: int in 30:
		game.hero.position = gate.foes[0].position + gate.foes[0].facing() * 3.0
		_run(0.1)
	assert_eq(gate.mood, Band.Mood.CALM, "they let one pass")


func test_logs_hit_whoever_is_below() -> void:
	_in_the_valley()
	var logs: LogRoll = _play(LogRoll)
	_stand(14, -10, 2.0)
	assert_false(logs.at_hand().is_empty())
	var patrol: Band = _near(-50, 8)
	patrol.spot = Fighter.land.footing(Vector2(14, 8), 3.0)
	for i: int in 60:
		_run(0.1)
		if patrol.here and patrol.mood == Band.Mood.CALM:
			break
	for i: int in patrol.foes.size():
		patrol.foes[i].position = Fighter.land.footing(Vector2(12.4 + i * 1.6, 6), 3.0)
	assert_gte(logs.under(), 2)
	var all: float = patrol.foes.reduce(func(sum: float, foe: Foe) -> float: return sum + foe.health, 0.0)
	logs.at_hand()["call"].call()
	_run(3.0)
	assert_lt(patrol.foes.reduce(func(sum: float, foe: Foe) -> float: return sum + foe.health, 0.0), all)
	assert_true(logs.spent())
	assert_almost_eq(Fighter.land.relief(Vector2(14, 6)), 1.35, 0.01)


func test_one_at_a_time() -> void:
	_in_the_valley()
	var ring: Bouts = _play(Bouts)
	_stand(62, 78, 1.5)
	assert_false(ring.at_hand().is_empty())
	ring.at_hand()["call"].call()
	for bout: int in 3:
		assert_eq(ring.bout, bout + 1)
		for i: int in 40:
			_run(0.1)
			if ring.band(bout).here:
				break
		assert_eq(ring.band(bout).foes.size(), 1)
		assert_eq(game.bands.filter(func(band: Band) -> bool: return band.here and ring.has(band) and band.up()).size(), 1, "nobody interferes")
		_run(1.0)
		_beat_band(ring.band(bout))
		_run(Bouts.REST + 1.5)
	assert_true(ring.spent())


func test_thirty_paces() -> void:
	_in_the_valley()
	var paces: Paces = _play(Paces)
	_stand(-36, 79.4, 0.5)
	assert_false(paces.at_hand().is_empty())
	paces._read()
	await _listen()
	_run(0.2)
	assert_eq(paces.stage, 1)
	paces.at_hand()["call"].call()
	assert_false(paces.spent(), "not here")
	game.hero.position = paces.turning()
	_run(0.2)
	assert_eq(paces.stage, 2)
	paces.at_hand()["call"].call()
	assert_false(paces.spent())
	game.hero.position = paces.goal() + Vector3(0.6, 0, 0)
	_run(0.2)
	paces.at_hand()["call"].call()
	assert_true(paces.spent())
	assert_true(_flag("cellar_hint"))


## Up to the tent, and until he says his first words.
func _before_luo(flags: Array = []) -> LuoFight:
	_in_the_valley(flags)
	var fight: LuoFight = _play(LuoFight)
	_stand(0, -56, 2.5)
	assert_eq(fight.band().mood, Band.Mood.CALM, "he has something to say first")
	await _listen()
	assert_true(_flag("luo_met"))
	assert_eq(_step("unpaid"), 2)
	_run(1.0)
	return fight


func _until(fight: LuoFight, part: LuoFight.Part) -> void:
	for i: int in 200:
		if fight.part == part:
			return
		game.hero.position = fight.centre() + Vector3(0, 0, 3)
		_run(0.1)
	fail_test("never came to %d" % part)


func test_flags_struck_in_time_turn_every_order_round() -> void:
	var fight: LuoFight = await _before_luo()
	assert_eq(fight._men.size(), LuoFight.MEN)
	assert_false(game.bands.any(func(band: Band) -> bool: return band.about.get("ringmen", false) and band.here), "they are the ring now")
	for number: int in LuoFight.FLOORS.size():
		_until(fight, LuoFight.Part.FLAG)
		assert_eq(fight.number, number)
		assert_ne(fight.signs(), [] as Array[Dictionary])
		assert_false(fight.bearer().far_off)
		fight.bearer().health -= 5.0
		_run(0.2)
		assert_eq(fight.part, LuoFight.Part.WRONG)
		assert_eq(fight.luo().state, Fighter.Kind.BROKEN)
		assert_eq(fight.luo().dull, 1.0)
		var floor_now: float = LuoFight.FLOORS[number]
		fight.luo().health = fight.luo().most_health * floor_now
		fight.luo().worn = true
		_run(0.3)
	assert_true(fight.last)
	_run(3.5)
	assert_eq(fight.luo().dull, LuoFight.BEHIND_SHIELDS)
	game.hero.position = fight._lies
	assert_eq(game.nearby().get("text", ""), Words.say("Pick up the flag"))
	fight.at_hand()["call"].call()
	_run(0.3)
	assert_true(fight.standing)
	assert_eq(fight.luo().state, Fighter.Kind.BROKEN)
	fight.luo().fall()
	Events.felled.emit(fight.luo())
	_run(3.0)
	assert_true(fight.over)
	assert_true(_flag("luo_down"))
	assert_eq(_step("unpaid"), 3)
	assert_false(game.bands.any(func(band: Band) -> bool: return band.about.get("camp", false) and not band.gone), "the camp has stopped fighting")


func test_orders_that_nobody_stops() -> void:
	var fight: LuoFight = await _before_luo()
	_until(fight, LuoFight.Part.OBEY)
	_run(1.5)
	assert_eq(fight.order(), LuoFight.Order.SHIELDS)
	assert_eq(fight.luo().dull, LuoFight.BEHIND_SHIELDS)
	assert_lt(fight._men[0].position.distance_to(fight.luo().position), 3.5, "a shield before him")
	fight._go_to(fight._code(1, LuoFight.Part.OBEY))
	_run(0.1)
	assert_eq(fight.order(), LuoFight.Order.ARROWS)
	assert_false(fight._falling.is_empty())
	assert_lt((fight._falling[0]["at"] as Vector3).distance_to(game.hero.position), 1.0)
	fight._go_to(fight._code(2, LuoFight.Part.OBEY))
	game.hero.position = fight.centre() + Vector3(0, 0, 8)
	for i: int in 40:
		game._process(STEP)
	var hurt: bool = false
	for i: int in 200:
		game.hero.health = game.hero.most_health
		game.hero.position = fight.centre() + Vector3(0, 0, 8)
		game._process(STEP)
		hurt = hurt or game.hero.health < game.hero.most_health
	assert_true(hurt, "the ring has spears")


func test_over_the_cliff_the_first_order_goes_wrong() -> void:
	_in_the_valley()
	_stand(-84, -62, 0.6)
	assert_true(_flag("by_cliff"))
	var fight: LuoFight = _play(LuoFight)
	_stand(0, -56, 2.5)
	await _listen()
	_until(fight, LuoFight.Part.WRONG)
	assert_eq(fight.number, 0)


func test_whoever_falls_begins_anew() -> void:
	var fight: LuoFight = await _before_luo()
	_until(fight, LuoFight.Part.FLAG)
	fight.bearer().health -= 5.0
	_run(0.3)
	fight.luo().health = fight.luo().most_health * 0.5
	fight._begin_anew()
	assert_eq(fight.part, LuoFight.Part.QUIET)
	assert_eq(fight.step, 0)
	assert_eq(fight.luo().keeps, 0.0)


func test_what_do_you_want_and_a_kitchen() -> void:
	await _afterwards(0)


func test_an_order_and_a_mother() -> void:
	await _afterwards(1)


func test_an_order_and_the_elder() -> void:
	await _afterwards(2)


func _afterwards(answer: int) -> void:
	_in_the_valley(["luo_met", "luo_down"], 3)
	_stand(1.4, -63, 0.5)
	await _speak("luo", mini(answer, 1))
	assert_true(_flag("luo_asked" if answer == 0 else "luo_sent"))
	assert_eq(game.record.story.items.get("payslip", 0), 1)
	assert_eq(_step("unpaid"), 4)
	_stand(7.4, -75, 0.5)
	await _speak("bean", answer)
	_run(0.5)
	assert_true(game.record.story.done.has("unpaid"))
	assert_eq(World.place_of("bean", game.record)["area"], "library" if answer == 0 else "hamlet")


func test_each_land_has_finds_of_its_own() -> void:
	_in_the_valley()
	var count: Dictionary[String, int] = {}
	for i: int in 400:
		var base: String = Loot.roll(game._rng, 2)["base"]
		count[base] = count.get(base, 0) + 1
	assert_gt(count.get("old_coin", 0), 40)
	assert_gt(count.get("quilted", 0), 40)
	assert_eq(count.get("raincoat", 0), 0, "nobody needs one here")
	game.record.worn["jade"] = {"base": "old_coin", "grade": 0, "tier": 1, "traits": []}
	var before: int = game.record.silver
	game.record.story.act(["silver:100"], game.record)
	assert_eq(game.record.silver - before, 112)


## A land is laid out anew for each game, so one that is right may be luck.
func test_there_is_room_for_every_band_in_any_layout() -> void:
	var many: int = int(OS.get_environment("LAYOUTS")) if OS.has_environment("LAYOUTS") else 20
	var first: int = int(OS.get_environment("FIRST_LAYOUT"))
	var digs: Vector2 = Vector2(-11.6, 73.7)  # where the scrap at the crooked pine leads to
	for id: String in ["oldcamp", "reeds", "ridge", "landing"]:
		for i: int in many:
			World.grounds[id] = first + i
			Fighter.land = Terrain.from_layout(StyleData.place(World.area(id)["place"]))
			for one: Dictionary in World.area(id)["bands"]:
				if one.has("rows") or one.has("places") or one.get("called", false):
					continue
				var band: Band = Band.make(one, 4)
				if id == "oldcamp" and Fighter.flat(band.spot).distance_to(digs) < band.roam + float(one.get("sight", Band.SIGHT)):
					fail_test("layout %d: somebody disturbs the digging from %s" % [first + i, one["at"]])
				var wide: float = 3.0 if band.foes.size() < 7 and not one.has("ring") else maxf(5.4, float(one.get("ring", 0.0)) + 0.6)
				for foe: Foe in band.foes:
					if foe.home.distance_to(band.spot) > wide:
						fail_test("%s, layout %d: no room for the band at %s" % [id, first + i, one["at"]])
					foe.free()
	pass_test("")
