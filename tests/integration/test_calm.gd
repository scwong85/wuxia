extends GutTest
## Scenes show those whom they tell about, and nobody eats or talks in a fighting stance.

const FIGHTS: PackedStringArray = ["broken", "sword_idle", "sabre_idle", "dagger_idle", "spear_idle", "staff_idle", "fist_idle"]

var game: Journey


func _begin(at: String, task: String, step: int, flags: Array = []) -> void:
	game = load("res://scenes/journey.tscn").instantiate()
	add_child_autofree(game)
	while not game.ready_to_play:
		await get_tree().process_frame
	var hero: HeroRecord = HeroRecord.begin("Lan", 0, "beishuo")
	hero.story.done.append("first_lesson")
	hero.story.flags.append_array(["ready", "in_house"] + flags)
	hero.story.tasks[task] = {"step": step, "count": 0}
	hero.area = at
	game._on_chosen(0, hero)
	game.title.visible = false
	game.film.visible = false


func _frames(count: int, until: Callable = func() -> bool: return false) -> void:
	for i: int in count:
		if until.call():
			return
		await get_tree().process_frame


func _band(kind: String) -> Band:
	return game.bands.filter(func(one: Band) -> bool: return one.kinds.has(kind))[0]


func test_the_yard_is_full_when_the_story_shows_it() -> void:
	await _begin("brickyard", "brickyard", 1)
	await _frames(400, func() -> bool: return game._playing == "yard_start")
	assert_eq(game._playing, "yard_start")
	var men: Band = game.bands.filter(func(one: Band) -> bool: return one.spot.distance_to(Vector3(-41, 0, 16)) < 3.0)[0]
	assert_true(men.here, "all of them have come")
	assert_eq(men.foes.size(), 9)
	assert_true(men.foes.all(func(foe: Foe) -> bool: return foe.visible))


func test_the_kiln_master_stands_before_his_kiln() -> void:
	await _begin("brickyard", "brickyard", 3, ["yard_seen", "told/brickyard/yard"])
	await _frames(20)
	game.record.story.ahead.clear()
	game._playing = ""
	game.talk.hush()
	game.hero.position = Vector3(-33, 0, -17)
	await _frames(400, func() -> bool: return game._playing == "kiln_start")
	assert_eq(game._playing, "kiln_start")
	var men: Band = _band("kilnmaster")
	assert_true(men.here, "he and his men are there")
	assert_true(men.holds, "and wait until it has been told")
	for foe: Foe in men.foes:
		assert_gt(Fighter.flat(foe.home).distance_to(Vector2(-41, -26)), 5.0 + 0.5 * foe.scale.x, "%s is not inside the kiln" % foe.about["name"])
	var most: int = men.foes.size()
	assert_eq(most, 14)


func test_nobody_sups_in_a_fighting_stance() -> void:
	await _begin("library", "one_table", 0)
	for id: String in ["m_wenren", "m_jiu", "m_huo", "m_shen", "m_shi", "yan"]:
		var who: Person = game._people[id]
		assert_true(Person.SEATED.has(who.player.assigned_animation), "%s sits" % id)
		assert_false(who.held.visible, "%s has put the weapon away" % id)


func test_no_calm_place_asks_for_a_fighting_clip() -> void:
	for id: String in StyleData.world()["areas"]:
		for one: Dictionary in StyleData.world()["areas"][id].get("crowd", []):
			assert_false(FIGHTS.has(one.get("clip", "idle")), "somebody in %s" % id)
	for id: String in StyleData.world()["people"]:
		var who: Dictionary = World.person(id)
		for there: Dictionary in [who] + who.get("moves", []):
			var clip: String = there.get("clip", "idle")
			assert_true(Person.clips().has(clip), "%s can do %s" % [id, clip])
			assert_true(not FIGHTS.has(clip) or there.get("area") == "dusk", "%s in %s" % [id, there.get("area")])
