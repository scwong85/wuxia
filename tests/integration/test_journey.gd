extends GutTest
## The way through a run: rooms, finds, doors, death and the way home.

const STEP: float = 1.0 / 60.0

var game: Journey


func before_each() -> void:
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _clear_room() -> void:
	for i: int in 400:
		if game.tide >= Journey.CLEARED:
			return
		if game._has_goal():
			game.hero.position = game.goal()
		for foe: Foe in game.foes:
			if foe.alive():
				foe.fall()
				Events.felled.emit(foe)
		_run(0.1)


func test_home_comes_first() -> void:
	assert_false(game.in_run())
	assert_eq(game.place, 1)
	assert_eq(game.hero.styles.size(), 1)
	assert_eq(game.hero.tier(), 0)
	game.hero.press("swap", game.now)
	_run(0.05)
	assert_eq(game.hero.slot, 0)


func test_points_are_spent_in_the_book() -> void:
	game.record.xp = HeroRecord.xp_for(10)
	game.wear_record()
	game.ledger.open("points")
	var press: Callable = func(text: String) -> void:
		for one: Button in game.ledger.find_children("*", "Button", true, false):
			if one.text == text and not one.disabled:
				one.pressed.emit()
				await wait_process_frames(2)
				return
		fail_test("no button %s" % text)
	await press.call("+5")
	assert_eq(game.record.points_left(), 18, "nothing counts before it is confirmed")
	await press.call("Confirm")
	assert_eq(game.record.points_left(), 13)
	await press.call("Suggested")
	await press.call("Confirm")
	assert_eq(game.record.points_left(), 0)
	assert_almost_eq(game.hero.most_health, game.record.life(), 0.01)
	assert_gt(game.hero.most_qi, 100.0)
	await press.call("All back")
	await press.call("Confirm")
	assert_eq(game.record.points_left(), 18)
	assert_eq(game.hero.most_qi, 100.0)


func test_the_bag() -> void:
	for i: int in 14:
		game.record.take(Loot.roll(game._rng, 1 + i % 5, 0.2))
	var bag: BagPage = game.ledger.bag
	game.ledger.open("gear")
	assert_eq(bag._tiles.size(), game.record.gear.size() + game.record.worn.size())
	bag.next_kind(1)
	assert_eq(bag.kind, "weapon")
	for item: Dictionary in bag._tiles.values():
		assert_eq(Loot.slot_of(item), "weapon")
	# The plain weapon of the beginning may lie in front, and nobody buys that one.
	var wanted: Dictionary = game.record.gear.filter(func(item: Dictionary) -> bool: return not Loot.is_simple(item))[0]
	bag.kind = Loot.slot_of(wanted)
	game.ledger.refresh()
	bag._choose(wanted)
	bag.wear()
	assert_true(game.record.worn.values().any(func(item: Dictionary) -> bool: return is_same(item, wanted)))
	bag.wear()
	assert_false(game.record.worn.values().any(func(item: Dictionary) -> bool: return is_same(item, wanted)), "a second time takes it off")
	bag._choose(wanted)  # after a swap the piece that came off may be the chosen one
	var had: int = game.record.gear.size()
	bag.sell()
	assert_eq(game.record.gear.size(), had - 1)
	assert_gt(game.record.silver, 0)
	game.ledger.close()


func test_red_numbers_count_what_waits() -> void:
	assert_eq(game.waiting(), 0)
	game.record.xp = HeroRecord.xp_for(3)
	assert_eq(game.waiting(), 4)
	game.record.styles["tingyu"]["points"] = 120.0
	game.record.pages["tingyu"] = 1
	assert_eq(game.waiting(), 5, "a breakthrough waits as well")
	game.ledger.open("self")
	assert_eq(game.ledger.find_children("*", "Badge", true, false).filter(func(one: Badge) -> bool: return one.number > 0).size(), 0 if not game.ledger.visible else 2)
	game.ledger.close()


