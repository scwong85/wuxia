extends GutTest
## Sorting and comparing equipment.


func _item(base: String, grade: int, tier: int, traits: Array = []) -> Dictionary:
	return {"base": base, "grade": grade, "tier": tier, "traits": traits}


func test_sorting() -> void:
	var gear: Array[Dictionary] = [_item("cold_iron", 1, 2), _item("bead", 3, 1), _item("hemp", 0, 5), _item("tassel", 3, 4)]
	assert_eq(Loot.sorted(gear, "new"), [3, 2, 1, 0] as Array[int])
	assert_eq(Loot.sorted(gear, "grade"), [3, 1, 0, 2] as Array[int])
	assert_eq(Loot.sorted(gear, "tier"), [2, 3, 0, 1] as Array[int])
	assert_eq(Loot.sorted(gear, "kind"), [3, 0, 2, 1] as Array[int])
	assert_eq(Loot.sorted(gear, "new", "weapon"), [3, 0] as Array[int])


func test_the_best_comes_late() -> void:
	for tier: int in range(1, 6):
		for luck: float in [0.0, 0.35, 1.0]:
			var all: PackedFloat32Array = Loot.chances(tier, luck)
			assert_almost_eq(all[0] + all[1] + all[2] + all[3], 1.0, 0.001)
			assert_true(all[0] >= 0.0 and (all[3] > 0.0) == (tier >= 3), "difficulty %d" % tier)
	assert_eq(Loot.chances(5, 1.0, 2)[3], 0.0)
	var hero: HeroRecord = HeroRecord.begin("Late", 0, "qingyan")
	hero.xp = HeroRecord.xp_for(30)
	assert_eq(Shop.tier_for(hero), 5)
	hero.story.done.append("roadhome")
	assert_eq([Chapters.finest(hero), Shop.tier_for(hero)], [2, 2], "chapter 1, whatever the level")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var fine: int = 0
	for i: int in 2000:
		var found: int = int(Loot.roll(rng, 5, 1.0, "", [], Chapters.finest(hero))["grade"])
		assert_true(found < 3)
		fine += int(found == 2)
	assert_gt(fine, 0)


func test_every_number_has_a_word() -> void:
	for id: String in StyleData.gear()["traits"]:
		assert_ne(Loot.word_for(StyleData.gear()["traits"][id]["key"]), "", id)
	for id: String in StyleData.gear()["items"]:
		for key: String in StyleData.gear()["items"][id]["stats"]:
			assert_true(Loot.RULES.has(key) or Loot.word_for(key) != "", key)


func test_better_and_worse() -> void:
	var good: Dictionary = {}
	for one: Dictionary in Loot.compare(_item("quilted", 2, 1), _item("hemp", 0, 1)):
		good[one["word"]] = one["good"]
	assert_eq(good, {"所受伤害": 1, "气血": -1}, "less damage taken is better")
	for one: Dictionary in Loot.compare(_item("hemp", 1, 1), _item("hemp", 1, 1)):
		assert_eq(one["good"], 0)
	assert_eq(Loot.compare(_item("bead", 0, 1), {})[0]["value"], "+12 毫秒")
