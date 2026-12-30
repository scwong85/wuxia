extends GutTest
## The pouch, medicine, crafting, stones in weapons, bounties, the small map and what is heard.

const STEP: float = 1.0 / 60.0

var game: Journey
var hero: HeroRecord


func before_each() -> void:
	StyleData.problems.clear()
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 5.0)
	game.set_process(false)
	game._on_chosen(0, HeroRecord.begin("Test", 0, "qingyan"))
	game.ledger.close()
	game.title.visible = false
	hero = game.record


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		game._process(STEP)


func _press(panel: Node, starts: String) -> bool:
	for one: Node in panel.find_children("*", "Button", true, false):
		if (one as Button).text.begins_with(starts) and not (one as Button).disabled:
			(one as Button).pressed.emit()
			await wait_process_frames(2)
			return true
	return false


func _saved() -> HeroRecord:
	return HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))


func test_the_data_is_sound() -> void:
	StyleData.craft()
	StyleData.breakables()
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = StyleData.read("res://data/craft.json")
	assert_eq(DataCheck.craft("f", wrong).size(), 0)
	wrong["recipes"]["salve"]["needs"] = {"moon": 1.0}
	wrong["recipes"]["robe"]["makes"] = "gear:hat"
	wrong["supplies"]["lode"]["pulls"] = 2.0
	wrong["drops"]["boss"]["sun"] = 1.0
	assert_eq(DataCheck.craft("f", wrong).size(), 4)
	var world: Dictionary = StyleData.world().duplicate(true)
	world["bounties"]["bandits"]["goal"] = "sing:any"
	world["people"]["smith"]["shop"]["crafts"] = ["moon"]
	world["areas"]["tea"]["music"] = "noise"
	world["areas"]["valley"]["bands"][0]["gives"] = ["stuff:moon"]
	assert_eq(DataCheck.world("f", world).size(), 4)


func test_medicine_heals_and_is_limited() -> void:
	assert_eq(game.remedy(), {})
	Craft.give(hero, "salve", 5)
	assert_eq(hero.remedy, "salve", "the first kind lies ready")
	game.hero.health = game.hero.most_health * 0.2
	game.act("remedy")
	assert_almost_eq(game.hero.health, game.hero.most_health * 0.6, 0.01)
	assert_eq(hero.pouch["salve"], 4)
	game.act("remedy")
	assert_eq(hero.pouch["salve"], 4, "not twice at once")
	for i: int in 4:
		game._remedy_in = 0.0
		game.use_remedy()
	assert_eq(hero.used, Craft.each_journey())
	assert_eq(hero.pouch["salve"], 2, "three on a journey")
	assert_eq(_saved().used, 3, "loading does not help")
	game.set_out("bamboo", 1, 7)
	assert_eq(hero.used, 0)
	Craft.give(hero, "clear", 1)
	Craft.give(hero, "salve", -1)
	game._remedy_in = 0.0
	game.use_remedy()
	assert_eq(hero.remedy, "clear", "the next kind takes its place")


func test_a_steady_mind_brings_everything_back() -> void:
	Craft.give(hero, "steady")
	var style: Dictionary = game.hero.style()
	game.hero.kit.spend(style, "ultimate")
	game.hero.posture.value = 40.0
	game.use_remedy()
	assert_eq(game.hero.kit.wait(style, "ultimate"), 0.0)
	assert_eq(game.hero.posture.value, 0.0)


func test_a_meal_lasts_until_the_journey_ends() -> void:
	var before: float = hero.life()
	Craft.give(hero, "stew", 2)
	assert_true(Craft.eat("stew", hero))
	assert_false(Craft.eat("stew", hero), "still full")
	assert_gt(hero.life(), before * 1.1)
	assert_eq(_saved().meal, "stew")
	game.set_out("bamboo", 1, 7)
	assert_eq(hero.meal, "stew")
	game.go_home()
	assert_eq(hero.meal, "")
	assert_almost_eq(hero.life(), before, 0.1)


func test_making_things() -> void:
	assert_false(Craft.can_make("salve", hero))
	hero.pouch.assign({"leaf": 3, "cloth": 1, "iron": 8, "bamboo": 4})
	hero.silver = 500
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	assert_eq(Craft.make("salve", hero, rng), {"supply": "salve", "count": 2})
	assert_eq(hero.pouch.get("leaf", 0), 0)
	assert_eq(hero.pouch["salve"], 2)
	var have: int = hero.gear.size() + hero.worn.size()
	assert_eq(Loot.slot_of(Craft.make("weapon", hero, rng)), "weapon")
	assert_eq(hero.gear.size() + hero.worn.size(), have + 1)
	assert_eq(Craft.make("weapon", hero, rng), {}, "nothing left")


func test_making_and_selling_brings_no_silver() -> void:
	hero.xp = HeroRecord.xp_for(30)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	for id: String in ["weapon", "robe", "shoes", "pendant"]:
		var one: Dictionary = Craft.recipe(id)
		var cost: float = float(one["silver"])
		for need: String in one["needs"]:
			cost += float(Craft.about(need)["price"]) * float(one["needs"][need])
		var worth: float = 0.0
		for i: int in 200:
			worth += Loot.price(Loot.roll(rng, 5, Craft.LUCK, one["makes"].get_slice(":", 1))) / 200.0
		assert_lt(worth, cost, id)