func test_another_art_is_taken_up() -> void:
	game.record.learn("duanjiang")
	game.record.learn("pozhen")
	game.ledger.open("arts")
	assert_eq(game.ledger.arts._others(game.record, 0), ["duanjiang"], "only the one of the other hand, which comes with its weapon")
	game.record.wear(game.record.gear.size() - 1, 0)
	assert_eq(game.record.hands[0], "pozhen", "the spear brings its style")
	game.record.learn("tieshuan")
	game.ledger.arts._place = 0
	game.ledger.refresh()
	game.ledger.arts._take(game.record, "tieshuan")
	assert_eq(game.record.hands[0], "tieshuan")
	assert_eq(game.hero.styles[0]["id"], "tieshuan")
	assert_eq(game.ledger.arts._place, -1)
	game.ledger.close()


func test_a_weapon_without_a_style() -> void:
	game.record.gear.append({"base": "cold_iron", "grade": 3, "tier": 2, "traits": [["keen", 9], ["hardy", 12], ["long", 5]], "family": "long"})
	game.record.wear(0, 0)
	game.wear_record()
	assert_true(game.hero.bare)
	game.ledger.open("arts")
	assert_true(game.ledger.find_children("*", "Label", true, false).any(func(one: Label) -> bool: return one.text.begins_with("没有合适的武学")))
	game.ledger.close()
	game.record.wear(0, 1)
	game.wear_record()
	assert_false(game.hero.bare)
	assert_eq(game.hero.styles.map(func(one: Dictionary) -> String: return one["id"]), ["tingyu"], "the hand without a style is left out")
	game.record.learn("pozhen")
	game.wear_record()
	var life: float = game.hero.most_health
	game.hero.health = life * 0.5
	game.hero.qi = 40.0
	game.hero.swap()
	assert_lt(game.hero.most_health, life, "the other weapon has its own numbers")
	assert_almost_eq(game.hero.health, game.hero.most_health * 0.5, 0.01)
	assert_eq(game.hero.qi, 40.0)
	assert_eq(game.hero.shown["weapon"][0], "plain")
	game.hero.swap()
	assert_almost_eq(game.hero.most_health, life, 0.01)
	assert_eq(game.hero.shown["weapon"][0], "cold_iron")


func test_a_whole_run() -> void:
	game.set_out("bamboo", 1, 7)
	assert_eq(game.foes.size() > 3, true)
	var rooms: int = 0
	while game.room()["kind"] != "boss" and rooms < 12:
		rooms += 1
		_clear_room()
		assert_eq(game.tide, Journey.CLEARED)
		while game.choice.open():
			game.choice.pick(0)
			await wait_physics_frames(1)
		assert_gt(game.doors.size(), 0)
		var before: int = game.place
		game.hero.position = game.door_spot(0)
		_run(0.6)
		assert_eq(game.place, before + 1, "through the door")
	assert_eq(rooms, 7)
	_clear_room()
	while game.choice.open():
		game.choice.pick(0)
		await wait_physics_frames(1)
	assert_eq(game.record.runs.get("bamboo"), 1)
	assert_gt(game.record.level(), 2)
	assert_gt(game.record.gear.size() + game.record.worn.size(), 1)
	assert_true(game._banner.visible)
	game.go_home()
	assert_false(game.in_run())
	assert_eq(game.foes.size(), 0)


func test_leaving_without_choosing_still_gives_something() -> void:
	game.set_out("bamboo", 1, 7)
	game.plan["past"][0]["reward"] = "gear"
	_clear_room()
	assert_true(game.choice.open())
	var had: int = game.record.worn.size() + game.record.gear.size()
	game.go_home()
	assert_gt(game.record.worn.size() + game.record.gear.size(), had)
	assert_false(game.choice.open())


func test_an_epiphany_lasts_one_journey() -> void:
	game.set_out("bamboo", 1, 7)
	_clear_room()
	assert_eq(game.choice._choices.size(), 3)
	game.choice.pick(0)
	assert_eq(game.epiphanies.size(), 1)
	assert_eq(game.hero.build.epiphanies, game.epiphanies)
	game.wear_record()
	assert_eq(game.hero.build.epiphanies.size(), 1, "a change of clothes keeps it")
	game.ledger.open("way")
	game.ledger.close()
	game.go_home()
	assert_eq(game.epiphanies.size(), 0)
	assert_eq(game.hero.build.epiphanies.size(), 0)


func test_one_second_chance() -> void:
	game.set_out("bamboo", 1, 7)
	_run(1.0)
	game.hero.fall()
	_run(1.8)
	assert_true(game.hero.alive())
	game.hero.fall()
	_run(1.8)
	assert_eq(game.tide, -1)
	assert_true(game._banner.visible)


