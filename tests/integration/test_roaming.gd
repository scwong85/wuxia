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
	var far: Band = game.bands.filter(func(band: Band) -> bool: return not band.here and not band.about.has("if"))[0]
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
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.kinds.size() > 4 and not World.is_extra(one.about) and one.spot.distance_to(game.start_at) > 80.0)[0]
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
	assert_eq(game.zone.felled_count(), band.kinds.size())
	game.walk_to("tea", "shallows")
	assert_null(game.zone)
	game.walk_to("shallows", "tea")
	assert_eq(game.zone.felled_count(), band.kinds.size(), "it is still the same ground")
	assert_true(game.bands.any(func(other: Band) -> bool: return other.gone and other.spot == band.spot), "and they stay away")


func test_friends_beat_a_band_out_of_sight() -> void:
	var band: Band = game.bands.filter(func(one: Band) -> bool: return not one.here and not one.about.has("if"))[-1]
	var before: int = game.all_fallen().size()  # whoever is not there yet, because of the story
	for i: int in band.kinds.size():
		game.on_death(band.first + i)
	assert_true(band.gone)
	assert_eq(game.all_fallen().size() - before, band.kinds.size())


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
	for ground: int in 5:
		World.grounds["shallows"] = ground
		game.walk_to("shallows", "tea")
		for i: int in game.zone.layout["spots"].size():
			var spot: Dictionary = game.zone.layout["spots"][i]
			if spot["act"].is_empty() or spot["act"].has("if") or met.has(spot["piece"]):  # those with "if" belong to the story
				continue
			met[spot["piece"]] = true
			var at: Vector3 = game.zone._place_of(i)
			for index: int in spot["bands"]:
				if game.bands[index].about.has("hidden"):
					_stand(at)
					_run(0.3)
					assert_true(game.bands[index].here, "they spring up")
				_go_to(game.bands[index])
				_stand(at)
				assert_true(game.zone.nearby().is_empty(), "%s waits until nobody is left" % spot["piece"])
				_beat(game.bands[index])
				game._process(STEP)
				game._process(STEP)
			_stand(at)
			var silver: int = game.record.silver
			var there: Dictionary = game.zone.nearby()
			assert_false(there.is_empty(), "%s used %s wager %s left %s" % [spot["piece"], game.zone.my["used"], game.zone.wager, spot["bands"].map(func(b: int) -> Array: return [game.bands[b].kinds, game.bands[b].gone, game.bands[b].here, game.bands[b].fallen])])
			if there.is_empty():
				continue
			game.record.pouch["salve"] = 1
			(there["call"] as Callable).call()
			if spot["act"]["kind"] == "shop":
				assert_true(game.shop.visible)
				game.shop.close()
				continue
			if spot["act"]["kind"] == "wager":
				assert_true(game.talk.open())
				game.zone.wager = i
				game.zone.left = 60.0
				game.zone._due = 0
				game.talk.hush()
				_run(0.1)
			elif spot["act"]["kind"] == "rescue":
				game.talk.cancel()
			elif spot["act"]["kind"] == "plead":
				(game.talk.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.has_meta("first"))[0] as Button).pressed.emit()
				await get_tree().process_frame
				assert_eq(game.record.pouch.get("salve", 0), 0)
			assert_true(game.zone.my["used"].has(i), spot["piece"])
			if spot["act"].has("gives"):
				assert_gt(game.record.silver, silver, spot["piece"])
			else:
				var id: String = spot["act"]["blessing"]
				var gives: Dictionary = Zone.blessing(id)["extra"]
				var with: float = game.hero.build.extra.get(gives.keys()[0], 0.0)
				game.zone.blessed[id] = 0.01
				_run(0.1)
				assert_almost_eq(with - game.hero.build.extra.get(gives.keys()[0], 0.0), float(gives.values()[0]), 0.001)
	assert_eq(met.size(), 12, "every piece with something to do: %s" % [met.keys()])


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


func _spot_of(piece: String) -> int:
	for i: int in game.zone.layout["spots"].size():
		if game.zone.layout["spots"][i]["piece"] == piece:
			return i
	return -1


func test_a_chest_on_a_rock_needs_a_leap() -> void:
	var i: int = _spot_of("high")
	var at: Vector3 = game.zone._place_of(i)
	assert_gt(at.y, 2.0)
	game.hero.position = Fighter.land.footing(Fighter.flat(at) + Vector2(0, 3.4), 0.6)
	assert_lt(game.hero.position.y, 1.0)
	game._process(STEP)
	assert_true(game.zone.nearby().is_empty(), "not from below")
	assert_lt(Fighter.land.landing(game.hero.position, at, true).distance_to(at), 1.5, "a leap gets there")


