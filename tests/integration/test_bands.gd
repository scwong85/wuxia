extends GutTest
## Enemies that roam the world: they stroll, notice, fight, give up, and stay away once beaten.

const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	StyleData.problems.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	game.ledger.close()
	game.title.visible = false
	game.walk_to("valley")


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _beat(band: Band) -> void:
	for foe: Foe in band.foes:
		foe.fall()
		Events.felled.emit(foe)


func test_the_data_is_sound() -> void:
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = StyleData.world().duplicate(true)
	wrong["areas"]["valley"]["bands"] = [{"foes": {"moonman": 1}, "at": [0.0, 0.0], "if": ["sky:x"]}]
	assert_eq(DataCheck.world("f", wrong).size(), 2)


## Wherever chance puts the groups of a land: this does not look at one layout only.
func test_no_group_by_chance_disturbs_anybody() -> void:
	for id: String in ["cliff", "papercreek", "oldcamp", "oldroad"]:
		for ground: int in 40:
			var land: Zone = Zone.new()
			var made: Dictionary = land.make(id, ground)
			var near: Array = made["bands"].filter(func(one: Dictionary) -> bool: return not one.get("called", false) and not Array(one.get("if", [])).any(func(needs: String) -> bool: return needs.begins_with("flag:")) and land._disturbs(Terrain.pair(one["at"]), land._notices(one) - 0.5))
			assert_eq(near.size(), 0, "%s, layout %d" % [id, ground])


func test_who_arrives_or_talks_is_left_alone() -> void:
	for id: String in StyleData.world()["areas"]:
		var land: Terrain = Terrain.from_layout(StyleData.place(World.area(id)["place"]))
		Fighter.land = land
		for one: Dictionary in World.area(id).get("bands", []):
			if one.get("called", false) or Array(one.get("if", [])).any(func(needs: String) -> bool: return needs.begins_with("flag:")):
				continue  # the story calls them, and they are meant to come
			var band: Band = Band.make(one, 4)
			var ground: float = band.roam + float(one.get("sight", Band.SIGHT))
			var calm: Array = [Terrain.pair(StyleData.place(World.area(id)["place"])["start"])]
			for other: Dictionary in World.area(id)["exits"]:
				calm.append(World.arrival({"area": id, "from": other["to"]}))
			for who: String in StyleData.world()["people"]:
				if World.person(who)["area"] == id and not World.person(who).has("here"):
					calm.append(Terrain.pair(World.person(who)["at"]))
			for spot: Vector2 in calm:
				assert_gt(spot.distance_to(Fighter.flat(band.spot)), ground, "%s: a band is too near to %s" % [id, spot])
			for foe: Foe in band.foes:
				if one.has("rows") or one.has("places"):  # wider than a ring, but everybody has their place in it
					assert_lt(Fighter.flat(foe.home).distance_to(Fighter.flat(band.spot + band.place_of(foe.number - band.first))), 0.8, "%s: no room in the rows" % id)
					foe.free()
					continue
				assert_lt(foe.home.distance_to(band.spot), 3.0 if band.foes.size() < 7 and not one.has("ring") else maxf(6.5, float(one.get("ring", 0.0)) + 0.6), "%s: no room for the band" % id)  # a rock may push one of many aside
				foe.free()


func test_they_stroll_until_they_notice_somebody() -> void:
	var band: Band = game.bands[0]
	_run(0.2)
	assert_eq(band.mood, Band.Mood.CALM)
	var before: Array = band.foes.map(func(foe: Foe) -> Vector3: return foe.position)
	_run(8.0)
	assert_eq(band.mood, Band.Mood.CALM)
	assert_ne(band.foes.map(func(foe: Foe) -> Vector3: return foe.position), before, "they walk about")
	for foe: Foe in band.foes:
		assert_lt(foe.position.distance_to(band.spot), band.roam + 1.6)
	assert_true(game.may_change())
	game.hero.position = band.foes[0].position + band.foes[0].facing() * 3.0
	_run(0.2)
	assert_eq(band.mood, Band.Mood.FIGHT)
	assert_false(game.may_change())
	game.hero.health = 5000.0
	_run(6.0)
	assert_lt(game.hero.health, 5000.0, "and they strike")


