extends GutTest
## The prologue from the well behind the mill to the choice of a school, step by step as a player goes through it.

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
	assert_eq(Array(game.record.story.ahead), ["card:prologue", "scene:wake"])
	_run(0.2)
	assert_true(game.card.open(), "then the name of the chapter")
	assert_true(game.rests() and game.hud.busy())
	game.card.skip()
	assert_eq(Array(game.record.story.ahead), ["scene:wake"])


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _step() -> int:
	return int(game.record.story.tasks["spring"]["step"]) if game.record.opening() else -1


## Reads to the end of a scene, always with the same answer.
## The scene after a move must not cover it: it comes once the move is over and what it threw has landed.
func _let_it_end() -> void:
	_run(0.1)
	assert_eq(game.hero.state, FightState.Kind.ATTACK)
	for i: int in 600:
		if game.talk.open():
			break
		_run(STEP)
		if game.talk.open():
			assert_ne(game.hero.state, FightState.Kind.ATTACK, "the blow is over")
			assert_false(game.missiles.busy(), "nothing is in the air")
	assert_true(game.talk.open(), "then the scene comes")


func _listen(answer: int = 0) -> void:
	_run(0.2 if game.talk.open() else 1.6)
	for i: int in 60:
		if not game.talk.open():
			if game.record.story.ahead.is_empty():
				return
			game.card.skip()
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


## Meets the master, wins the bout with their weapon alone and hears them out.
func _bout(who: String, style: String, tallies: int) -> void:
	await _speak(who)
	assert_eq(Array(game.record.lent), [style], "only the weapon of %s" % who)
	assert_eq(game.hero.styles.map(func(one: Dictionary) -> String: return one["id"]), [style])
	await _beat_everybody()
	assert_eq(int(game.record.story.items.get("tally", 0)), tallies)


