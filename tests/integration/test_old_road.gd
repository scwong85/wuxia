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


## `taught` is for whoever has the first lesson behind them.
func _begin(school: String, taught: bool = true) -> void:
	var hero: HeroRecord = HeroRecord.begin("Road", 0, school)
	if taught:
		hero.story.done.append("first_lesson")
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
		if game.learned.visible:
			game.learned.close()
			_run(0.4)
		if game.choice.open():
			game.choice.pick(0)
			_run(0.4)
		if not game.talk.open():
			if game.record.story.ahead.is_empty():
				return
			game.card.skip()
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
	var before: Array = Array(game.record.story.flags)
	assert_eq(game.quests()[0]["text"], World.task("roadhome")["steps"][0]["text"])
	assert_true(game.quests()[0]["main"])
	assert_almost_eq(game.quests()[0]["at"].x, -60.0, 0.1)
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
	assert_eq(game.quests().map(func(one: Dictionary) -> String: return one["id"]), ["roadhome", "soup"])
	game.record.story.follows = "soup"
	assert_eq(game.quests()[0]["id"], "soup", "the followed one stands first")
	assert_false(game.quests()[0]["main"])
	game.record.story.follows = ""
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
	# Until the chapter is begun anew
	var level: int = kept.level()
	var gear: int = kept.gear.size()
	Chapters.begin("one", kept)
	assert_eq(kept.story.tasks.size() + kept.story.done.size() + kept.story.items.size(), 0)
	assert_eq(Array(kept.story.ahead), ["card:one"])
	assert_eq(Array(kept.story.flags).filter(func(one: String) -> bool: return not before.has(one)), [], "nothing of it is left")
	assert_eq([kept.level(), kept.gear.size(), kept.area, kept.school()], [level, gear, "oldroad", "beishuo"])
	game._on_chosen(0, kept)
	game.title.visible = false
	_run(1.6)
	assert_true(game.card.open(), "the page of the chapter comes first")
	game.card.skip()
	_run(1.6)
	assert_false(_band("pang_four").gone, "they stand on the bridge again")
	assert_eq(game._playing, "lesson")


func test_the_first_lesson() -> void:
	for school: String in ["qingyan", "wudeng", "beishuo", "hanting", "zhenyue"]:
		var hero: HeroRecord = HeroRecord.begin("Road", 0, "")
		assert_eq(Chapters.of(hero), "prologue")
		Chapters.begin("one", hero, school)
		assert_eq(hero.inner, "", "not yet")
		assert_false(hero.opening())
		assert_eq(hero.level(), 2)
		game._on_chosen(0, hero)
		game.title.visible = false
		assert_false(game.ledger.visible, "the road is under their feet")
		_run(1.6)
		game.card.skip()
		_run(1.6)
		assert_eq(game.area(), "oldroad")
		assert_eq(game._playing, "lesson")
		game.ledger.open("arts")  # a page without an inner art
		game.ledger.open("self")
		game.ledger.close()
		await _listen()
		assert_eq(_step("first_lesson"), 0)
		assert_ne(game.lesson(), "")
		assert_eq(game.quests().size(), 0, "the lesson has its own slip")
		assert_gt(game.followers.size(), 0)
		_go(-112, 6, 3.0)
		assert_false(game.in_fight(), "the wolves wait")
		_go(-150, 8)
		game.did("chain")
		assert_eq(_step("first_lesson"), 1)
		var master: Follower = game.followers[0]
		var shown: bool = false
		for i: int in 240:
			_run(STEP)
			shown = shown or master.form != null and master.form.id == master._strong()
		assert_true(shown, "%s does it once" % master.id)
		game.hero.press("strong", game.now)
		_run(0.1)
		assert_eq(game.hero.state, FightState.Kind.ATTACK)
		for i: int in 600:
			if not game.talk.open():
				_run(STEP)
				if game.talk.open():
					assert_ne(game.hero.state, FightState.Kind.ATTACK, "%s: the blow is over" % school)
					assert_false(game.missiles.busy(), "and nothing is in the air")
		await _listen()
		assert_eq(hero.inner, StyleData.schools()[school]["inner"])
		assert_eq(game.hero.build.inner, hero.inner, "and it works at once")
		assert_true(hero.story.done.has("first_lesson"))
		_run(0.1)
		assert_true(game.learned.visible, "the new art has a page")
		game.learned.close()
		_run(0.5)
		assert_eq(_step(), 0, "the road goes on")
		assert_false(game._in_lesson())
		assert_eq(game.quests().size(), 1)


func test_the_master_can_be_asked_at_the_well() -> void:
	_begin("hanting")
	var story: Story = game.record.story
	story.tasks["roadhome"]["step"] = 5
	story.flags.append_array(["bridge_paved", "supper", "willow_quiet"])
	assert_eq(World.words_of("m_shen", game.record)["answers"].size(), 2)
	game._people["m_shen"] = game._people.values()[0]
	game.speak_to("m_shen")
	await _listen()
	assert_true(story.flags.has("asked_well"))
	assert_true(story.flags.has("morning"), "and then to the barn")


func test_a_companion_steps_in() -> void:
	_begin("beishuo")
	var master: Follower = game.followers[0]
	var band: Band = game.bands.filter(func(one: Band) -> bool: return one.kinds.has("wolf") and one.about.get("gives", []).has("stuff:hide:2"))[0]
	_go(band.spot.x - 5.0, band.spot.z)
	for i: int in 400:
		_run(STEP)
		if game._enemy_near(game.hero) != null and game._enemy_near(game.hero).position.distance_to(game.hero.position) < 4.0:
			break
	assert_eq(master.guards, 0.0)
	var helped: bool = false
	for i: int in 200:
		game.hero.health = game.hero.most_health * 0.3
		game._process(STEP)
		if master.guards > 0.0:
			helped = true
			assert_eq(game.nearest(game._enemy_near(master)), master, "now they go for the master")
			break
	assert_true(helped)
	assert_lt(master.position.distance_to(game.hero.position), 3.0)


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
	for i: int in 480:
		var was: bool = master.state == Fighter.Kind.ATTACK
		_run(STEP)
		strikes += 1 if master.state == Fighter.Kind.ATTACK and not was else 0
	var after: float = 0.0
	for foe: Foe in band.foes:
		after += maxf(foe.health, 0.0)
	assert_gt(strikes, 2)
	assert_lt(after, before)
	gut.p("the master took %d%% in 8 s, %d blows" % [roundi(100.0 - after / before * 100.0), strikes])
	assert_gt(after, before * 0.15, "but leaves the fight to the hero")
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