func test_strange_plans_are_refused() -> void:
	for plan: Dictionary in [{"dungeon": "x"}, {"dungeon": "bamboo", "seed": 1, "tier": 1, "players": 1, "past": []},
			{"dungeon": "bamboo", "seed": 1, "tier": 1, "players": 1, "past": [{"kind": "horde", "reward": "gear", "room": "../secret"}]}]:
		assert_false(Journey.makes_sense(plan))
	assert_true(Journey.makes_sense({}))


func test_every_page_of_the_book_opens() -> void:
	for i: int in 6:
		game.record.take(Loot.roll(game._rng, 3))
	game.record.pages["gudeng"] = 3
	game.record.styles["tingyu"]["points"] = 120.0
	game.record.pages["tingyu"] = 1
	for tab: String in Ledger.TABS:
		game.ledger.open(tab)
		assert_gt(game.ledger.find_children("*", "Button", true, false).size(), 5, tab)
		assert_true(game.get_viewport().disable_3d, "the world behind the book is not drawn")
	game.ledger.close()
	assert_false(game.get_viewport().disable_3d)
	game.title.show_heroes()
	game.title._make(1)
	assert_true(game.title.visible)


func test_a_trial_won_is_a_breakthrough() -> void:
	game.set_out("trial_qingyan", 1, 4)
	assert_eq(game._teachers.size(), 0)
	while game.room()["kind"] != "boss":
		_clear_room()
		while game.choice.open():
			game.choice.pick(0)
			await wait_physics_frames(1)
		game.hero.position = game.door_spot(0)
		_run(0.6)
	_clear_room()
	assert_eq(int(game.record.schools["qingyan"]["trials"]), 1)
	game.record.styles["tingyu"]["points"] = 120.0
	assert_has(Array(game.record.ways_to_break("tingyu")), "trial")
	assert_true(game.record.break_through("tingyu", "trial"))
	assert_eq(int(game.record.schools["qingyan"]["trials"]), 0)
	game._finish_offers()


func test_the_masters_wait_at_home() -> void:
	assert_eq(game._teachers.size(), 5)
	game.hero.position = game._teachers["zhenyue"].position + Vector3(1.4, 0, 0)
	assert_eq(game.teacher_near(), "zhenyue")
	game.ledger.open("schools")
	game.ledger.school._ask_to_join("zhenyue")
	game.ledger.close()


func test_a_new_hero_is_shown_the_way_out() -> void:
	game.title.visible = false
	_run(0.1)
	assert_true(game._set_out.visible, "the village always offers the road")
	game.title.chosen.emit(0, HeroRecord.begin("New", 0, "qingyan"))
	assert_true(game.ledger.visible)
	assert_eq(game.ledger.tab, "way")
	_run(0.1)
	assert_false(game._set_out.visible, "not over the book")
	game.ledger.close()
	game.set_out("bamboo", 1, 7)
	_run(0.1)
	assert_false(game._set_out.visible)
	assert_gte(game.hud._toasts.size(), 5, "the first lesson")
	game.go_home()
	game.title.chosen.emit(0, game.record)
	assert_false(game.ledger.visible, "only the first time")


func test_a_master_at_home_says_where_to_fight_him() -> void:
	game.title.visible = false
	var master: Person = game._teachers["qingyan"]
	game.hero.position = master.position + Vector3(1.0, 0, 0)
	_run(0.1)
	assert_string_contains(game._set_out.text, "挑战")
	game.hero.press("light", game.now)
	_run(1.0)
	assert_string_contains(game.hud._news[1], "要比试")
	game._set_out.pressed.emit()
	assert_eq(game.ledger.tab, "schools")
	game.ledger.close()
	game.hero.position = game._teachers["wudeng"].position + Vector3(1.0, 0, 0)
	_run(0.1)
	assert_string_contains(game._set_out.text, "拜访")


