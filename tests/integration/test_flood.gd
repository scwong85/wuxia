extends "res://tests/integration/chapter_three.gd"
## The Flood and One Question, and what there is to do on quiet evenings: five bowls, paste, and the watch.

const BEFORE: Array = ["barefeet", "suspects", "blank", "accused", "fourroofs"]


func test_from_the_sickbed_to_the_lotus() -> void:
	_later(BEFORE, "theflood", 0, ["ruler_down", "dujian_met"])
	game.walk_to("library", "rain")
	_stand(Vector3(30.6, 0, -13), 0.5)
	await _listen()
	assert_true(_flag("fever_told"))
	_stand(Vector3(9.4, 0.3, -27.9), 0.5)
	await _listen()
	assert_true(_flag("lotus_seen"))
	_run(0.5)
	assert_eq(game.area(), "flood")
	assert_gt(game.hero.position.y, 7.0, "at the top of the stairs")


func _down(step: int, flags: Array = []) -> LowerStacks:
	_later(BEFORE, "theflood", step, ["lotus_seen"] + flags)
	game.walk_to("flood", "library")
	_run(0.3)
	return _play(LowerStacks)


func _walk(to: Vector2, seconds: float = 12.0) -> void:
	for i: int in ceili(seconds / 0.1):
		var gap: Vector2 = to - Fighter.flat(game.hero.position)
		if gap.length() < 0.4:
			break
		var on: Vector2 = Fighter.flat(game.hero.position) + gap.limit_length(0.45)
		game.hero.position = Vector3(on.x, Fighter.land.surface(on, game.hero.position.y + 0.1), on.y)
		_run(0.05)


func test_three_floors_and_a_block() -> void:
	var under: LowerStacks = _down(2)
	assert_eq(under.stage, 0)
	_walk(Vector2(-10, 1))
	assert_lt(game.hero.position.x, -22.0, "the water is in the way")
	assert_gt(game.hero.position.y, 4.8)
	var floors: Array[float] = [7.9, 3.6, 1.8]
	for i: int in 3:
		var gate: Vector3 = under._gate(i)
		assert_almost_eq(gate.y, floors[i], 0.1)
		_stand(gate + Vector3(-0.4, 0, 0.9), 0.3)
		assert_false(under.at_hand().is_empty(), "sluice %d" % i)
		under.at_hand()["call"].call()
		_run(8.0)
		if game.talk.open():
			await _listen()
		assert_true(_flag("flood_%d" % (i + 1)))
	assert_eq(under.status(), "", "nobody fights here")
	assert_true(game.foes.is_empty())
	game.hero.position = Vector3(9, Fighter.land.surface(Vector2(9, 1)), 1)
	for i: int in 3:
		var at: Vector3 = under.place(under._about["shelves"][i])
		assert_almost_eq(at.y, 0.0, 0.1)
		_stand(at + Vector3(0, 0, 0.3), 0.3)
		if game.talk.open():
			await _listen()
		assert_false(under.at_hand().is_empty(), "shelf %d" % i)
		under.at_hand()["call"].call()
		_run(0.4)
	await _listen()
	assert_true(_flag("block_found"))


func test_it_stays_dry() -> void:
	var under: LowerStacks = _down(3, ["flood_1", "flood_2", "flood_3"])
	assert_eq(under.stage, 3)
	assert_lt(under.level, 0.0)


func test_one_question_and_half_a_line() -> void:
	for answer: int in 3:
		_down(4, ["flood_1", "flood_2", "flood_3", "block_found"])
		_stand(Vector3(-28.6, 6.9, 0), 0.5)
		await _listen(answer)
		assert_true(_flag(["yan_spoke", "yan_named", "yan_mice"][answer]))
		assert_eq(_flag("yan_sure"), answer != 1)
		_run(0.5)
		assert_eq(game.area(), "night")
	_stand(Vector3(-7.3, 0.3, -12), 0.5)
	await _listen()
	assert_true(_flag("half_line"))
	assert_true(game.record.story.done.has("theflood"))
	_run(0.5)
	assert_eq(game.area(), "library")


