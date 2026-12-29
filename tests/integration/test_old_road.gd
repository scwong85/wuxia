extends GutTest
## The first evening of chapter 1, from the last bend before the village to the morning after, as a player goes through it.

const STEP: float = 1.0 / 60.0

var game: Journey
var heard: Array[String] = []


func before_each() -> void:
	StyleData.problems.clear()
	Words.use("zh")
	World.grounds["oldroad"] = 7
	World.forget("Road")
	heard.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)


func _begin(school: String) -> void:
	var hero: HeroRecord = HeroRecord.begin("Road", 0, school)
	game._on_chosen(0, hero)
	game.ledger.close()
	game.title.visible = false
	game.walk_to("oldroad", "village")
	_run(1.6)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game.hero.health = game.hero.most_health
		game._process(STEP)


func _step(task: String = "roadhome") -> int:
	return int(game.record.story.tasks[task]["step"]) if game.record.story.tasks.has(task) else -1


func _listen(answer: int = 0) -> void:
	_run(0.2 if game.talk.open() else 1.6)
	for i: int in 60:
		if game.choice.open():
			game.choice.pick(0)
			_run(0.4)
		if not game.talk.open():
			if game.record.story.ahead.is_empty():
				return
			_run(1.6)
			if not game.talk.open() and not game.choice.open():
				return
			continue
		var all: Array = game.talk.find_children("*", "Button", true, false)
		(all[mini(answer, all.size() - 1)] as Button).pressed.emit()
		await wait_process_frames(1)
	fail_test("a scene without an end")


func _speak(who: String, answer: int = 0) -> void:
	_run(0.1)
	assert_true(game._people.has(who), "%s is here at step %d" % [who, _step()])
	if game._people.has(who):
		game.hero.position = game._people[who].position + Vector3(0, 0, 1.0)
		game.speak_to(who)
		await _listen(answer)


func _go(x: float, z: float, seconds: float = 0.5) -> void:
	game.hero.position = Fighter.land.footing(Vector2(x, z), 0.6)
	_run(seconds)


func _band(kind: String) -> Band:
	return game.bands.filter(func(band: Band) -> bool: return band.kinds.has(kind) and (band.about.has("gives") and str(band.about["gives"]).contains("scene:")))[0]


func _beat(kind: String) -> void:
	var band: Band = _band(kind)
	_run(1.0)
	assert_eq(band.mood, Band.Mood.FIGHT, "%s fight" % kind)
	for round_of_it: int in 4:
		for foe: Foe in band.foes.duplicate():
			if foe.alive():
				foe.fall()
				Events.felled.emit(foe)
		_run(0.1)
	_run(Foe.YIELDS_MS / 1000.0 + 0.3)
	assert_true(band.gone or band.paid, "%s are beaten" % kind)


## Everybody else is out of the way: this is about the story.
func _clear_the_road() -> void:
	for band: Band in game.bands:
		if not str(band.about.get("gives", [])).contains("scene:"):
			band.gone = true
			World.beat("oldroad", game.bands.find(band), game.record)
			for foe: Foe in band.foes.duplicate():
				foe.queue_free()
			game.take_away(band.foes)
			band.foes.clear()
			band._be(Band.Mood.AWAY)


func test_the_first_evening() -> void:
	_begin("beishuo")
	assert_eq(_step(), 0, "who has a sect sets out at once")
	assert_eq(game.followers.map(func(one: Follower) -> String: return one.id), ["m_huo", "shu"], "the master comes along")
	for foe: Foe in game.foes:
		assert_false(foe.foes.any(func(one: Fighter) -> bool: return one is Follower), "nobody goes for them")
	assert_string_contains(game.zone.status(), Words.say(World.task("roadhome")["steps"][0]["text"]))
	_clear_the_road()
	# The bridge
	var robbers: Band = _band("pang_four")
	game.zone._open_ways(true)
	assert_false(game.record.story.flags.has("open_tollbridge"))
	_go(-66, 4, 1.0)
	assert_eq(game._playing, "bridge")
	assert_ne(robbers.mood, Band.Mood.FIGHT, "first they talk")
	await _listen()
	assert_eq(_step(), 1)
	_go(-60, 4)
	_beat("pang_four")
	await _listen()
	assert_eq(_step(), 2)
	assert_true(game.record.story.flags.has("bridge_paved"))
	_run(0.6)
	assert_true(game.record.story.flags.has("open_tollbridge"))
	assert_true(game._people.has("pang"))
	assert_eq(_step("soup"), 0)
	assert_true(robbers.gone)
	# Willow Bend
	_go(84, -2)
	_go(107, -2, 1.0)
	assert_eq(game._playing, "supper")
	assert_true(game._people.has("boy"))
	await _listen()
	assert_eq(_step(), 3)
	assert_false(game._people.has("boy"), "they have got up")
	_go(116, -2)
	_beat("beancurd")
	await _listen()
	assert_eq(_step(), 4)
	_run(0.3)
	assert_eq(game.followers.size(), 0, "the master sits down at the well")
	await _speak("m_huo")
	assert_eq(_step(), 4, "first the others")
	await _speak("potwoman")
	await _speak("beancurd")
	assert_eq(_step(), 5)
	# Three for soup
	await _speak("five")
	assert_eq(_step("soup"), 1)
	assert_false(game._people.has("soup_0"))
	var bag: int = game.record.gear.size()
	await _speak("pang")
	assert_true(game.record.story.done.has("soup"))
	assert_eq(game.record.gear.size(), bag + 1, "one of three")
	_run(0.3)
	assert_true(game._people.has("five") and game._people["five"].position.x < 0.0, "home again")
	# The polite ones
	await _speak("boy")
	assert_eq(_step("polite"), 0)
	_go(70, -38, 1.0)
	assert_eq(game._playing, "camp")
	await _listen()
	bag = game.record.gear.size() + game.record.worn.size()
	_beat("nightwalker")
	await _listen()
	assert_true(game.record.story.done.has("polite"))
	assert_eq(game.record.gear.size() + game.record.worn.size(), bag + 1, "good shoes")
	# The night and the morning
	await _speak("m_huo")
	assert_eq(_step(), 6)
	_run(0.3)
	assert_eq(game.followers.size(), 2, "they walk again")
	_go(147, -2, 1.0)
	await _listen()
	assert_true(game.record.story.done.has("roadhome"))
	assert_eq(game.followers.size(), 0)
	# It all stays so
	var kept: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data())))
	game.walk_to("village", "oldroad")
	game._on_chosen(0, kept)
	game.title.visible = false
	game.walk_to("oldroad", "village")
	_run(0.5)
	assert_true(_band("pang_four").gone)
	assert_true(game.record.story.done.has("roadhome") and not game.record.story.tasks.has("roadhome"))


