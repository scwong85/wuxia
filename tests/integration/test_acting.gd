extends GutTest
## Scenes that are played instead of told: who speaks is seen, who reads sees paper, and nobody stays where a scene has put them.

const STEP: float = 1.0 / 60.0
const PLAYED: PackedStringArray = ["wake", "tag", "fair", "ring", "hold_tingyu", "hold_cangfeng", "hold_pozhen", "hold_duanjiang", "hold_hanyue", "warm_up", "bouts", "two", "won_qingyan",
	"won_wudeng", "won_beishuo", "won_hanting", "won_zhenyue", "last", "errand", "creek", "play", "deeds", "stage", "after", "yan_map"]  ## what has been rewritten so far

var game: Journey


func before_each() -> void:
	StyleData.problems.clear()
	Words.use("zh")
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	var hero: HeroRecord = HeroRecord.begin("Acting", 0, "")
	hero.story.ahead.clear()
	hero.area = "fair"
	hero.story.flags.append("ready")
	hero.story.tasks["spring"] = {"step": 2, "count": 0}
	game._on_chosen(0, hero)
	game.title.visible = false
	_run(1.6)
	game.talk.cancel()
	game._scene.clear()
	game._end_scene()
	game.record.story.ahead.clear()
	for i: int in 20:  # everybody goes back to where they belong
		_run(0.5)
		if game.acting._parts.is_empty():
			break
	assert_true(game.acting._parts.is_empty())
	game.record.story.ahead.clear()


func after_each() -> void:
	Words.use("zh")


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _press() -> void:
	(game.talk.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	await wait_process_frames(1)


func _play(lines: Array) -> void:
	game._playing = "two"
	game._scene = lines
	game._next_line()


func test_nobody_speaks_on_a_told_page() -> void:
	var told: int = 0
	var all: int = 0
	for id: String in PLAYED:
		var before: int = 0
		for line: Dictionary in World.scene(id)["lines"]:
			all += 1
			before = before + 1 if line["who"] == "" else 0
			assert_lt(before, 3, id)
			for language: String in Words.LANGUAGES:
				Words.use(language)
				var text: String = Words.say(line["text"])
				if line["who"] == "":
					told += 1
					for mark: String in ["“", "”", "「", "」"]:
						assert_false(text.contains(mark), "%s: somebody speaks on a told page: %s" % [id, text])
				else:
					assert_false(text.begins_with("~"), id)
			for answer: Dictionary in line.get("answers", []):
				for reply: String in Journey._pages_of(answer.get("reply", [])):
					assert_false(reply.begins_with("~"), "%s: %s" % [id, reply])
	assert_lt(told / 2.0, all / 6.0)


func test_who_speaks_turns_and_moves() -> void:
	game.hero.position = Fighter.land.footing(Vector2(10.5, 3.5), 0.6)
	var shu: Person = game._people["shu"]
	var home: Vector3 = shu.position
	var way: float = shu.rotation.y
	_play([{"who": "shu", "text": "A", "acts": [{"who": "shu", "clip": "wave", "to": "me"}]}, {"who": "me", "text": "B"}, {"who": "shu", "text": "C"}])
	_run(3.0)
	assert_lt(Fighter.flat(shu.position).distance_to(Fighter.flat(game.hero.position)), Acting.NEAR + 0.1, "comes to the hero")
	await _press()
	_run(0.3)
	assert_eq(str(game.hero.player.assigned_animation).trim_suffix("_tall"), "tell", "the hero speaks")
	assert_eq(game.talk._speaker.who, "")
	assert_ne(game.talk._listener.who, "", "on the other side of the box")
	await _press()
	_run(0.3)
	assert_eq(str(shu.player.assigned_animation).trim_suffix("_tall"), "tell")
	await _press()
	assert_false(game.talk.open())
	_run(4.0)
	assert_lt(shu.position.distance_to(home), 0.1, "back again")
	assert_almost_eq(angle_difference(shu.rotation.y, way), 0.0, 0.05)
	assert_true(game.acting._parts.is_empty(), "nothing is left to do")


func test_what_is_read_stands_on_paper() -> void:
	game._say_all("阿树", ["=是一个圈。", "@阿树，你看。", "~风停了。"], {}, func() -> void: pass)
	assert_eq(game.talk._speaker.who + game.talk._listener.who, "", "nobody says it")
	await _press()
	assert_ne(game.talk._listener.who, "", "the hero")
	await _press()
	assert_eq(game.talk._speaker.who + game.talk._listener.who, "", "told")
	await _press()


func test_people_who_are_gone_do_no_harm() -> void:
	_play([{"who": "shu", "text": "A"}, {"who": "headman", "text": "B"}])
	_run(0.1)
	(game._people["shu"] as Person).free()
	game._people.erase("shu")
	await _press()
	_run(0.2)
	await _press()
	_run(0.2)
	assert_false(game.talk.open())


func test_the_cloth_hangs_as_long_as_the_play_is_on() -> void:
	game.walk_to("dusk")
	_run(1.6)
	assert_null(game._cloth)
	game.record.story.flags.append("dusk")
	game._place_people_anew()
	assert_not_null(game._cloth)
	assert_true(game._people.has("noodles"), "who speaks in the play is here")
	game.record.story.flags.append("calm")
	game._place_people_anew()
	assert_null(game._cloth, "gone with the players")