func test_five_bowls() -> void:
	_later(["barefeet", "suspects", "blank"], "accused", 0, ["bean_kitchen"])
	game.walk_to("library", "night")
	await _speak("m_shi", 0)
	for who: String in ["m_jiu", "m_huo", "m_shen", "m_wenren"]:
		await _speak(who, 0)
	assert_eq(game.record.story.tasks["bowls"]["step"], 1)
	for where: Array in [["library", "flour"], ["papercreek", "sugarcone"], ["papercreek", "sesame"], ["cliff", "coldwater"], ["cliff", "mushrooms"]]:
		if game.area() != where[0]:
			game.walk_to(where[0], "library")
		_run(0.2)
		var found: bool = false
		for i: int in World.finds_in(where[0], game.record):
			if World.find(where[0], i).get("thing", "") == where[1]:
				var at: Vector3 = Fighter.land.footing(Terrain.pair(World.find(where[0], i)["at"]), 0.6)
				assert_true(Fighter.land.push_out(Fighter.flat(at), at.y, 0.3).distance_to(Fighter.flat(at)) < 0.5)
				game.pick_up(i)
				found = true
				break
		assert_true(found, where[1])
	assert_eq(game.record.story.tasks["bowls"]["step"], 6)
	game.walk_to("library", "cliff")
	await _speak("m_shi", 0)
	await _listen()
	assert_true(game.record.story.done.has("bowls"))
	assert_eq(game.record.pouch.get("coldnoodles", 0), 3)


func test_a_meal_that_lasts() -> void:
	assert_eq(int(Craft.about("coldnoodles")["lasts"]), 3)
	_later(BEFORE, "theflood", 0)
	game.record.pouch["coldnoodles"] = 1
	assert_true(Craft.eat("coldnoodles", game.record))
	game.record.meals_over = 2
	var again: HeroRecord = HeroRecord.from_data(game.record.to_data())
	assert_eq(again.meals_over, 2)


func test_three_evenings() -> void:
	_later(["barefeet", "suspects", "blank"], "theflood", 0, ["in_house"])
	game.walk_to("library", "night")
	await _speak("mender", 0)
	await _speak("mender", 1)
	assert_true(_flag("paste_one"))
	await _speak("mender", 1)
	assert_false(_flag("paste_two"), "not before the cliff")
	game.record.story.done.append("accused")
	await _speak("mender", 0)
	assert_false(_flag("paste_two"), "the wrong page")
	await _speak("mender", 1)
	assert_true(_flag("under_page"))
	game.record.story.done.append("fourroofs")
	await _speak("mender", 0)
	assert_true(_flag("song_known"))
	assert_true(game.record.story.done.has("paste"))


func test_the_watch_can_be_taken_again() -> void:
	_later(BEFORE, "theflood", 0, ["rain_learned", "roofs_held", "ruler_comes", "ruler_down", "at0_pebble", "at1_mo", "at2_shuang", "at3_zhu"])
	for turn: int in 2:
		game.walk_to("library", "rain")
		var always: Dictionary = World.area("library")["board"]["always"][0]
		assert_true(Story.all_hold(always["if"], game.record))
		game.board.open()
		game.board._set_out(always["then"])
		for i: int in 80:  # the notice of the last night may still be up
			_run(0.1)
			if game.area() == "rain":
				break
		assert_eq(game.area(), "rain", "round %d, ahead %s, talk %s, fight %s" % [turn, game.record.story.ahead, game.talk.open(), game.in_fight()])
		if game.area() != "rain":
			return
		var watch: FourRoofs = game.zone.plays.filter(func(one: SetPiece) -> bool: return one is FourRoofs and (one as FourRoofs).again())[0]
		_run(0.3)
		assert_eq(watch.part, 1)
		assert_true(watch.busy())
		assert_gt(game.bands.filter(func(one: Band) -> bool: return not one.gone and watch.has(one)).size(), 2, "they come every time")
		watch._go_to(watch._first() + 4 * FourRoofs.PARTS)
		_run(FourRoofs.LULL + 0.5)
		assert_true(watch.spent())


func test_four_different_nights() -> void:
	assert_ne(FourRoofs.plan_for(2, 0), FourRoofs.plan_for(2, 1))
	assert_eq(FourRoofs.plan_for(2, 1), FourRoofs.plan_for(2, 1))
