extends GutTest
## The house of Green Eaves and the ferry house, as a player goes through them.

const STEP: float = 1.0 / 60.0

var game: Journey
var heard: Array[String] = []


func before_each() -> void:
	StyleData.problems.clear()
	Words.use("zh")
	World.grounds["shallows"] = 7
	World.forget("Reed")
	heard.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)


func _begin(school: String, more: Array = []) -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	hero.story.done.append_array(["first_lesson", "roadhome"] + more)
	game._on_chosen(0, hero)
	game.ledger.close()
	game.title.visible = false
	game.walk_to("library", "oldroad")
	_run(1.6)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game.hero.health = game.hero.most_health
		game._process(STEP)


func _step(task: String = "fivedoors") -> int:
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


## Strikes until something has changed.
func _strike(foe: Foe, until: Callable) -> void:
	for i: int in 60:
		if until.call():
			return
		foe.receive(game.hero, {"damage": 40.0, "posture": 4.0, "knockback": 0.0}, Vector3.FORWARD)
		_run(0.05)
	fail_test("he does not give way")


func _wait_for(part: FerryFight.Part, seconds: float) -> void:
	for i: int in roundi(seconds / 0.1):
		if game.zone.ferry.part == part:
			return
		_run(0.1)
	fail_test("it never comes to %s" % FerryFight.Part.keys()[part])


func _up_to_the_ferry(own: String) -> void:
	assert_eq(_step(), 0)
	assert_true(game.followers.any(func(one: Follower) -> bool: return one.id == own), "the own master walks along")
	assert_eq(game._people.keys().filter(func(id: String) -> bool: return id.begins_with("m_")).size(), 4, "the others are on the bridge")
	_go(0, 52)
	await _listen()
	assert_eq(_step(), 1)
	assert_eq(game.followers.size(), 0)
	for who: String in ["m_wenren", "m_jiu", "m_huo", "m_shen", "m_shi"]:
		assert_ne(game.quest_spot("fivedoors"), Vector3.INF)
		await _speak(who)
	assert_eq(_step(), 2)
	await _speak("yan")
	assert_eq(_step(), 3)
	_go(0, 8)
	await _listen()
	assert_true(game.record.story.done.has("fivedoors"))
	assert_eq(_step("ferry"), 0)


func test_the_way_to_the_ferry_and_back() -> void:
	for school: String in ["qingyan", "hanting"]:
		World.forget("Reed")
		var own: String = "m_wenren" if school == "qingyan" else "m_shen"
		_begin(school, ["missing_line"] if school == "hanting" else [])
		await _up_to_the_ferry(own)
		assert_eq(game.record.story.flags.has("yan_army"), school == "hanting", "she hears what the milestones said")
		await _speak("mender")
		await _speak("m_shi")
		assert_eq(_step("kitchen"), 0)
		await _speak("m_shen")
		assert_eq(_step("ferry"), 1)
		assert_eq(game.followers[0].id, "m_shen")
		game.walk_to("shallows", "library")
		_run(1.0)
		assert_eq(game.followers[0].id, "m_shen")
		_go(92, -6)
		await _listen()
		assert_eq(_step("ferry"), 2)
		await _the_ice()
		await _listen()
		assert_eq(_step("ferry"), 3)
		assert_eq(game.followers.size(), 0)
		await _speak("ba_wife")
		await _speak("ba")
		await _speak("m_shen")
		assert_eq(_step("ferry"), 5)
		_run(0.5)
		assert_eq(game.followers[0].id, "m_shen")
		game.walk_to("library", "shallows")
		_run(1.6)
		_go(-17, -54)
		await _listen()
		assert_eq(_step("ferry"), 6)
		await _speak(own)
		await _speak("yan")
		await _listen()
		assert_true(game.record.story.done.has("ferry"))
		await _speak("mender", 1)
		assert_true(game.record.story.flags.has("mender_boat"))