func test_from_the_well_to_a_school() -> void:
	var hero: HeroRecord = game.record
	assert_eq(game.area(), "yard")
	assert_eq(hero.school(), "")
	await _listen()
	assert_false(game.lesson().contains("{"))
	assert_true(game.hero.bare, "there is nothing to fight with yet")
	assert_false(game.hero.held.visible)
	assert_eq(game.hero.stance(), "idle")
	for what: String in ["light", "strong", "ultimate", "swap"]:
		game.hero.press(what, game.now)
		_run(0.3)
		assert_eq(game.hero.stance(), "idle", "%s does nothing" % what)
	await _speak("aunt")
	assert_eq(_step(), 0, "first the name tag")
	game.pick_up(0)
	await _listen()
	assert_eq(_step(), 1)
	await _speak("aunt")
	assert_eq(_step(), 2)
	assert_eq(int(hero.story.leans["ask"]), 1)
	await _walk("fair")
	assert_eq(_step(), 3)
	await _speak("mender", 1)
	await _speak("washer")
	await _speak("headman")
	assert_eq(_step(), 4)
	await _walk("ring")
	assert_eq(_step(), 5)
	assert_true(game.hero.bare)
	await _speak("m_shi", 1)
	assert_true(game.hero.bare, "not yet")
	await _speak("m_shi")
	_run(0.1)
	assert_eq(Array(hero.lent), ["hanyue"])
	assert_false(game.hero.bare)
	assert_true(game.hero.iron.visible, "iron on the arms and legs")
	assert_false(game.hero.held.visible)
	assert_eq(hero.inner, "", "no 内功 at the Trial")
	assert_eq(game.hero.build.inner, "")
	assert_eq(_step(), 6)
	await _speak("m_huo")
	assert_eq(Array(hero.lent), ["hanyue"], "one thing at a time")
	for i: int in 8:
		game.hero.press("light", game.now)
		_run(0.45)
	assert_eq(_step(), 7, "two whole chains")
	for i: int in 2:
		game.hero.kit.ready(game.hero.style())
		game.hero.press("strong", game.now)
		if i == 0:
			_run(1.2)
	_let_it_end()
	await _listen()
	assert_eq(_step(), 8, "two strong blows")
	await _speak("shu", 1)
	assert_eq(_step(), 8)
	await _speak("shu")
	assert_eq(_step(), 9)
	assert_false(game._people.has("shu"), "he fights now")
	_run(0.3)
	var foe: Foe = game.foes.filter(func(one: Foe) -> bool: return one.alive())[0]
	assert_true(foe.spared, "the lesson comes first")
	game.did("perfect")
	game.did("perfect")
	assert_eq(_step(), 10)
	foe.break_open()  # this is what the exercise itself brings about
	foe.receive(game.hero, {"damage": 5000.0, "posture": 50.0, "heavy": true, "finisher": true}, Vector3.RIGHT)
	assert_true(foe.alive(), "not even a finishing blow ends the lesson")
	foe.fall()
	_run(0.1)
	assert_true(foe.alive())
	assert_false(hero.story.flags.has("won_shu"))
	hero.story.flags.append("won_shu")  # a save from before this was so
	World.beat("ring", 0, hero)
	assert_false(World.roams("ring", 0, hero))
	World.take_up_lessons("ring", hero)
	assert_true(World.roams("ring", 0, hero), "he comes back for the lesson")
	game.did("answer")
	assert_eq(_step(), 11)
	World.take_up_lessons("ring", hero)
	_run(0.1)
	assert_false(foe.spared)
	await _beat_everybody()
	assert_eq(_step(), 12)
	await _speak("shu")
	assert_eq(_step(), 13)
	assert_eq(game.remedy()["count"], 3)
	_run(0.1)
	game.use_remedy()
	_run(0.1)
	assert_gt(hero.points_left(), 0)
	assert_eq(_step(), 14)
	assert_false(game.gate_near() != "")
	hero.spread(Attributes.suggest(hero.level(), hero.in_hands()))
	game.did("points")
	await _listen()
	assert_eq(_step(), 15)
	await _speak("m_huo")
	assert_eq(Array(hero.lent), ["pozhen", "hanyue"])
	assert_eq(game.hero.styles.map(func(one: Dictionary) -> String: return one["id"]), ["pozhen", "hanyue"])
	assert_true(game.hero.held.visible)
	assert_false(game.hero.iron.visible)
	assert_eq(_step(), 16)
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))
	assert_eq(Array(again.lent), ["pozhen", "hanyue"])
	assert_eq(again.area, "ring")
	assert_true(again.opening())
	assert_eq(int(again.story.tasks["spring"]["step"]), 16)
	for i: int in 2:
		game.hero.press("swap", game.now)
		_run(0.4)
	await _listen()
	assert_eq(_step(), 17)
	game.hero.press("ultimate", game.now)
	_run(0.2)
	assert_eq(_step(), 18)
	_run(1.5)
	await _bout("m_shi", "hanyue", 1)
	await _bout("m_huo", "pozhen", 2)
	await _bout("m_wenren", "tingyu", 3)
	await _bout("m_jiu", "cangfeng", 4)
	assert_eq(_step(), 18, "four are not enough")
	await _bout("m_shen", "duanjiang", 5)
	assert_eq(hero.inner, "")
	assert_eq(_step(), 19)
	await _speak("headman")
	await _speak("shu")
	await _beat_everybody()
	assert_eq(_step(), 21)
	await _speak("shu")
	_run(1.0)
	await _listen()
	assert_eq(game.area(), "fair")
	assert_eq(_step(), 22)
	assert_true(hero.story.flags.has("errand"))
	await _walk("creek")
	assert_eq(_step(), 23)
	game.did("leap")
	_run(0.1)
	await _speak("vagrant")
	for i: int in 2:
		game.pick_up(i)
	assert_eq(_step(), 25)
	await _walk("fair")
	await _speak("player")
	_run(1.0)
	assert_eq(game.area(), "dusk")
	assert_ne(game.light(), Color.WHITE)
	await _listen()
	assert_eq(game.mood()[0], "calm")
	await _speak("shu")
	assert_eq(_step(), 27)
	await _beat_everybody()
	assert_eq(_step(), 28)
	assert_false(game.in_fight())
	assert_eq(game.mood()[0], "fight", "the music goes on between the fights of the square")
	assert_true(game._people.has("shu"), "Shu stands on the stage already")
	await _beat_everybody()
	assert_eq(_step(), 29)
	_run(0.3)
	_check_the_stage()
	game.hero.position = Vector3(8.4, 0, 4.4)
	_run(0.1)
	game.hero.health = 10.0
	_run(0.1)
	assert_gt(game._awake, 0.0, "who would lose remembers")
	assert_eq(game.hero.tier(), Build.TOP)
	assert_eq(game.hero.health, game.hero.most_health)
	await _beat_everybody()
	assert_eq(_step(), 30)
	assert_eq(game.mood()[0], "calm")
	for who: String in ["m_wenren", "m_jiu", "m_huo", "m_shi"]:
		await _speak(who, 1)
	assert_eq(hero.school(), "")
	await _speak("m_shen")
	assert_eq(hero.school(), "hanting")
	assert_eq(Array(hero.hands), ["duanjiang"])
	assert_true(hero.lent.is_empty())
	assert_true(hero.art("saoye").is_empty(), "the broom stays at home")
	assert_false(hero.opening())
	_run(1.6)
	await _listen()
	_run(0.5)
	assert_eq(game.area(), "oldroad", "the first chapter begins")
	_run(0.5)
	assert_true(hero.story.tasks.has("first_lesson"))
	assert_eq(game.followers[0].id, "m_shen")
	game.walk_to("village", "oldroad")
	assert_eq(hero.area, World.home())
	assert_eq(game._teachers.size(), 5)
	assert_eq(World.bands_left("any", hero), World.bands_left("any", HeroRecord.begin("Other", 0, "qingyan")), "nobody of the prologue is left")


