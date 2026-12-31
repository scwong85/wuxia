extends "res://tests/integration/chapter_two.gd"
## What nine people did that summer, and what thirty-one were called.


func _at(area: String, from: String, tasks: Dictionary, flags: Array = []) -> void:
	for one: String in ["library", "oldcamp", "cellar", "landing", "reeds", "hamlet", "terraces"]:
		World.grounds[one] = 5
	_chapter_two()
	var story: Story = game.record.story
	story.tasks.erase("rice")
	story.done.append_array(["rice", "nexttown", "unpaid", "carts", "twoluo"])
	story.flags.append_array(["valley_open", "luo_down", "luo_heard", "luo_asked", "carts_home", "rice_signed", "two_luo", "in_house", "pack_yan", "column_awake", "feng_ditch"] + flags)
	story.items["payslip"] = 1
	for id: String in tasks:
		story.tasks[id] = {"step": tasks[id], "count": 0}
	game.walk_to(area, from)
	_run(0.3)


func _pages() -> int:
	return int(game.record.pages.get(game.record.in_use()[0], 0))


func test_nine_answers() -> void:
	_at("library", "reeds", {})
	await _speak("yan")
	assert_eq(_step("summer"), 0)
	await _speak("lib_smith")
	await _speak("lib_doctor")
	assert_true(_flag("summer_forge") and _flag("summer_doctor"))
	await _speak("muleteer")
	assert_eq(_step("summer"), 1)
	assert_eq(_pages(), 1, "a page for three")
	game.walk_to("reeds", "library")
	_run(0.3)
	await _speak("feng")
	await _speak("potter")
	assert_true(_flag("summer_ditch") and _flag("summer_jars"))
	game.walk_to("hamlet", "terraces")
	_run(0.3)
	await _speak("hamlet_widow")
	assert_eq(_step("summer"), 2)
	game.walk_to("landing", "library")
	_run(0.3)
	for id: String in ["netwoman", "boatman", "rowlock"]:
		await _speak(id)
	assert_eq(_step("summer"), 3)
	assert_eq(_pages(), 3)
	game.walk_to("library", "landing")
	_run(0.3)
	await _speak("yan")
	assert_true(game.record.story.done.has("summer"))
	assert_true(_flag("yan_trusts") and _flag("said_war"))


func test_a_grave_wants_the_right_name() -> void:
	_at("oldcamp", "reeds", {"names": 0}, ["alive_luo"])
	var graves: Array = game.zone.plays.filter(func(one: SetPiece) -> bool: return one is NamelessGrave)
	assert_eq(graves.size(), 3)
	var grave: NamelessGrave = graves.filter(func(one: NamelessGrave) -> bool: return one._about["name"] == "he")[0]
	_stand(grave.place([0, 1.2]))
	(grave.at_hand()["call"] as Callable).call()
	assert_true(game.talk.open(), "one can only look")
	await _listen()
	game.record.story.flags.append_array(["remembers_he", "remembers_bai"])
	assert_eq(grave.known().size(), 2)
	grave._ask()
	await _listen(1)
	assert_false(_flag("named_he"), "that was not his")
	grave._ask()
	await _listen(0)
	assert_true(_flag("named_he"))
	_run(0.3)
	assert_true(grave.at_hand().is_empty())
	assert_true(grave._written)


func test_thirty_one_names() -> void:
	_at("library", "reeds", {}, ["cellar_kept", "keeper_relieved", "hamlet_safe"])
	await _speak("lib_steward")
	assert_eq(_step("names"), 0)
	assert_true(_flag("alive_luo"))
	for place: Array in [["oldcamp", "reeds", "gao"], ["hamlet", "terraces", "four_husbands"], ["reeds", "library", "postkeeper"], ["landing", "library", "oldswimmer"]]:
		game.walk_to(place[0], place[1])
		_run(0.3)
		await _speak(place[2])
	assert_eq(_step("names"), 1)
	for id: String in NamelessGrave.NAMES:
		assert_true(_flag("remembers_" + id), id)
		game._after_talk(game.record.story.act(["flag:named_" + id], game.record))
	assert_eq(_step("names"), 2)
	game.walk_to("library", "landing")
	_run(0.3)
	await _speak("keeper")
	assert_eq(_step("names"), 3)
	game.walk_to("oldcamp", "reeds")
	_run(0.3)
	var row: NamelessGrave = game.zone.plays.filter(func(one: SetPiece) -> bool: return one is NamelessGrave and one._about["name"] == "seven")[0]
	_stand(row.place([3, 1.2]))
	(row.at_hand()["call"] as Callable).call()
	await _listen()
	assert_eq(_step("names"), 4)
	var before: float = game.hero.most_qi
	game.walk_to("library", "oldcamp")
	_run(0.3)
	await _speak("lib_steward")
	assert_true(game.record.story.done.has("names"))
	assert_almost_eq(game.hero.most_qi, before + 10.0, 0.01)
	game._after_talk(game.record.story.act(["gift:thirty_one"], game.record))
	assert_almost_eq(game.hero.most_qi, before + 10.0, 0.01, "only once")


func test_shoes_make_a_better_shu() -> void:
	var before: Follower = autofree(Follower.new("shu", 100.0))
	var after: Follower = autofree(Follower.new("shu", 100.0, 0.2))
	assert_gt(after.build.plus("damage"), before.build.plus("damage"))
