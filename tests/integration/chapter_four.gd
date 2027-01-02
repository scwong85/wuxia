extends "res://tests/integration/chapter_three.gd"
## What the tests of chapter four have in common.


func _sea(step: int = 2, flags: Array = [], school: String = "qingyan") -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	Chapters.begin("four", hero)
	hero.story.ahead.clear()
	hero.story.flags.append("four_begun")
	hero.story.flags.append_array(flags)
	hero.story.tasks["bridgeman"] = {"step": step, "count": 0}
	hero.area = "bamboosea"
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(0.6)


func _stalks() -> Stalks:
	return game.zone.stalks


## Strikes this stalk until it gives way, from behind, so that it falls that way.
func _cut(thing: int, way: Vector2) -> void:
	for i: int in 3:
		if game.things().stands(thing):
			game.things().strike(thing, game.hero, Vector3(way.x, 0, way.y), true)


func _until(so: Callable, seconds: float, steady: bool = true) -> bool:
	for i: int in ceili(seconds / 0.1):
		if so.call():
			return true
		if steady:
			game.hero.health = game.hero.most_health
		game.learned.close()
		_run(0.1)
	return so.call()


## Does what the button over the hero offers now.
func _hand() -> String:
	var there: Dictionary = game.zone.at_hand()
	if there.is_empty():
		return ""
	(there["call"] as Callable).call()
	return there["text"]