func test_every_boss_can_be_seen_and_hit() -> void:
	for id: String in StyleData.dungeons():
		game.shared.travel({"dungeon": id, "seed": 7, "tier": 1, "players": 1, "past": [{"room": StyleData.dungeons()[id]["boss_room"], "kind": "boss", "reward": "gear"}]})
		_run(1.5)
		var boss: Foe = game.foes[0]
		assert_true(boss.alive() and boss.visible, id)
		for i: int in 30:
			if boss.health < boss.most_health:
				break
			game.hero.health = game.hero.most_health
			game.hero.position = boss.position + Vector3(1.2, 0, 0)
			game.hero.press("light", game.now)
			_run(0.15)
		assert_lt(boss.health, boss.most_health, id + " feels the blows")


## In every room, with a hero who only stands there: nobody stays on a roof or behind a wall for good.
func test_everybody_comes_within_reach() -> void:
	var seen: int = 0
	for id: String in ["bamboo", "cliff"]:
		var dungeon: Dictionary = StyleData.dungeons()[id]
		for kind: String in ["horde", "elite"]:
			for place_of_it: String in dungeon["rooms_of"][kind]:
				game.shared.travel({"dungeon": id, "seed": 11 + seen, "tier": 1, "players": 1, "past": [{"room": place_of_it, "kind": kind, "reward": "gear"}]})
				for foe: Foe in game.foes:
					if not foe.about.get("perches", false) and not foe.about.get("leaps", false):
						assert_lte(foe.home.y, Encounter.HIGH, "%s: %s starts within reach" % [place_of_it, foe.name])
				var near: Dictionary[int, bool] = {}
				for i: int in 80:
					game.hero.health = game.hero.most_health
					_run(0.2)
					for one: int in game.foes.size():
						if game.foes[one].alive() and absf(game.foes[one].position.y - game.hero.position.y) < 1.3:
							near[one] = true
				for one: int in game.foes.size():
					if not game.foes[one].waiting:
						assert_true(near.has(one), "%s: %s came down" % [place_of_it, game.foes[one].name])
				seen += 1


func test_somebody_on_a_roof_is_pointed_out() -> void:
	game.record.count = 3
	game.shared.travel({"dungeon": "bamboo", "seed": 7, "tier": 1, "players": 1, "past": [{"room": "bamboo_yard", "kind": "horde", "reward": "gear"}]})
	_run(1.0)
	game.clear_foes()
	var foe: Foe = Foe.make("spearman")
	foe.home = Fighter.land.footing(Vector2(8.3, -2.6), 4.3)  # behind the ridge, where his legs cannot be seen
	var some: Array[Foe] = [foe]
	foe.wave = game.tide  # or the room counts as won, and he falls where he stands
	game.put_foes(some)
	game.fight.foes = some
	foe.enter()
	game.hero.position = Vector3(4.6, 0, -3.2)
	game.hud._toasts.clear()
	_run(0.1)
	assert_eq(game.hud._toasts.size(), 2)
	for i: int in 40:
		game.hero.health = game.hero.most_health
		_run(0.1)
	assert_lt(foe.position.y, Encounter.HIGH, "and he comes down")


func test_alone_the_settings_stop_the_fight() -> void:
	game.set_out("bamboo", 1)
	_run(0.5)
	game.hud.settings.open("game")
	var then: float = game.now
	_run(1.0)
	assert_eq(game.now, then, "nothing moves")
	Party.members = {0: {}, 7: {}}
	_run(0.2)
	assert_gt(game.now, then, "friends do not wait")
	Party.members = {}
	game.hud.settings.close()
	then = game.now
	_run(0.2)
	assert_gt(game.now, then)


func test_drifting_mist_shows_its_afterimage() -> void:
	game.set_out("bamboo", 1)
	_run(0.3)
	assert_eq(game.hero.build.inner, "liulan")
	Events.swung.emit(game.hero, {})
	var seen: Callable = func() -> int: return game.impact._shadows.filter(func(one: Afterimage) -> bool: return one.visible).size()
	assert_eq(seen.call(), 0)
	for i: int in 2:  # one blow that hit two enemies
		game.hero.show_art("echo", game.hero.position + Vector3(0, 0, 1.5), Vector3(0, 0, 1), 0.7)
	assert_eq(seen.call(), 1)
	_run(0.2)
	assert_gt(game.impact._shadows[0].position.distance_to(game.hero.position), 0.5, "beside the hero")
	_run(Afterimage.LIFE)
	assert_eq(seen.call(), 0)
