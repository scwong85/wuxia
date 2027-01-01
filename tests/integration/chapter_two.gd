extends "res://tests/integration/test_library.gd"
## What the tests of chapter two have in common.


# The tests of the library run in their own file.
func test_the_way_to_the_ferry_and_back() -> void:
	pass_test("")


func test_nobody_gets_stuck_when_the_ice_breaks() -> void:
	pass_test("")


func test_the_ship_and_the_kitchen() -> void:
	pass_test("")


func test_the_house_is_full_of_people() -> void:
	pass_test("")


func _chapter_two(school: String = "qingyan") -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	Chapters.begin("two", hero)
	hero.story.ahead.clear()
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(1.0)


func _in_the_reeds(flags: Array = [], step: int = -1) -> void:
	World.grounds["reeds"] = 5
	_chapter_two()
	game.record.story.flags.append_array(flags)
	if step >= 0:
		game.record.story.tasks["nexttown"] = {"step": step, "count": 0}
		game.record.story.done.append("rice")
	game.walk_to("reeds", "library")
	_run(0.5)


func _flag(id: String) -> bool:
	return game.record.story.flags.has(id)


func _play(kind: Variant) -> SetPiece:
	for one: SetPiece in game.zone.plays:
		if is_instance_of(one, kind):
			return one
	return null


func _stand(at: Vector3, seconds: float = 0.2) -> void:
	game.hero.position = at
	_run(seconds)


func _clear_the_land() -> void:
	for i: int in game.bands.size():
		var band: Band = game.bands[i]
		if not band.about.has("wave"):
			band.gone = true
			World.beat(game.area(), i, game.record)  # or the next step of the story brings them back
			game.take_away(band.scatter())


