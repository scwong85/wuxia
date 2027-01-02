extends "res://tests/integration/chapter_four.gd"
## The man at the bridge: a duel in which whoever moves first loses, and the fight that is the same thing.


## Reads everything that the story shows now, and takes the first answer.
func _read_all() -> void:
	for i: int in 120:
		game.learned.close()
		if game.talk.open():
			if game._playing != "":
				var line: Array = game._scene
				if line.is_empty():
					game.talk.hush()
					game._end_scene()
				else:
					game._next_line()
			else:
				game.talk.cancel()
		elif game.record.story.ahead.is_empty():
			return
		elif game.card.visible:
			game.card.visible = false
			game.record.story.ahead.remove_at(0)
		_run(0.1)


func _answer_with(what: String) -> void:
	var part: Dictionary = World.words_of("guchi", game.record)
	for one: Dictionary in part["answers"]:
		if one["then" if one.has("then") else "text"] is Array and one["then"].has("flag:" + what):
			game._answer("guchi", one)
	game.talk.cancel()


func test_chapter_three_leads_into_chapter_four() -> void:
	_later(["barefeet", "suspects", "blank", "accused", "fourroofs", "theflood"], "", 0, ["half_line"])
	_run(1.0)
	assert_true(_flag("four_begun"))
	_until(func() -> bool: return game.record.story.tasks.has("bridgeman") or game.record.story.done.has("bridgeman"), 2.0)
	assert_true(game.record.story.tasks.has("bridgeman"))
	assert_true(game._people.has("yan"))


func test_whoever_sits_until_dusk_has_won() -> void:
	_sea(2)
	_clear_the_land()
	_stand(Fighter.land.footing(Vector2(-79, -3), 0.6), 0.4)
	_until(func() -> bool: return game._playing == "bridge_him" or _flag("bridge_seen"), 2.0)
	_read_all()
	assert_true(_flag("bridge_seen"))
	_answer_with("mat_seen")
	assert_true(_flag("mat_seen"))
	_stand(Fighter.land.footing(Vector2(-71, -3), 0.6), 0.3)
	var duel: SitDuel = _play(SitDuel)
	assert_eq(_hand(), Words.say("Sit down"))
	_read_all()
	assert_true(duel.sitting)
	assert_true(game.keeps_still())
	_run(2.0)
	for i: int in 4:
		_until(func() -> bool: return not game.zone.at_hand().is_empty(), 12.0)
		_hand()
	assert_eq(duel.looked, 4)
	assert_eq(duel.moved, 0)
	game.act("light")
	assert_eq(duel.moved, 1, "that's one")
	game.act("light")
	assert_eq(duel.moved, 1, "one blow counts once")
	assert_true(_until(func() -> bool: return _flag("sat_dusk"), 120.0), "the sun goes down for everybody")
	assert_eq(duel._splashes, 3)
	assert_true(game.hero.visible)
	assert_false(game.keeps_still())
	_read_all()
	assert_true(_flag("war_told"))
	assert_eq(game.record.story.tasks["bridgeman"]["step"], 5)


func test_he_teaches_the_same_thing_standing() -> void:
	_sea(5, ["bridge_seen", "mat_seen", "sat_dusk", "war_told"])
	_clear_the_land()
	var at: Vector3 = Fighter.land.footing(Vector2(-71.5, -3), 0.6)
	_stand(at, 0.3)
	var duel: AnswerDuel = _play(AnswerDuel)
	assert_not_null(duel.man())
	assert_false(game._people.has("guchi"), "there is only one of him")
	_stand(duel.man().position - Vector3(2.5, 0, 0), 0.1)
	duel.did("strike")
	assert_eq(duel.good, 0, "whoever goes first gets nothing")
	assert_eq(duel.early, 1)
	# Whoever stays where he strikes is hit, but never beaten by it.
	_stand(at, 0.1)
	assert_true(_until(func() -> bool: return duel.part == AnswerDuel.Part.COMES, 8.0))
	_until(func() -> bool: return duel.part != AnswerDuel.Part.COMES, 4.0, false)
	assert_eq(duel.part, AnswerDuel.Part.RESTS)
	_run(0.8)
	assert_lt(game.hero.position.distance_to(at), 2.5, "he is not thrown off the bridge")
	for i: int in 3:
		_stand(at, 0.1)
		assert_true(_until(func() -> bool: return duel.part == AnswerDuel.Part.COMES, 8.0), "he comes, %d" % i)
		game.hero.position = at + Vector3(-2.4, 0, 0)
		_until(func() -> bool: return duel.part != AnswerDuel.Part.COMES, 4.0)
		assert_eq(duel.part, AnswerDuel.Part.OPEN)
		assert_eq(duel.signs().size(), 1)
		duel.did("strike")
	assert_eq(duel.good, 3)
	assert_true(_flag("gudeng_learned"))
	assert_false(game.record.art("gudeng").is_empty())
	_read_all()
	assert_true(game.record.story.done.has("bridgeman"))
	assert_true(game._people.has("guchi"), "he has sat down again")


func test_the_mender_hears_of_the_bridge_only_from_whoever_says_it() -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, "qingyan")
	Chapters.begin("four", hero)
	hero.story.flags.append("four_begun")
	hero.story.tasks["bridgeman"] = {"step": 1, "count": 0}
	var part: Dictionary = World.words_of("mender", hero)
	assert_eq(part["answers"].size(), 2)
	assert_true(part["answers"][0]["then"].has("flag:four_told"))
	assert_false(part["answers"][1]["then"].has("flag:four_told"))
	assert_eq(World.place_of("mender", hero)["area"], "library")
	for id: String in ["shu", "m_huo", "mender", "yan"]:
		assert_eq(World.place_of(id, hero)["area"], "library", id)
