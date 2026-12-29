extends GutTest
## Shops, things to carry, people to lead, and choices that change the world.

const STEP: float = 1.0 / 60.0

var game: Journey
var story: Story


func before_each() -> void:
	StyleData.problems.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	game.ledger.close()
	game.title.visible = false
	story = game.record.story


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


## Speaks to somebody and presses the answer at this place.
func _say(id: String, index: int = 0) -> void:
	game.speak_to(id)
	(game.talk.find_children("*", "Button", true, false)[index] as Button).pressed.emit()
	await wait_process_frames(2)
	game.talk.cancel()


func _press(panel: Node, starts: String) -> bool:
	for one: Node in panel.find_children("*", "Button", true, false):
		if (one as Button).text.begins_with(starts) and not (one as Button).disabled:
			(one as Button).pressed.emit()
			await wait_process_frames(2)
			return true
	return false


func test_the_data_is_sound() -> void:
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = StyleData.world().duplicate(true)
	wrong["people"]["peddler"]["shop"]["goods"] = {"moon": 5.0}
	wrong["tasks"]["letter"]["steps"][0]["goal"] = "bring:monk"
	wrong["tasks"]["captive"]["endings"][0]["gives"] = ["item:moon"]
	wrong["areas"]["grove"]["finds"][0]["prop"] = "Moon"
	assert_eq(DataCheck.world("f", wrong).size(), 4)


func test_the_goods_stay_until_the_next_journey() -> void:
	var hero: HeroRecord = game.record
	hero.silver = 5000
	var first: Array[Dictionary] = Shop.stock("peddler", hero)
	assert_eq(first.size(), 11)
	assert_eq(str(Shop.stock("peddler", hero)), str(first))
	var bag: int = hero.gear.size() + hero.worn.size()
	assert_not_null(Shop.buy("peddler", 0, hero))
	assert_eq(hero.silver, 5000 - int(first[0]["price"]))
	assert_eq(hero.gear.size() + hero.worn.size(), bag + 1)
	assert_null(Shop.buy("peddler", 0, hero), "there was only one")
	assert_true(HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data()))).bought["peddler"].has(0), "also after loading")
	hero.silver = 0
	assert_null(Shop.buy("peddler", 1, hero), "not without silver")
	hero.count += 1
	assert_ne(str(Shop.stock("peddler", hero)), str(first))


func test_nothing_is_worth_buying_to_sell_it() -> void:
	game.record.xp = HeroRecord.xp_for(30)
	for i: int in 20:
		game.record.count = i
		for one: Dictionary in Shop.stock("peddler", game.record):
			assert_gt(int(one["price"]), Loot.price(one["item"]) if one["what"] == "gear" else 0)


func test_tempering_goes_as_far_as_the_level() -> void:
	var hero: HeroRecord = game.record
	var item: Dictionary = {"base": "cold_iron", "grade": 1, "tier": 1, "traits": []}
	hero.silver = 1000
	assert_false(Shop.temper(item, hero), "too early")
	hero.xp = HeroRecord.xp_for(12)
	var before: float = Loot.extra(item)["damage"]
	assert_true(Shop.temper(item, hero))
	assert_true(Shop.temper(item, hero))
	assert_false(Shop.temper(item, hero))
	assert_eq(int(item["tier"]), 3)
	assert_gt(Loot.extra(item)["damage"], before)
	assert_eq(hero.silver, 1000 - 120 - 180)


func test_the_shop_opens_from_a_talk() -> void:
	game.walk_to("tea")
	game.record.silver = 5000
	game.record.gear.clear()
	await _say("peddler")
	assert_true(game.shop.visible)
	assert_true(game.rests())
	assert_true(await _press(game.shop, Words.say("Buy for %d").get_slice("%", 0)))
	assert_lt(game.record.silver, 5000)
	game.record.take({"base": "cold_iron", "grade": 0, "tier": 1, "traits": []})
	game.record.take({"base": "cold_iron", "grade": 0, "tier": 1, "traits": []})
	game.shop.refresh()
	var silver: int = game.record.silver
	assert_true(await _press(game.shop, Words.say("Sell for %d").get_slice("%", 0)))
	assert_gt(game.record.silver, silver)
	assert_true(game.back())
	assert_false(game.shop.visible)
	game.walk_to("village")
	await _say("smith")
	assert_true(game.shop.visible)
	assert_true(await _press(game.shop, "Temper"))