func _the_ice() -> void:
	var ferry: FerryFight = game.zone.ferry
	_go(88, -9, 2.0)
	var foe: Foe = ferry.ferryman()
	assert_not_null(foe)
	assert_eq(foe.receive(game.hero, {"damage": 40.0}, Vector3.FORWARD), "miss", "nothing reaches him out there")
	assert_true(Fighter.land.wet(Vector2(88, -16), 0.0))
	for x: float in range(74, 103, 2):
		for z: float in range(-40, -9, 2):
			if Vector2(x, z).distance_to(Vector2(88, -25)) in [13.2, 14.0] or absf(Vector2(x, z).distance_to(Vector2(88, -25)) - 13.8) < 0.7:
				var to: Vector3 = Fighter.land.landing(Vector3(x, 0, z), Vector3(88, 0, -25), true)
				assert_true(to == Vector3.INF or to.distance_to(Vector3(88, 0, -25)) > 5.0, "no leap to the boat from %s, %s" % [x, z])
	for turn: int in 3:
		_wait_for(FerryFight.Part.ICE, 20.0)
		_run(1.0)
		assert_true(Fighter.land.clear(Vector2(88, -11), Vector2(88, -23), 0.0), "one can walk out there")
		game.hero.position = Vector3(88, 0.6, -23.4)
		_strike(foe, func() -> bool: return ferry.struck or not foe.alive())
		if turn == 2:
			assert_false(foe.alive())
			for one: Foe in ferry.band().foes.duplicate():
				Events.felled.emit(one)
			break
		assert_true(foe.alive())
		assert_almost_eq(foe.health / foe.most_health, (2.0 - turn) / 3.0, 0.02)
		assert_true(ferry.iced(), "there is time to get back")
		assert_eq(foe.receive(game.hero, {"damage": 40.0}, Vector3.FORWARD), "miss", "no more this time")
		var health: float = game.hero.health
		if turn == 0:  # back in time, or not: it costs nothing now
			game.hero.position = Vector3(88, 0, -9)
			_run(0.3)
		else:
			_run(FerryFight.LEAVES + 0.2)
		assert_almost_eq(game.hero.health, health, 1.0)
		assert_ne(game.zone.status(), "")
		assert_true(Fighter.land.wet(Vector2(88, -16), 0.0), "it is broken")
		assert_gt(Fighter.flat(game.hero.position).distance_to(Vector2(88, -25)), 13.0, "back on land")
		if turn == 1:
			assert_eq(ferry.part, FerryFight.Part.HELP)
			game.hero.position = Vector3(110, 0, -4)
			_run(6.0)
			assert_eq(ferry.part, FerryFight.Part.HELP, "she needs somebody beside her")
			for i: int in 60:
				game.hero.position = Vector3(89, 0, -10)
				_run(0.1)
			assert_eq(ferry.part, FerryFight.Part.WAIT if ferry.part != FerryFight.Part.ICE else FerryFight.Part.ICE)
	_go(88, -8, 3.0)
	assert_false(ferry.iced())
	World.forget("Reed")  # as after a restart
	game.walk_to("ship", "shallows")
	game.walk_to("shallows", "ship")
	game.hero.position = game.zone._place_of(0)
	assert_false(game.zone.nearby().is_empty(), "the doorpost can be read")
	assert_true(game.record.story.flags.has("ferry_quiet"))


func test_nobody_gets_stuck_when_the_ice_breaks() -> void:
	_begin("beishuo", ["fivedoors"])
	game.record.story.tasks["ferry"] = {"step": 2, "count": 0}
	game.record.story.flags.append_array(["in_house", "who_goes", "ferry_seen"])
	game.walk_to("shallows", "library")
	_go(88, -9, 1.0)
	for at: Vector3 in [Vector3(88, 0.3, -16), Vector3(88, 0.6, -24)]:
		_wait_for(FerryFight.Part.ICE, 20.0)
		_run(1.0)
		game.hero.position = at
		for i: int in 140:
			game.zone.ferry._left = minf(game.zone.ferry._left, 0.4)
			_run(0.1)
			if game.zone.ferry.part != FerryFight.Part.ICE:
				break
		_run(0.5)
		assert_gt(Fighter.flat(game.hero.position).distance_to(Vector2(88, -25)), 13.0)
	# whoever falls begins it again
	game.hero.fall()
	for i: int in 200:
		game._process(STEP)
	assert_true(game.hero.alive())
	_run(1.0)
	assert_eq(game.zone.ferry.turn, 0)