func test_an_older_prologue_begins_anew() -> void:
	var data: Dictionary = game.record.to_data()
	data["story"]["edition"] = 1
	data["story"]["tasks"]["spring"]["step"] = 14
	data["story"]["flags"] = ["trial"]
	data["lent"] = "tingyu"
	data["area"] = "ring"
	data["xp"] = 75
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(data)))
	assert_true(again.unarmed())
	assert_eq(again.area, "yard")
	assert_eq(int(again.story.tasks["spring"]["step"]), 0)
	assert_true(again.story.flags.is_empty())
	assert_eq(int(again.xp), 75, "what was learned stays")


func test_a_long_speech_comes_page_by_page() -> void:
	await _listen()
	game._say_all("somebody", ["one", "~two", "three"], {"yes": game.talk.cancel})
	var seen: Array = []
	for i: int in 3:
		var all: Array = game.talk.find_children("*", "Button", true, false)
		seen.append(all.any(func(one: Button) -> bool: return one.text == "yes"))
		(all[0] as Button).pressed.emit()
		await wait_process_frames(1)
	assert_eq(seen, [false, false, true], "the answer comes last")
	assert_false(game.talk.open())


func test_a_scene_that_was_not_seen_comes_again() -> void:
	var fresh: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(HeroRecord.begin("Fresh", 0, "").to_data())))
	assert_eq(Array(fresh.story.ahead), ["film:opening", "card:prologue", "scene:wake"])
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


## Shu alone is on the stage, looks like Shu, and the bar at the top is Shu's.
func _check_the_stage() -> void:
	var great: Array = game.foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.rank() == "boss")
	assert_eq(great.size(), 1)
	var shu: Foe = great[0]
	assert_true(shu.visible)
	assert_eq(shu.about["id"], "shu_leads")
	assert_eq(shu.appearance, Appearance.stranger(World.person("shu")["look"]))
	assert_almost_eq(shu.position.y, 0.45, 0.02, "on the boards")
	assert_false(game._people.has("shu"), "nobody stands there twice")
	for foe: Foe in game.foes:
		if foe.alive() and foe != shu:
			assert_gt(foe.position.z, -3.5, "the others stand before the stage")
	assert_true(game.signs().any(func(one: Dictionary) -> bool: return one["text"] == shu.title()) or game.band_of(shu).since < 1.3, "Shu's name is over Shu's head")


