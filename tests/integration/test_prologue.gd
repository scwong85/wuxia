extends GutTest
## The prologue from the first broom to the choice of a school, step by step as a player goes through it.

const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	StyleData.problems.clear()
	Words.use("zh")
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Prologue", 0, ""))
	game.title.visible = false
	_run(1.6)
	assert_true(game.film.open(), "a new hero sees the opening")
	assert_true(game.film.films().has("opening"))
	assert_true(game.rests() and game.hud.busy(), "the game waits for it")
	assert_eq(game.record.story.ahead[0], "film:opening", "and it comes again if it is broken off")
	game.film.cancel()
	assert_eq(Array(game.record.story.ahead), ["scene:wake"])


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _step() -> int:
	return int(game.record.story.tasks["spring"]["step"]) if game.record.opening() else -1


## Reads to the end of a scene, always with the same answer.
func _listen(answer: int = 0) -> void:
	_run(0.2 if game.talk.open() else 1.6)
	for i: int in 60:
		if not game.talk.open():
			if game.record.story.ahead.is_empty():
				return
			_run(1.6)
			if not game.talk.open():
				return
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


func _walk(to: String) -> void:
	for one: Dictionary in World.area(game.area())["exits"]:
		if one["to"] == to:
			game.hero.position = Vector3.ZERO
			_run(0.1)
			game.hero.position = game.exit_spot(one)
	_run(0.6)
	assert_eq(game.area(), to)
	await _listen()


func _beat_everybody() -> void:
	_run(0.3)
	assert_true(game.in_fight(), "somebody fights at step %d" % _step())
	for round_of_it: int in 3:
		for foe: Foe in game.foes:
			if foe.alive() and not foe.waiting:
				foe.spared = false
				foe.fall()
				Events.felled.emit(foe)
	_run(1.6)
	await _listen()


func test_the_data_is_sound() -> void:
	assert_eq(StyleData.problems, PackedStringArray())
	assert_eq(DataCheck.world("f", StyleData.world()), PackedStringArray())


func test_from_the_broom_to_a_school() -> void:
	var hero: HeroRecord = game.record
	assert_eq(game.area(), "yard")
	assert_eq(hero.school(), "")
	await _listen()
	assert_false(game.lesson().contains("{"))
	await _speak("aunt")
	assert_eq(_step(), 1)
	for i: int in 3:
		Events.thing_struck.emit("Jar", Vector3.ZERO, Vector3.ZERO, game.hero, true)
	assert_eq(_step(), 2)
	for i: int in 6:
		game.hero.press("light", game.now)
		_run(0.45)
	assert_eq(_step(), 3, "two whole chains")
	for i: int in 2:
		game.hero.kit.ready(game.hero.style())
		game.hero.press("strong", game.now)
		_run(1.0)
	assert_eq(_step(), 4, "two strong blows")
	await _speak("shu", 1)
	assert_eq(_step(), 4)
	await _speak("shu")
	assert_eq(_step(), 5)
	assert_false(game._people.has("shu"), "he fights now")
	_run(0.3)
	var foe: Foe = game.foes.filter(func(one: Foe) -> bool: return one.alive())[0]
	assert_true(foe.spared, "the lesson comes first")
	game.did("perfect")
	game.did("perfect")
	game.did("answer")
	assert_eq(_step(), 7)
	_run(0.1)
	assert_false(foe.spared)
	await _beat_everybody()
	assert_eq(_step(), 8)
	assert_true(game._people.has("shu"))
	await _speak("shu")
	assert_eq(int(hero.story.leans["ask"]), 1)
	await _speak("aunt")
	assert_eq(_step(), 10)
	assert_eq(game.remedy()["count"], 3)
	_run(0.1)
	game.use_remedy()
	_run(0.1)
	assert_gt(hero.points_left(), 0)
	assert_eq(_step(), 11)
	assert_false(game.gate_near() != "")
	hero.spread(Attributes.suggest(hero.level(), hero.hands))
	game.did("points")
	_run(0.1)
	await _walk("fair")
	assert_eq(_step(), 13)
	await _speak("mender", 1)
	await _speak("headman")
	await _speak("player")
	assert_eq(_step(), 15)
	await _walk("creek")
	assert_eq(_step(), 16)
	game.did("leap")
	_run(0.1)
	await _speak("vagrant")
	for i: int in 2:
		game.pick_up(i)
	assert_eq(_step(), 18)
	await _walk("fair")
	await _speak("player")
	await _speak("headman")
	await _walk("ring")
	assert_eq(_step(), 21)
	await _speak("m_wenren")
	assert_eq(hero.lent, "tingyu")
	assert_eq(game.hero.styles.map(func(one: Dictionary) -> String: return one["id"]), ["tingyu", "saoye"])
	assert_eq(_step(), 22)
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))
	assert_eq(again.lent, "tingyu")
	assert_eq(again.area, "ring")
	assert_true(again.opening())
	for i: int in 2:
		game.hero.press("swap", game.now)
		_run(0.4)
	game.hero.press("ultimate", game.now)
	_run(0.2)
	assert_eq(_step(), 24)
	await _beat_everybody()
	await _speak("m_shi")
	await _beat_everybody()
	await _speak("m_jiu")
	await _beat_everybody()
	assert_eq(_step(), 25)
	await _speak("headman")
	await _speak("shu")
	await _beat_everybody()
	assert_eq(_step(), 27)
	await _speak("shu")
	_run(1.0)
	assert_eq(game.area(), "dusk")
	assert_ne(game.light(), Color.WHITE)
	await _listen()
	await _speak("shu")
	assert_eq(_step(), 29)
	await _beat_everybody()
	assert_eq(_step(), 30)
	await _beat_everybody()
	assert_eq(_step(), 31)
	_run(0.3)
	game.hero.health = 10.0
	_run(0.1)
	assert_gt(game._awake, 0.0, "who would lose remembers")
	assert_eq(game.hero.tier(), Build.TOP)
	assert_eq(game.hero.health, game.hero.most_health)
	await _beat_everybody()
	assert_eq(_step(), 32)
	for who: String in ["m_wenren", "m_jiu", "m_huo", "m_shi"]:
		await _speak(who, 1)
	assert_eq(hero.school(), "")
	await _speak("m_shen")
	assert_eq(hero.school(), "hanting")
	assert_eq(Array(hero.hands), ["duanjiang"])
	assert_eq(hero.lent, "")
	assert_true(hero.art("saoye").is_empty(), "the broom stays at home")
	assert_false(hero.opening())
	_run(1.6)
	await _listen()
	_run(0.5)
	assert_eq(game.area(), World.home())
	assert_eq(hero.area, World.home())
	assert_eq(game._teachers.size(), 5)
	assert_eq(World.bands_left("any", hero), World.bands_left("any", HeroRecord.begin("Other", 0, "qingyan")), "nobody of the prologue is left")


