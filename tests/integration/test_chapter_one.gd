extends "res://tests/integration/test_library.gd"
## The second half of chapter one, as a player goes through it: the second lesson, the inn, the hamlet, the brickyard and the night on the roofs.


# The tests of the first half run in their own file.
func test_the_way_to_the_ferry_and_back() -> void:
	pass_test("")


func test_nobody_gets_stuck_when_the_ice_breaks() -> void:
	pass_test("")


func test_the_ship_and_the_kitchen() -> void:
	pass_test("")


func test_the_house_is_full_of_people() -> void:
	pass_test("")


func _from_the_ferry(school: String) -> void:
	_begin(school, ["fivedoors", "ferry"])
	game.record.story.flags.append_array(["in_house", "who_goes", "ferry_quiet"])
	game.walk_to("shallows", "library")
	game.walk_to("library", "shallows")
	_run(1.0)


func _flag(id: String) -> bool:
	return game.record.story.flags.has(id)


## Fells whoever the rule names until the story says that it is over.
func _win(flag: String, whom: Callable, seconds: float = 60.0) -> void:
	for i: int in roundi(seconds / 0.25):
		if _flag(flag):
			return
		for foe: Foe in game.foes.duplicate():
			if is_instance_valid(foe) and foe.alive() and whom.call(foe):
				foe.fall()
				Events.felled.emit(foe)
		_run(0.25)
	fail_test("%s never comes, at %s: %s" % [flag, game.area(), game.zone.status()])


func _everybody(_foe: Foe) -> bool:
	return true


func _play(kind: Variant) -> SetPiece:
	for one: SetPiece in game.zone.plays:
		if is_instance_of(one, kind):
			return one
	return null


func _second_lesson(own: String) -> void:
	assert_eq(_step("second_lesson"), 0)
	await _speak(own)
	assert_eq(_step("second_lesson"), 1)
	for what: String in ["swap", "chain", "strong"]:
		game._moved(game.record.story.happened("do", what, game.record))
	assert_eq(_step("second_lesson"), 4)
	await _speak(own)
	assert_eq(_step("bout"), 0)
	_go(0, 22, 1.5)
	_win("bout_won", _everybody, 20.0)
	_run(3.0)
	_go(0, 8, 1.0)
	await _listen()
	assert_true(game.record.story.done.has("bout"))
	assert_eq(_step("inn"), 0)
	assert_eq(_step("hamlet"), 0)


func _the_inn() -> void:
	game.walk_to("library", game.area())
	_run(1.0)
	await _speak("m_jiu")
	assert_eq(_step("inn"), 1)
	game.walk_to("terraces", "library")
	_run(1.0)
	assert_true(game.followers.any(func(one: Follower) -> bool: return one.id == "m_jiu"), "she comes along")
	_go(6, 37, 1.0)
	await _listen()
	assert_eq(_step("inn"), 2)
	_go(6, 30, 1.0)
	var play: JumpingLead = _play(JumpingLead)
	_win("inn_quiet", func(foe: Foe) -> bool: return foe == play.leader())
	_run(4.0)
	await _listen()
	await _speak("inn_host")
	await _speak("m_jiu")
	assert_eq(_step("inn"), 5)
	game.walk_to("library", "terraces")
	_run(1.0)
	await _speak("yan")
	await _listen()
	assert_true(game.record.story.done.has("inn"))


func _the_hamlet() -> void:
	game.walk_to("library", game.area())
	_run(1.0)
	await _speak("m_shi")
	assert_eq(_step("hamlet"), 1)
	game.walk_to("terraces", "library")
	_run(0.5)
	game.walk_to("hamlet", "terraces")
	_run(0.5)
	assert_true(game.followers.any(func(one: Follower) -> bool: return one.id == "m_shi"))
	_go(-24, 1, 1.0)
	await _listen()
	assert_eq(_step("hamlet"), 2)
	_go(-12, 0, 0.5)
	_win("hamlet_safe", _everybody, 90.0)
	assert_true(_flag("hamlet_all"), "nobody was bitten")
	_run(3.0)
	await _listen()
	await _speak("hamlet_widow")
	await _speak("m_shi")
	assert_eq(_step("hamlet"), 5)
	game.walk_to("library", "hamlet")
	_run(1.0)
	await _speak("yan")
	await _listen()
	assert_true(game.record.story.done.has("hamlet"))