func test_a_thief_runs_and_can_get_away() -> void:
	var band: Band = game.bands[game.zone.layout["spots"][_spot_of("thief")]["bands"][0]]
	_go_to(band)
	var silver: int = game.record.silver
	game.hero.position = band.spot + Vector3(0, 0, 4)
	_run(0.3)
	assert_eq(band.mood, Band.Mood.FIGHT)
	assert_false(game.hud._captions.is_empty(), "he shouts, and the game goes on")
	assert_false(game.rests())
	var thief: Foe = band.foes[0]
	var from: Vector3 = thief.position
	_run(4.0)
	assert_gt(thief.position.distance_to(from), 7.0)
	assert_eq(thief.state, Fighter.Kind.FREE, "he does not fight")
	_run(21.0)
	assert_true(band.gone)
	assert_false(game.foes.has(thief))
	assert_eq(game.record.silver, silver)
	assert_eq(game.zone.felled_count(), 0, "he is not one of those that are counted")


func test_the_last_ones_are_on_the_map() -> void:
	assert_true(game.zone._last_ones().is_empty())
	var counted: Array = game.bands.filter(func(band: Band) -> bool: return not World.is_extra(band.about))
	for band: Band in counted.slice(1):
		band.gone = true
	assert_eq(game.zone._last_ones(), [counted[0]] as Array[Band])
	assert_true(game.map_points().any(func(one: Dictionary) -> bool: return one["kind"] == "last"))
	assert_true(MiniMap.FAR.has("last"), "also from far away")


func test_what_is_got_adds_up() -> void:
	game.hud._gains.clear()
	for i: int in 3:
		game.hud.gain("+2 " + str(Craft.about("iron")["name"]))
	assert_eq(game.hud._gains.size(), 1)
	assert_eq(game.hud._gains[0]["count"], 6)
	for i: int in 2:
		game.hud.gain(Words.say("+%d silver") % 5)
	assert_eq(game.hud._gains[1]["count"], 10)
	for one: String in ["+%d silver", "+%d experience"]:
		assert_true(game.hud.is_gain(Words.say(one) % 5))
	assert_false(game.hud.is_gain("Nobody laughs."))
	game.hud._pass_time(9.0)
	assert_true(game.hud._gains.is_empty())


func test_the_small_map_leaves_the_thumbs_alone() -> void:
	var before: bool = Settings.on_touch
	Settings.on_touch = true
	for size: Vector2 in [Vector2(1280, 720), Vector2(1560, 720), Vector2(1200, 554), Vector2(960, 540)]:
		game.hud._bars.size = size
		game.hud._corner.position.x = size.x - game.hud._corner.size.x - 16.0
		game.hud._process(STEP)
		var map: Rect2 = Rect2(game.hud.small_map.position, Vector2.ONE * MiniMap.SIDE * game.hud.small_map.scale.x)
		var pads: TouchControls = TouchControls.new(game)
		pads.size = size
		pads.arrange()
		for id: String in pads.pads:
			var at: Vector2 = pads.pads[id]["at"]
			var gap: float = at.distance_to(at.clamp(map.position, map.end)) - float(pads.pads[id]["r"])
			assert_gt(gap, 4.0, "%s on a screen of %s" % [id, size])
		pads.free()
	Settings.on_touch = before


func test_the_bridge_is_gone_until_the_robbers_are_beaten() -> void:
	World.grounds["oldroad"] = 7
	game.record.story.done.append("first_lesson")
	game.walk_to("oldroad", "village")
	assert_eq(World.area("oldroad")["exits"].size(), 1, "nobody goes back to the village")
	assert_false(Fighter.land.clear(Vector2(-150, 8), Vector2(-159, 8), 0.0), "a bank of earth closes it")
	var over: Vector2 = Vector2(-44, 4)
	assert_true(Fighter.land.wet(over, 0.0), "no planks")
	game.hero.position = Vector3(-52, 0, 4)
	game.hero.leap_goal = Vector3(-43, 0, 4)
	assert_lt(Fighter.land.landing(game.hero.position, Vector3(-35, 0, 4), true).x, -50.0, "nobody leaps across")
	var robbers: Band = game.bands[game.zone.layout["spots"][_spot_of("tollbridge")]["bands"][0]]
	_go_to(robbers)
	_beat(robbers)
	_run(0.5)
	assert_true(Fighter.land.wet(over, 0.0), "they have not laid the planks yet")
	game.record.story.flags.append("bridge_paved")
	_run(0.5)
	assert_false(Fighter.land.wet(over, 0.32))
	assert_true(Fighter.land.clear(Vector2(-55, 4), Vector2(-33, 4), 0.0), "one walks across")
	assert_true(Story.all_hold(["flag:open_tollbridge"], game.record))
	game.walk_to("village", "oldroad")
	game.walk_to("oldroad", "village")
	assert_false(Fighter.land.wet(over, 0.32), "and it stays")