func test_a_scene_that_was_not_seen_comes_again() -> void:
	var fresh: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(HeroRecord.begin("Fresh", 0, "").to_data())))
	assert_eq(Array(fresh.story.ahead), ["film:opening", "scene:wake"])
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data())))
	assert_eq(Array(again.story.ahead), ["scene:wake"])
	assert_eq(again.area, "yard")


func test_who_falls_in_the_prologue_gets_up_there() -> void:
	await _listen()
	game.hero.fall()
	_run(0.1)
	game.all_down()
	assert_true(game.hero.alive())
	assert_eq(game.area(), "yard")


## A chorus as in the square, with somebody who sings first.
func _chorus() -> Band:
	var hero: HeroRecord = game.record
	hero.story.ahead.clear()
	hero.story.flags.append_array(["dusk", "second"])
	hero.story.tasks["spring"] = {"step": 30, "count": 0}
	game.walk_to("dusk")
	_run(0.3)
	return game.bands[1]


func test_a_chorus_strikes_in_one_beat() -> void:
	var band: Band = _chorus()
	game.hero.position = band.spot
	var voices: Array = band.foes.filter(func(foe: Foe) -> bool: return foe.about.get("chorus", false))
	var most: int = 0
	for i: int in 600:
		game.hero.health = game.hero.most_health
		game._woke = true
		game._process(STEP)
		var together: Array = voices.filter(func(foe: Foe) -> bool: return foe.winding_up())
		most = maxi(most, together.size())
		if together.size() > 1:
			var left: Array = together.map(func(foe: Foe) -> float: return foe.form.ms)
			assert_almost_eq(float(left.max()), float(left.min()), 70.0)
	assert_gt(most, 2, "several at once")


func test_a_chorus_gets_up_until_its_singer_is_down() -> void:
	var band: Band = _chorus()
	game.hero.position = band.spot + Vector3(6, 0, 0)
	var singer: Foe = band.foes.filter(func(foe: Foe) -> bool: return foe.about.get("leads", false))[0]
	var voice: Foe = band.foes[0]
	voice.fall()
	for i: int in 330:
		game.hero.health = game.hero.most_health
		game._process(STEP)
	assert_true(voice.alive(), "somebody still sings")
	singer.fall()
	assert_false(band.up(), "and now they all wake")
	_run(6.0)
	assert_false(voice.alive())


func test_every_lesson_names_a_button_on_every_device() -> void:
	var touch: bool = Settings.on_touch
	var pad: bool = Settings.on_pad
	for device: String in ["keys", "pad", "touch"]:
		Settings.on_touch = device == "touch"
		Settings.on_pad = device == "pad"
		for what: String in ["move", "talk", "light", "strong", "ultimate", "dodge", "swap", "leap", "remedy"]:
			assert_ne(Journey._what_to_press(what), "", "%s with %s" % [what, device])
	Settings.on_touch = touch
	Settings.on_pad = pad