func test_a_stone_changes_the_blows_and_comes_back() -> void:
	var sword: Dictionary = {"base": "cold_iron", "grade": 3, "tier": 2, "traits": []}
	hero.worn["weapon"] = sword
	Craft.give(hero, "lode", 2)
	Craft.give(hero, "wind")
	Craft.give(hero, "echo")
	assert_true(Craft.set_stone("lode", sword, hero))
	assert_false(Craft.set_stone("lode", sword, hero), "never two of a kind")
	assert_true(Craft.set_stone("wind", sword, hero))
	assert_false(Craft.set_stone("echo", sword, hero), "it is full")
	game.wear_record()
	var strong: String = Kit.strong(game.hero.style(), 0)[0]
	assert_eq(float(game.hero.build.way_for(game.hero.style(), strong).get("pull", 0.0)), 1.2)
	assert_eq(Epiphanies.at("dash", game.hero.build.epiphanies).size(), 1)
	assert_eq(Array(Build.from_wire(game.hero.build.to_wire()).epiphanies), ["lode", "wind"], "friends see it")
	assert_eq(_saved().worn["weapon"]["stones"], ["lode", "wind"])
	assert_false(Epiphanies.offer(RandomNumberGenerator.new(), [], game.hero.styles, 30).has("lode"), "it does not come on the road")
	hero.take_off("weapon")
	hero.sell(hero.gear.size() - 1)
	assert_eq(hero.pouch["lode"], 2)
	assert_eq(hero.pouch["wind"], 1)


func test_broken_equipment_leaves_materials() -> void:
	hero.gear.append({"base": "hemp", "grade": 3, "tier": 1, "traits": []})
	Craft.break_up(hero.gear.size() - 1, hero)
	assert_eq(hero.pouch, {"cloth": 4, "jade": 2} as Dictionary[String, int])


func test_enemies_and_bamboo_fill_the_pouch() -> void:
	game.walk_to("valley")
	game._pocket(Craft.drops(game._rng, "boss"))
	assert_eq(hero.pouch["jade"], 3)
	for i: int in 60:
		game._on_thing("Bamboo", Vector3.ZERO, Vector3.FORWARD, game.hero, true)
	assert_between(hero.pouch.get("bamboo", 0), 3, 30)


func test_herbs_grow_back() -> void:
	game.walk_to("valley")
	game.hero.position = game._finds[0].position
	(game.nearby()["call"] as Callable).call()
	assert_eq(hero.pouch["leaf"], 1)
	assert_false(game._finds.has(0))
	hero.story.flags.append("found/grove/0")
	hero.set_off()
	assert_true(World.finds_in("valley", hero).has(0))
	assert_true(hero.story.flags.has("found/grove/0"), "what belongs to a task does not")


func test_a_bounty_from_the_board_to_the_reward() -> void:
	assert_eq(str(Bounties.notices(hero)), str(Bounties.notices(hero)))
	assert_eq(Bounties.notices(hero).size(), 3)
	game.hero.position = game._board.position + Vector3(0, 0, 1)
	(game.nearby()["call"] as Callable).call()
	assert_true(game.board.visible)
	assert_true(await _press(game.board, "I will do it"))
	assert_eq(hero.bounties.size(), 1)
	hero.bounties.assign([{"kind": "bandits", "ease": 1, "tier": 1, "count": 0}, {"kind": "medicine", "ease": 0, "tier": 2, "count": 0}])
	for i: int in 13:
		Bounties.happened("fell", "cutter", hero)
	assert_false(Bounties.any_ready(hero))
	assert_eq(Bounties.happened("fell", "cutter", hero).size(), 1)
	assert_true(Bounties.any_ready(_saved()))
	var before: String = str(Bounties.notices(hero))
	game.board.refresh()
	assert_true(await _press(game.board, "Take the reward"))
	assert_eq(hero.silver, 60)
	assert_eq(hero.pouch["jade"], 1)
	assert_ne(str(Bounties.notices(hero)), before, "new notices")
	Craft.give(hero, "leaf", 4)
	game.board.refresh()
	assert_true(await _press(game.board, "Hand over"))
	assert_eq(hero.pouch["leaf"], 1)
	assert_eq(hero.silver, 60 + 42)
	assert_eq(Bounties.pay(0, hero), PackedStringArray())


