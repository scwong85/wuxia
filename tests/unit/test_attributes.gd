extends GutTest
## Points from levels: what they give, their limits, and what old saves get.


func _hero(level: int) -> HeroRecord:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.xp = HeroRecord.xp_for(level)
	return hero


func test_data_is_sound() -> void:
	assert_eq(Attributes.ids().size(), 5)
	assert_eq(StyleData.problems, PackedStringArray())
	for id: String in StyleData.player_styles():
		assert_true(Attributes.ids().has(StyleData.drives(id)), id)
		assert_between(StyleData.shares(id).x, 0.1, 1.0)


func test_every_level_brings_two_points() -> void:
	var hero: HeroRecord = _hero(1)
	assert_eq(hero.points_left(), 0)
	hero = _hero(30)
	assert_eq(hero.points_left(), 58)
	assert_true(hero.spread({"force": 40, "body": 10}))
	assert_eq(hero.points_left(), 8)
	assert_false(hero.spread({"force": 41}), "one attribute takes 40")
	assert_false(hero.spread({"force": 40, "body": 19}), "and nobody has 59")
	assert_eq(hero.points["force"], 40, "what was there stays")
	assert_true(hero.spread({}), "all back")
	assert_eq(hero.points_left(), 58)


func test_a_point_helps_the_weapons_that_it_suits() -> void:
	var hero: HeroRecord = _hero(30)
	var plain: Build = hero.build()
	assert_almost_eq(plain.power("duanjiang").damage / StyleData.might("duanjiang"), 1.29, 0.001)
	hero.spread({"force": 40})
	var strong: Build = hero.build()
	assert_almost_eq(strong.power("duanjiang").damage / StyleData.might("duanjiang"), 1.65, 0.001, "nine parts of ten are 外功")
	assert_almost_eq(strong.power("cangfeng").damage / StyleData.might("cangfeng"), 1.29, 0.001, "a dagger needs quick hands")
	assert_almost_eq(strong.power("").damage, 1.29, 0.001)
	hero.spread({"breath": 40})
	assert_gt(hero.build().power("qiansi").damage / StyleData.might("qiansi"), hero.build().power("duanjiang").damage / StyleData.might("duanjiang") + 0.2)


func test_what_the_others_give() -> void:
	var hero: HeroRecord = _hero(30)
	hero.spread({"agility": 40, "insight": 18})
	assert_almost_eq(hero.build().plus("perfectMs"), 30.0, 0.001)
	assert_almost_eq(hero.build().factor("wait"), 0.928, 0.001)
	hero.spread({"body": 40, "breath": 18})
	assert_almost_eq(hero.life(), 200.0 * 2.18, 0.01)
	assert_almost_eq(hero.build().plus("mostQi"), 18.0, 0.001)


func test_limits_hold_for_the_whole_hero() -> void:
	var build: Build = Build.new()
	build.extra = {"perfectMs": 90.0, "wait": -0.8, "speed": 0.9, "harm": -0.9, "leapCost": -0.9}
	assert_eq(build.plus("perfectMs"), Build.MOST_PERFECT_MS)
	assert_lt(Kit.PERFECT_MS + Build.MOST_PERFECT_MS, FightState.DODGE_SAFE_MS, "an ordinary dash stays different")
	assert_almost_eq(build.factor("wait"), 0.65, 0.001)
	assert_almost_eq(build.factor("speed"), 1.2, 0.001)
	assert_almost_eq(build.factor("harm"), 0.6, 0.001)
	assert_almost_eq(build.factor("leapCost"), 0.5, 0.001)


func test_a_suggestion_spends_everything_and_suits_the_weapons() -> void:
	for level: int in [1, 2, 10, 30]:
		for id: String in StyleData.player_styles():
			var points: Dictionary[String, int] = Attributes.suggest(level, [id])
			assert_eq(Attributes.spent(points), Attributes.earned(level), "%s at %d" % [id, level])
			assert_eq(Attributes.tidy(points, level), points)
	assert_gt(Attributes.suggest(30, ["duanjiang"])["force"], 25)
	assert_gt(Attributes.suggest(30, ["qiansi"])["breath"], 18)


func test_saves_old_and_broken() -> void:
	var hero: HeroRecord = _hero(10)
	var old: Dictionary = hero.to_data()
	old.erase("points")
	assert_eq(HeroRecord.from_data(old).points_left(), 18, "an old hero gets them all at once")
	hero.spread({"body": 10})
	assert_eq(HeroRecord.from_data(hero.to_data()).points, hero.points)
	old["points"] = {"body": 30, "nonsense": 4}
	assert_eq(HeroRecord.from_data(old).points, {} as Dictionary[String, int], "more than was earned")