func test_the_last_fight_from_a_save() -> void:
	var hero: HeroRecord = game.record
	hero.story.ahead.clear()
	hero.story.flags.append_array(["trial", "dusk", "chorus", "held", "second", "silent", "third"])
	hero.story.tasks["spring"] = {"step": 29, "count": 0}
	hero.lent = PackedStringArray(["tingyu", "pozhen"])
	hero.area = "dusk"
	game._on_chosen(0, HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data()))))
	assert_eq(game.area(), "dusk")
	_run(1.6)
	_check_the_stage()
	var shu: Foe = game.foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.rank() == "boss")[0]
	assert_gt(game.hero.position.x, 3.5, "on the same side of the creek")
	game._woke = true
	for spot: Vector3 in [Vector3(8.4, 0, 4.4), Vector3(20, 0, 6), Vector3(15, 0, -1), Vector3(12, 0.45, -5)]:
		game.hero.position = spot
		for i: int in 240:
			game.hero.health = game.hero.most_health
			game._process(STEP)
			if i % 40 == 0:
				assert_true(shu.ground.grow(0.05).has_point(Fighter.flat(shu.position)), "Shu keeps the stage")
		assert_almost_eq(shu.position.y, 0.45, 0.02)


## A chorus as in the square, with somebody who sings first.
func _chorus() -> Band:
	var hero: HeroRecord = game.record
	hero.story.ahead.clear()
	hero.story.flags.append_array(["dusk", "second"])
	hero.story.tasks["spring"] = {"step": 28, "count": 0}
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


## One line for each of the five masters, and the camera on the one it speaks of.
func test_the_masters_are_shown_as_they_are_told() -> void:
	await _listen()
	game.record.story.ahead.clear()
	game.record.story.flags.append("ready")
	game.record.story.tasks["spring"] = {"step": 2, "count": 0}
	game.walk_to("fair")
	_run(1.6)
	var names: Dictionary[String, String] = {"m_wenren": "闻人先生", "m_jiu": "无灯巷的九姨", "m_huo": "霍校尉", "m_shen": "沈宫主", "m_shi": "石长老"}
	var seen: Dictionary[String, bool] = {}
	for line: Dictionary in World.scene("fair")["lines"]:
		var told: String = Words.say(line["text"])
		if line["who"] != "shu" or not line.has("at"):
			continue
		var here: Array = names.keys().filter(func(one: String) -> bool: return told.contains(names[one]))
		assert_lt(here.size(), 2, told)
		for one: String in here:
			seen[one] = true
			assert_true(line.has("at"), told)
			assert_lt(Terrain.pair(line["at"]).distance_to(Fighter.flat(game._people[one].position)), 0.6, told)
			game._glance = Fighter.land.footing(Terrain.pair(line["at"]), 0.6)
			game._process(0.01)
			assert_true(game._people[one].visible, "the hero stands far away, and still %s is seen" % one)
	assert_eq(seen.size(), 5)
	assert_not_null(game._people["m_wenren"]._carried, "the book")
	assert_not_null(game._people["m_shi"]._carried, "the bowl")


func test_a_save_without_shu_goes_on() -> void:
	var stuck: HeroRecord = HeroRecord.begin("Stuck", 0, "")
	stuck.story.ahead.clear()
	stuck.story.flags = ["ready", "trial", "armed", "spar", "won_shu"]
	stuck.story.seen = ["fair", "ring"]
	stuck.story.tasks = {"spring": {"step": 10, "count": 0}}
	stuck.borrow("hanyue")
	stuck.area = "ring"
	game._on_chosen(0, HeroRecord.from_data(JSON.parse_string(JSON.stringify(stuck.to_data()))))
	game.title.visible = false
	_run(1.6)
	await _listen()
	assert_eq(game.area(), "ring")
	assert_eq(_step(), 10)
	var there: Array = game.foes.filter(func(one: Foe) -> bool: return one.alive() and not one.waiting)
	assert_true(game.bands[0].up() and not game.bands[0].gone, "Shu is back")
	assert_gt(there.size(), 0)
	assert_false(game._people.has("shu"))
	game.hero.position = Vector3(3, 0, 0)  # away from the way out
	_run(0.5)
	assert_true(game.in_fight())
	game.did("answer")
	assert_eq(_step(), 11)
	_run(0.1)
	await _beat_everybody()
	assert_eq(_step(), 12, "and the bout can be won")