func test_the_smith_and_the_pouch_page() -> void:
	hero.silver = 900
	hero.pouch.assign({"iron": 20, "jade": 9, "salve": 1, "stew": 1})
	hero.worn["weapon"] = {"base": "cold_iron", "grade": 0, "tier": 1, "traits": []}
	assert_false(Craft.can_make("frost", hero), "nobody has shown the smith one")
	hero.story.act(["stone:frost"], hero)
	hero.pouch.erase("frost")
	game.shop.open("smith")
	assert_true(await _press(game.shop, Words.say("Make for %d") % 60))
	assert_eq(hero.pouch.get("frost", 0), 1)
	game.shop.close()
	game.ledger.bag.kind = BagPage.POUCH
	game.ledger.open("gear")
	game.ledger.bag._pouch._chosen = "frost"
	game.ledger.refresh()
	assert_true(await _press(game.ledger, "Set it here"))
	assert_eq(hero.worn["weapon"]["stones"], ["frost"])
	game.ledger.bag.kind = "weapon"
	game.ledger.refresh()
	assert_true(await _press(game.ledger, "Take out"))
	assert_eq(hero.pouch["frost"], 1)


func test_the_small_map_shows_who_is_here() -> void:
	game.walk_to("valley")
	_run(0.2)
	var kinds: Array = game.map_points().map(func(one: Dictionary) -> String: return one["kind"])
	for kind: String in ["calm", "exit", "gate", "find", "news"]:
		assert_has(kinds, kind)
	var map: MiniMap = game.hud.small_map
	assert_almost_eq(map.spot(game.hero.position), map.size * 0.5, Vector2.ONE * 0.01)
	assert_gt(map.spot(game.hero.position + Vector3(5, 0, 0)).x, map.size.x * 0.5)
	game.open_map()
	assert_true(game.ledger.visible)


func test_what_is_heard_follows_the_fight() -> void:
	_run(0.1)
	assert_eq(game.music.playing("music"), "calm")
	game.walk_to("valley")
	_run(0.1)
	assert_eq(game.mood(), PackedStringArray(["road", "wind"]))
	game.bands[0].mood = Band.Mood.FIGHT
	assert_eq(game.mood()[0], "fight")
	for id: String in Array(Music.TRACKS) + Array(Music.AIRS):
		assert_true(ResourceLoader.exists(Music.file_of(id)), id)


func test_stones_in_clothes() -> void:
	var robe: Dictionary = {"base": "hemp", "grade": 1, "tier": 1, "traits": []}
	Craft.give(hero, "frost", 3)
	Craft.give(hero, "frost+")
	assert_false(Craft.set_stone("frost", robe, hero), "only from 珍品 on")
	robe["grade"] = 2
	assert_true(Craft.set_stone("frost", robe, hero))
	assert_false(Craft.can_set("lode", robe, hero))
	hero.worn["robe"] = robe
	assert_eq(hero.build().stones, {"robe": "frost"} as Dictionary[String, String])
	assert_eq(hero.build().epiphanies, PackedStringArray(), "it does nothing to the weapon")
	assert_has(Array(Loot.lines(robe)), "%s: %s" % [Craft.about("frost")["name"], Craft.effect("frost", "robe")])
	assert_eq(_saved().worn["robe"]["stones"], ["frost"])
	var sword: Dictionary = {"base": "cold_iron", "grade": 3, "tier": 1, "traits": []}
	assert_true(Craft.set_stone("frost+", sword, hero))
	assert_false(Craft.can_set("frost", sword, hero), "a finer one is still the same kind")
	assert_eq(Epiphanies.tidy(["frost+", "moon+"]), PackedStringArray(["frost+"]))


func test_three_alike_make_a_finer_one() -> void:
	hero.silver = 1000
	Craft.give(hero, "wind", 7)
	hero.story.tasks["first_lesson"] = {"step": 0, "count": 0}
	assert_false(Craft.grind("wind", hero), "not in the first chapter")
	hero.story.tasks.clear()
	assert_eq(Chapters.finest_stone(hero), 2)
	assert_true(Craft.grind("wind", hero))
	assert_eq([hero.pouch["wind"], hero.pouch["wind+"], hero.silver], [4, 1, 960])
	assert_eq(_saved().pouch["wind+"], 1)
	assert_eq(Craft.carried(hero, "stone"), ["wind", "wind+"] as Array[String])
	Craft.give(hero, "wind+", 2)
	assert_true(Craft.grind("wind+", hero))
	Craft.give(hero, "wind++", 5)
	assert_false(Craft.grind("wind++", hero), "nothing is clearer than clear")


func test_a_stone_is_found_once_and_shows_how() -> void:
	hero.story.act(["stone:lode"], hero)
	assert_eq(hero.pouch["lode"], 1)
	hero.story.act(["stone:lode"], hero)
	assert_eq(hero.pouch["lode"], 1)
	assert_eq(hero.pouch["jade"], 2)
	assert_true(Craft.knows("lode", hero))
	assert_false(Craft.knows("wind", hero))
	var old: Dictionary = JSON.parse_string(JSON.stringify(hero.to_data()))
	old["story"]["flags"] = []
	assert_true(Craft.knows("lode", HeroRecord.from_data(old)), "a hero from before has it already")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var found: PackedStringArray = []
	for i: int in 60:
		found.append_array(Array(Craft.drops(rng, "boss")).filter(func(id: String) -> bool: return Craft.kind_of(id) == "stone"))
	assert_between(found.size(), 4, 30)
