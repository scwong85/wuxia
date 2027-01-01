extends "res://tests/integration/chapter_three.gd"
## Chapter three begins: bare feet, and everybody had been up.


func test_it_begins_in_the_dark() -> void:
	_chapter_three()
	await _listen()
	assert_eq(game.area(), "night")
	assert_true(game.record.story.tasks.has("barefeet"))
	_stand(Vector3(0, 0.3, -13.0), 0.4)
	await _listen()
	assert_true(_flag("bare_begun"))
	var thief: KeepStep = _play(KeepStep)
	_run(0.3)
	assert_true(thief.busy())


func _in_step(careful: bool) -> KeepStep:
	_later([], "barefeet", 1, ["bare_begun"])
	game.walk_to("night", "library")
	_run(0.3)
	var thief: KeepStep = _play(KeepStep)
	_stand(Vector3(0, 0.3, -13.0), 0.2)
	for i: int in 5400:
		if not thief.busy():
			break
		if thief.walking or not careful:
			game.hero.position.x += 0.06 * (1.0 if i % 40 < 20 else -1.0)
		_run(STEP)
	return thief


func test_who_keeps_step_is_not_heard() -> void:
	var thief: KeepStep = _in_step(true)
	assert_eq(thief.heard, 0)
	await _listen()
	assert_true(_flag("bare_kept"))
	assert_true(game.record.story.done.has("barefeet"))
	assert_true(game.record.story.tasks.has("suspects"))
	assert_eq(game.area(), "library")


func test_who_stamps_about_cannot_lose_it_either() -> void:
	var thief: KeepStep = _in_step(false)
	assert_gt(thief.heard, 2)
	await _listen()
	assert_true(_flag("bare_foot"))
	assert_false(_flag("bare_kept"))


func test_the_morning_and_the_second_night() -> void:
	_later(["barefeet"], "suspects", 0, ["bare_begun", "bare_foot"])
	_stand(Vector3(0, 0.4, 8))
	await _listen()
	assert_eq(int(game.record.story.tasks["suspects"]["step"]), 1)
	for at: Vector2 in [Vector2(-12, -20), Vector2(5, -23), Vector2(7.3, -16.9), Vector2(-7.3, -23.9)]:
		_stand(Vector3(at.x, 0.3, at.y), 0.2)
		assert_false(game.nearby().is_empty(), str(at))
		(game.nearby()["call"] as Callable).call()
		await _listen()
	assert_eq(int(game.record.story.tasks["suspects"]["step"]), 1)
	await _speak("yan")
	assert_eq(int(game.record.story.tasks["suspects"]["step"]), 2)
	await _speak("mender")
	assert_eq(game.area(), "night")
	assert_true(_flag("tonight_shi"))
	_stand(Vector3(-46.6, 0.3, 26), 0.5)
	await _listen()
	await _listen()
	assert_true(_flag("watched_one"))
	var man: GrayStroll = _play(GrayStroll)
	_run(0.3)
	assert_true(man.busy())
	for i: int in 400:
		if not man.busy():
			break
		game.hero.position = man._gray.position + Vector3(0, 0, 3)
		_run(0.25)
	await _listen()
	assert_true(_flag("gray_sheet"))
	assert_eq(game.area(), "library")
	_stand(Vector3(0, 0.4, 8), 0.4)
	await _listen()
	assert_true(game.record.story.done.has("suspects"))
	assert_true(game.record.story.tasks.has("blank"))
	assert_true(game.record.story.tasks.has("friendly"))


func test_a_bout_with_each_house() -> void:
	_later(["barefeet", "suspects"], "friendly", 0, ["nights_open"])
	for who: String in ["mo", "zhu", "shuang", "pebble", "lib_drill"]:
		var id: String = "lu" if who == "lib_drill" else who
		await _speak(who)
		assert_true(_flag("spar_" + id), id)
		_run(1.2)
		assert_true(_band_for("bested_" + id).here, id)
		_fell(_band_for("bested_" + id))
		await _listen()
		assert_true(_flag("bested_" + id), id)
	assert_true(game.record.story.done.has("friendly"))