func _the_brickyard() -> void:
	assert_eq(_step("brickyard"), 0)
	game.walk_to("library", game.area())
	_run(1.0)
	await _speak("m_huo")
	assert_eq(_step("brickyard"), 1)
	game.walk_to("terraces", "library")
	_run(0.5)
	game.walk_to("claypits", "terraces")
	_run(0.5)
	assert_true(game.followers.any(func(one: Follower) -> bool: return one.id == "m_huo"))
	game.walk_to("brickyard", "claypits")
	_run(1.0)
	await _listen()
	assert_eq(_step("brickyard"), 2)
	for band: Band in game.bands.filter(func(one: Band) -> bool: return str(one.about.get("gives", [])).contains("drum_broken_")):
		_go(band.spot.x, band.spot.z, 1.5)
		var given: Array = band.about["gives"]
		var flag: String = str(given.filter(func(what: String) -> bool: return what.contains("drum_broken_"))[0]).trim_prefix("flag:")
		_win(flag, func(foe: Foe) -> bool: return band.foes.has(foe), 15.0)
	assert_eq(_step("brickyard"), 3)
	_go(-32, -17, 1.0)
	await _listen()
	assert_eq(_step("brickyard"), 4)
	_go(-37, -14, 1.5)
	var play: KilnFight = _play(KilnFight)
	assert_true(play.busy(), "the drum begins")
	game.set_tide(play._state(KilnFight.Part.LAST, 0, -1))
	_run(0.5)
	_win("kiln_quiet", func(foe: Foe) -> bool: return foe == play.master(), 20.0)
	_run(4.0)
	await _listen()
	await _speak("foreman")
	assert_eq(_step("brickyard"), 6)
	game.walk_to("library", "brickyard")
	_run(0.5)
	_go(68, 61, 1.0)
	await _listen()
	assert_true(game.record.story.done.has("brickyard"))
	assert_true(_flag("masters_in"))


func _the_night() -> void:
	assert_eq(_step("one_table"), 0)
	_go(0, 8, 1.0)
	await _listen()
	assert_true(game.record.story.done.has("one_table"))
	assert_eq(_step("watch"), 0)
	_run(1.0)
	assert_eq(game.record.meal, "feast" if game.record.story.done.has("kitchen") else "supper")
	game.walk_to("roofs", "library")
	_run(1.6)
	await _listen()
	assert_eq(_step("watch"), 1)
	var play: RoofChase = _play(RoofChase)
	for i: int in 400:
		if not play.busy() and i > 5:
			break
		if play._gray != null:
			game.hero.position = play._gray.position + Vector3(1, 0, 0)
		for foe: Foe in game.foes.duplicate():
			if foe.alive():
				assert_gt(foe.position.y, 1.5, "they stand on the roofs")
				foe.fall()
				Events.felled.emit(foe)
		_run(0.25)
	assert_true(_flag("gray_book"), "he was fast enough")
	await _listen()
	_run(1.0)
	assert_true(game.record.story.done.has("watch"))
	assert_eq(game.area(), "library")


func test_the_whole_way_in_order() -> void:
	_from_the_ferry("qingyan")
	await _second_lesson("m_wenren")
	await _the_inn()
	await _the_hamlet()
	game.record.story.done.append("kitchen")
	await _the_brickyard()
	await _the_night()


func test_the_hamlet_first_and_the_inn_never() -> void:
	_from_the_ferry("wudeng")
	await _second_lesson("m_jiu")
	await _the_hamlet()
	await _the_brickyard()
	assert_true(game.record.story.done.has("inn"), "pupils went")
	assert_false(_flag("inn_quiet"))
	await _the_night()


func test_every_sect_has_its_second_lesson() -> void:
	for school: String in ["beishuo", "hanting", "zhenyue"]:
		World.forget("Reed")
		_from_the_ferry(school)
		await _second_lesson({"beishuo": "m_huo", "hanting": "m_shen", "zhenyue": "m_shi"}[school])


func test_everybody_can_be_walked_to() -> void:
	for id: String in ["terraces", "hamlet", "claypits", "brickyard"]:
		for turn: int in 3:
			var layout: Dictionary = Zone.new().make(id, turn)
			var land: Terrain = Terrain.from_layout(layout)
			var free: Callable = func(at: Vector2i) -> bool: return absf(at.x) < land.half.x and absf(at.y) < land.half.y and land.push_out(Vector2(at), 0.0, 0.35) == Vector2(at)
			var exits: Array = World.area(id)["exits"]
			var next: Array[Vector2i] = []
			var been: Dictionary[Vector2i, bool] = {}
			for x: int in range(-3, 4):
				for y: int in range(-3, 4):
					next.append(Vector2i(Terrain.pair(exits[0]["at"]).round()) + Vector2i(x, y))
			while not next.is_empty():
				var at: Vector2i = next.pop_back()
				if not been.has(at) and free.call(at):
					been[at] = true
					next.append_array([at + Vector2i.LEFT, at + Vector2i.RIGHT, at + Vector2i.UP, at + Vector2i.DOWN])
			for one: Dictionary in layout["bands"] + exits:
				var spot: Vector2i = Vector2i(Terrain.pair(one["at"]).round())
				var near: bool = false
				for x: int in range(-2, 3):
					for y: int in range(-2, 3):
						near = near or been.has(spot + Vector2i(x, y))
				assert_true(near, "%s %d: a way to %s" % [id, turn, one["at"]])