func test_five_stones_make_a_line() -> void:
	_begin("hanting")
	_clear_the_road()
	var arts: int = game.record.pages.get(game.record.in_use()[0], 0)
	for i: int in game.zone.layout["spots"].size():
		var spot: Dictionary = game.zone.layout["spots"][i]
		if not str(spot["piece"]).begins_with("stone"):
			continue
		game.hero.position = game.zone._place_of(i) + Vector3(0, 0, 0.6)
		_run(0.3)
		await _listen()
		var near: Dictionary = game.nearby()
		assert_string_contains(near.get("text", ""), "里碑")
		if near.is_empty():
			fail_test("nothing to read at %s" % spot["piece"])
			continue
		near["call"].call()
		assert_true(game.talk.open())
		game.talk.cancel()
		_run(0.3)
		assert_false(str(game.nearby().get("text", "")).contains("里碑"), "it is read")
	assert_true(game.record.story.done.has("missing_line"))
	assert_eq(game.record.pages.get(game.record.in_use()[0], 0), arts + 1)


func test_a_companion_helps_a_little() -> void:
	_begin("qingyan")
	var master: Follower = game.followers[0]
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.kinds.has("wolf") and one.about.get("gives", []).has("stuff:hide:2"))[0]
	_go(band.spot.x - 5.0, band.spot.z)
	var before: float = 0.0
	for foe: Foe in band.foes:
		before += foe.health
	var strikes: int = 0
	for i: int in 900:
		var was: bool = master.state == Fighter.Kind.ATTACK
		_run(STEP)
		strikes += 1 if master.state == Fighter.Kind.ATTACK and not was else 0
	var after: float = 0.0
	for foe: Foe in band.foes:
		after += maxf(foe.health, 0.0)
	assert_gt(strikes, 2)
	assert_lt(after, before)
	assert_gt(after, before * 0.2, "but leaves the fight to the hero")
	assert_eq(master.health, master.most_health)


func test_a_new_level_mends() -> void:
	_begin("qingyan")
	game.hero.health = 5.0
	game.hero.qi = 1.0
	game.record.xp = HeroRecord.xp_for(game.record.level() + 1) + 1.0
	game._process(STEP)
	assert_eq(game.hero.health, game.hero.most_health)
	assert_eq(game.hero.qi, game.hero.most_qi)


func _fall_to(foe: Foe) -> void:
	game._fell_to = foe.number
	game.hero.fall()
	for i: int in 200:
		game._process(STEP)
	assert_true(game.hero.alive())


func test_who_beats_the_hero_has_the_bundle() -> void:
	_begin("qingyan")
	game.record.silver = 100
	game.record.pouch["iron"] = 1
	game._feel_safe()
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.here and not World.is_extra(one.about))[0] if game.bands.any(func(one: Band) -> bool: return one.here and not World.is_extra(one.about)) else null
	if band == null:
		band = game.bands.filter(func(one: Band) -> bool: return one.about.get("gives", []).has("stuff:hide:2"))[0]
		_go(band.spot.x - 12.0, band.spot.z)
	game.record.silver = 150
	game.record.pouch["iron"] = 4
	var gear: int = game.record.gear.size()
	var foe: Foe = band.foes[0]
	_fall_to(foe)
	assert_eq(game.record.silver, 100)
	assert_eq(game.record.pouch["iron"], 1)
	assert_eq(game.record.gear.size(), gear)
	assert_eq(game.record.bundle["silver"], 50)
	assert_ne(game.bundle_spot(), Vector3.INF)
	assert_true(game.map_points().any(func(point: Dictionary) -> bool: return point["kind"] == "bundle"))
	assert_eq(HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data()))).bundle, game.record.bundle)
	game.on_death(foe.number)
	assert_eq(game.record.silver, 170, "and a little more")
	assert_eq(game.record.pouch["iron"], 4)
	assert_true(game.record.bundle.is_empty())


func test_a_second_defeat_loses_it_and_a_restart_gives_it_back() -> void:
	_begin("qingyan")
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.about.get("gives", []).has("stuff:hide:2"))[0]
	_go(band.spot.x - 12.0, band.spot.z)
	game._feel_safe()
	game.record.silver += 40
	_fall_to(band.foes[0])
	assert_eq(game.record.bundle["silver"], 40)
	var kept: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data())))
	kept.bundle["ground"] = 99999
	var silver: int = kept.silver
	_go(band.spot.x - 12.0, band.spot.z)
	_fall_to(band.foes[0])
	assert_true(game.record.bundle.is_empty(), "nothing new was carried, and the old one is gone")
	game._on_chosen(0, kept)
	assert_eq(game.record.silver, silver + 40)
	assert_true(game.record.bundle.is_empty())