func test_they_give_up_and_recover() -> void:
	var band: Band = game.bands[0]
	_run(0.2)
	game.hero.position = band.spot + Vector3(-3, 0, 0)
	_run(0.5)
	band.foes[0].health = 10.0
	game.hero.position = Vector3(-14, 0, 9)
	_run(2.0)
	assert_eq(band.mood, Band.Mood.BACK)
	_run(14.0)
	assert_eq(band.mood, Band.Mood.CALM)
	assert_eq(band.foes[0].health, band.foes[0].most_health)


func test_a_beaten_band_pays_once_and_stays_away() -> void:
	var band: Band = game.bands[0]
	_run(0.2)
	var silver: int = game.record.silver
	var xp: float = game.record.xp
	_beat(band)
	assert_eq(game.record.silver, silver + 12)
	assert_gt(game.record.xp, xp)
	Events.felled.emit(band.foes[0])
	assert_eq(game.record.silver, silver + 12, "only once")
	_run(3.0)
	assert_false(band.up())
	assert_false(band.foes[0].visible)
	# Neither time, nor another area, nor a journey, nor a defeat brings them back.
	game.hero.position = Vector3(-10, 0, 0)
	_run(100.0)
	assert_false(band.up())
	game.walk_to("tea")
	assert_true(game.bands.is_empty())
	game.walk_to("valley")
	_run(1.0)
	assert_false(game.bands[0].up())
	game.set_out("bamboo", 1, 7)
	game.go_home()
	_run(1.0)
	assert_false(game.bands[0].up())
	game.walk_to("grove")
	_run(0.2)
	assert_true(game.bands[0].up(), "the others are still there")


func test_the_main_menu_does_not_bring_them_back() -> void:
	_run(0.2)
	_beat(game.bands[0])
	var hero: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data())))
	game.queue_free()
	await wait_process_frames(2)
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, hero)
	game.walk_to("tea")
	game.walk_to("valley")
	_run(1.0)
	assert_false(game.bands[0].up())
	assert_true(World.roams("valley", 0, HeroRecord.begin("Test", 0, "qingyan")), "a new hero meets them")


func test_the_boards_ask_only_for_bands_that_are_left() -> void:
	var hero: HeroRecord = game.record
	var seen: int = 0
	var all_bands: int = 0
	for where: String in ["valley", "mountain", "grove", "shallows", "oldroad", "ship", "terraces", "hamlet", "claypits", "brickyard", "roofs", "reeds", "oldcamp", "ridge", "landing", "papercreek", "cliff", "bamboosea"]:
		all_bands += World.area(where)["bands"].filter(func(one: Dictionary) -> bool: return not World.is_extra(one)).size()
	for left: int in [all_bands, 1, 0]:
		assert_eq(World.bands_left("any", hero), left)
		for i: int in 60:
			hero.paid = i
			var all: Array[Dictionary] = Bounties.notices(hero)
			assert_eq(all.size(), 3)
			for one: Dictionary in all:
				if one["kind"] == "roamers":
					seen += 1
					assert_lte(Bounties.needed(one), left)
		if left == all_bands:
			for where: String in ["valley", "mountain", "grove", "shallows", "oldroad", "ship", "terraces", "hamlet", "claypits", "brickyard", "roofs", "reeds", "oldcamp", "ridge", "landing", "papercreek", "cliff", "bamboosea"]:
				for i: int in (World.area(where)["bands"] as Array).size():
					if where != "grove" or i != 1:
						World.beat(where, i, hero)
		elif left == 1:
			World.beat("grove", 1, hero)
	assert_gt(seen, 0)


func test_who_falls_wakes_up_in_a_peaceful_place() -> void:
	game.walk_to("tea")
	game.walk_to("valley")
	_run(0.2)
	game.hero.fall()
	_run(2.0)
	assert_eq(game.area(), "tea")
	assert_true(game.hero.alive())
	assert_eq(game.hero.health, game.hero.most_health)


func test_the_world_waits_while_a_lone_hero_reads() -> void:
	_run(0.2)
	var then: float = game.now
	game.ledger.open("self")
	_run(1.0)
	assert_eq(game.now, then)
	game.ledger.close()
	_run(1.0)
	assert_gt(game.now, then)
