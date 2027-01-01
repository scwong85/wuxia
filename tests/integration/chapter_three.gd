extends "res://tests/integration/chapter_two.gd"
## What the tests of chapter three have in common.


func _chapter_three(school: String = "qingyan") -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	Chapters.begin("three", hero)
	hero.story.ahead.clear()
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(0.6)


## Further on in the chapter: these tasks are behind the hero, and this one is at that step.
func _later(done: Array, task: String, step: int, flags: Array = [], school: String = "qingyan") -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, school)
	Chapters.begin("three", hero)
	hero.story.ahead.clear()
	hero.story.done.append_array(done)
	hero.story.flags.append_array(flags)
	if task != "":
		hero.story.tasks[task] = {"step": step, "count": 0}
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(0.6)



## They are all struck down at once.
func _fell(band: Band) -> void:
	for foe: Foe in band.foes.duplicate():
		foe.fall()
		Events.felled.emit(foe)
	_run(Foe.YIELDS_MS / 1000.0 + 0.4)


func _band_for(flag: String) -> Band:
	return game.bands.filter(func(one: Band) -> bool: return one.about.get("gives", []).has("flag:" + flag))[0]