func test_the_ship_and_the_kitchen() -> void:
	_begin("zhenyue", ["fivedoors"])
	game.record.story.flags.append_array(["in_house", "who_goes"])
	game.walk_to("shallows", "library")
	_run(0.5)
	game.hero.position = game.exit_spot(World.area("shallows")["exits"][1])
	_run(0.6)
	assert_eq(game.area(), "ship")
	_run(1.6)
	assert_eq(_step("waiting"), 0)
	_go(12, 2, 1.0)
	for i: int in game.bands.size():
		if game.bands[i].kinds.has("mate"):
			for foe: Foe in game.bands[i].foes.duplicate():
				foe.fall()
				Events.felled.emit(foe)
	_run(3.0)
	await _listen(1)
	assert_eq(_step("waiting"), 1)
	assert_true(game._people.has("mate"))
	for i: int in game.zone.layout["spots"].size():
		if game.zone.layout["spots"][i]["piece"] == "ship_log":
			game.zone._read(i)
	await _listen()
	assert_eq(_step("waiting"), 2)
	await _speak("mate")
	assert_eq(_step("waiting"), 2, "not without a meal")
	game.walk_to("library", "shallows")
	_run(1.0)
	await _speak("m_shi")
	assert_eq(game.record.story.items.get("lunch", 0), 1)
	await _speak("m_shi")
	assert_eq(_step("kitchen"), 0)
	game.walk_to("ship", "shallows")
	_run(1.0)
	await _speak("mate")
	assert_eq(_step("waiting"), 3)
	game.walk_to("shallows", "ship")
	for i: int in 3:
		game._moved(game.record.story.happened("fell", "boar", game.record))
	assert_eq(_step("kitchen"), 1)
	_go(56, 61, 1.0)
	var big: Array = game.bands.filter(func(band: Band) -> bool: return band.kinds.has("great_boar"))
	assert_true(big[0].sprung, "the bank stands up")
	_run(1.5)
	for foe: Foe in big[0].foes.duplicate():
		foe.fall()
		Events.felled.emit(foe)
	_run(3.0)
	assert_true(game.record.story.flags.has("great_boar"))
	for i: int in World.finds_in("shallows", game.record).keys().slice(0, 3):
		game.pick_up(i)
	assert_eq(_step("kitchen"), 2)
	game.walk_to("library", "shallows")
	_run(1.0)
	await _speak("yan")
	assert_true(game.record.story.done.has("waiting"))
	await _speak("m_shi")
	assert_true(game.record.story.done.has("kitchen"))
	assert_eq(game.record.meal, "feast")


func test_the_house_is_full_of_people() -> void:
	_begin("wudeng", ["fivedoors"])
	game.record.story.flags.append("in_house")
	assert_gt(game.crowd.count(), 40)
	for at: Vector2 in [Vector2(-38, 3), Vector2(-32, -21), Vector2(46, 25), Vector2(0, 20)]:
		_go(at.x, at.y, 2.0)
		assert_between(game.crowd.here(), 3, Crowd.MOST, "around %s" % at)
	assert_true(World.peaceful("library"))
	assert_false(game.zone.status().contains("0"), "nobody counts enemies here")
	_go(-34.4, -9.4, 0.2)
	assert_eq(game.gate_near(), "trial_wudeng")
	Chapters.begin("one", game.record)
	assert_false(game.record.story.flags.has("in_house"))