func test_a_letter_is_carried() -> void:
	story.done.append("road")
	game.record.runs["bamboo"] = 1
	await _say("elder")
	assert_eq(story.items.get("letter", 0), 1)
	assert_true(HeroRecord.from_data(JSON.parse_string(JSON.stringify(game.record.to_data()))).story.items.has("letter"))
	game.walk_to("mountain")
	assert_true(game._has_news("monk"))
	await _say("monk")
	assert_true(story.done.has("letter"))
	assert_false(story.items.has("letter"))


func test_orchids_are_found_or_bought() -> void:
	game.walk_to("grove")
	var plain: int = game._finds.size()  # herbs that anybody can pick
	assert_false(game._finds.has(0), "nobody looks for them yet")
	story.start("herbs", game.record)
	game.walk_to("grove")
	assert_eq(game._finds.size(), plain + 4)
	game.hero.position = game._finds[0].position
	assert_eq(game.find_near(), 0)
	(game.nearby()["call"] as Callable).call()
	assert_eq(game._finds.size(), plain + 3)
	game.pick_up(1)
	assert_string_contains(story.step_text("herbs"), "2/3")
	game.record.silver = 100
	var goods: Array[Dictionary] = Shop.stock("peddler", game.record)
	Shop.buy("peddler", goods.find_custom(func(one: Dictionary) -> bool: return one["what"] == "thing"), game.record)
	assert_eq(int(story.tasks["herbs"]["step"]), 1)
	game.walk_to("tea")
	await _say("innkeeper")
	assert_true(story.done.has("herbs"))
	assert_eq(story.items.get("herb", 0), 0)


func test_somebody_is_led_through_the_world() -> void:
	game.walk_to("grove")
	assert_true(game._people.has("scholar"))
	game.hero.position = game._people["scholar"].position + Vector3(1.2, 0, 0)
	await _say("scholar")
	assert_eq(Array(story.led()), ["scholar"])
	assert_false(game._people.has("scholar"))
	assert_eq(game.followers.size(), 1)
	game.hero.position = Vector3(-8, 0, 9)
	_run(4.0)
	assert_lt(game.followers[0].position.distance_to(game.hero.position), 3.2, "they follow")
	game.walk_to("valley")
	assert_eq(game.followers.size(), 1)
	assert_lt(game.followers[0].position.distance_to(game.hero.position), 3.0)
	game.walk_to("tea")
	assert_true(story.done.has("scholar"))
	assert_eq(game.followers.size(), 0)
	assert_true(game._people.has("scholar"), "and now they stay here")


func test_who_is_led_can_be_hurt_and_fetched_again() -> void:
	game.walk_to("grove")
	story.start("scholar", game.record)
	game._place_people_anew()
	var one: Follower = game.followers[0]
	var band: Band = game.bands[1]
	_run(0.2)
	one.position = band.foes[0].position + band.foes[0].facing() * 1.5
	game.hero.position = one.position + Vector3(1, 0, 0)
	game.hero.health = 1.0e6
	one.health = 1.0
	for i: int in 60 * 25:
		if game.followers.is_empty():
			break
		if one.alive():  # always in the way of the blow that is meant for the hero
			game.hero.position = band.foes[0].position + Vector3(1.8, 0, 0)
			one.position = band.foes[0].position + Vector3(1.2, 0, 0)
		game._process(STEP)
	assert_eq(game.followers.size(), 0, "a blow of the enemy reached them")
	assert_true(story.tasks.has("scholar"))
	assert_true(game._people.has("scholar"), "back where they were")
	game._heard_out("scholar", {})
	assert_eq(game.followers.size(), 1)
	_run(0.1)


func test_a_choice_changes_the_world() -> void:
	game.walk_to("valley")
	await _say("captive", 0)
	assert_true(story.flags.has("spared"))
	assert_false(game._people.has("captive"), "gone from here")
	game.walk_to("tea")
	assert_true(game._people.has("captive"), "and at work there")
	game.walk_to("grove")
	_run(0.3)
	assert_false(game.bands[0].up(), "the others have left")
	assert_true(game.bands[1].up())
	game.walk_to("village")
	var silver: int = game.record.silver
	await _say("elder")
	assert_true(story.done.has("captive"))
	assert_eq(game.record.silver, silver)


func test_the_other_choice() -> void:
	game.walk_to("valley")
	await _say("captive", 1)
	game.walk_to("grove")
	_run(0.3)
	assert_true(game.bands[0].up())
	game.walk_to("village")
	var silver: int = game.record.silver
	await _say("elder")
	assert_eq(game.record.silver, silver + 70)


func test_steps_can_be_skipped_and_tasks_ended() -> void:
	story.act(["start:road", "step:road=3"], game.record)
	assert_true(story.holds("task:road=3", game.record))
	story.act(["end:road"], game.record)
	assert_true(story.done.has("road"))
