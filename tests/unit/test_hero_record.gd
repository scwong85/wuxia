extends GutTest


func before_each() -> void:
	Saves.folder = "user://test_saves"
	DirAccess.make_dir_recursive_absolute(Saves.folder)
	for file: String in DirAccess.get_files_at(Saves.folder):
		DirAccess.remove_absolute(Saves.folder.path_join(file))


func after_all() -> void:
	Saves.folder = "user://"


func test_a_new_hero() -> void:
	var hero: HeroRecord = HeroRecord.begin("阿青", 1, "qingyan")
	assert_eq(hero.hands, PackedStringArray(["tingyu"]))
	assert_eq(hero.inner, "liulan")
	assert_eq(hero.level(), 1)
	assert_eq(hero.tier("tingyu"), 0)
	assert_eq(hero.build().factor("damage"), 1.0)


func test_practice_grows_and_then_waits_for_a_breakthrough() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_eq(hero.practise("tingyu", 30.0), "")
	assert_eq(hero.practise("tingyu", 500.0), "ripe")
	assert_eq(hero.tier("tingyu"), 0)
	assert_eq(hero.styles["tingyu"]["points"], 210.0, "a reserve of one level")
	assert_eq(hero.level_in("tingyu"), 3)
	assert_false(hero.break_through("tingyu", "page"))
	hero.pages["tingyu"] = 1
	assert_true(hero.break_through("tingyu", "page"))
	assert_eq(hero.tier("tingyu"), 1)
	assert_eq(hero.pages["tingyu"], 0)
	hero.earn_standing("qingyan", 200)
	hero.practise("tingyu", 900.0)
	assert_eq(Array(hero.ways_to_break("tingyu")), ["teacher"])
	assert_true(hero.break_through("tingyu", "teacher"))
	assert_eq(hero.standing("qingyan"), 60)


func test_a_teacher_gives_lessons() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_false(hero.have_lesson("tingyu"), "not without 贡献")
	hero.earn_standing("qingyan", 100)
	var before: int = hero.standing("qingyan")
	assert_true(hero.have_lesson("tingyu"))
	assert_eq(hero.styles["tingyu"]["points"], 30.0)
	assert_eq(hero.standing("qingyan"), before - 15)
	hero.practise("tingyu", 500.0)
	assert_false(hero.can_have_lesson("tingyu"), "now only a breakthrough helps")


func test_there_is_one_school_in_a_life() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_eq(hero.school(), "qingyan")
	assert_false(hero.join("wudeng"))
	assert_false(hero.join("zhenyue"))
	assert_eq(hero.hands.size(), 1, "one weapon to begin with")
	assert_false(hero.by_deeds("tingyu"), "a pupil has a teacher")


func test_the_road_teaches_what_other_schools_know() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_true(hero.is_new_weapon("duanjiang"))
	assert_false(hero.is_new_weapon("gudeng"), "another sword")
	assert_eq(hero.story.act(["learn:duanjiang"], hero).size(), 2, "it also says how to change weapons")
	assert_eq(Array(hero.hands), ["tingyu", "duanjiang"])
	assert_eq(hero.story.act(["learn:gudeng"], hero).size(), 1)
	hero.practise("duanjiang", 20.0)
	assert_eq(hero.styles["duanjiang"]["points"], 20.0, "somebody showed it: full speed")
	hero.styles["duanjiang"]["points"] = 120.0
	assert_eq(Array(hero.ways_to_break("duanjiang")), [])
	hero.styles["duanjiang"]["deeds"] = HeroRecord.deeds_to_break("duanjiang", 0)
	assert_eq(Array(hero.ways_to_break("duanjiang")), ["deed"])
	assert_true(hero.break_through("duanjiang", "deed"))
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))
	assert_false(again.is_stolen("duanjiang"), "the save remembers")


func test_pages_of_unknown_styles_are_not_sold() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.learn(StyleData.schools()["qingyan"]["inner"])
	hero.silver = 100000
	for i: int in 30:
		hero.count = i
		for one: Dictionary in Shop.stock("lib_copyist", hero) + Shop.stock("peddler", hero):
			assert_true(one["what"] != "page" or not hero.art(one["art"]).is_empty(), "only arts that the hero knows")
	assert_false(hero.within_reach().has("cangfeng"), "another sect gives its arts itself")
	hero.learn("liuying")
	assert_true(hero.within_reach().has("liuying"))
	hero.styles["liuying"]["opened"] = 3
	assert_false(hero.within_reach().has("liuying"), "nothing left to open")


func test_nobody_loses_a_level() -> void:
	for level: int in range(1, 31):
		for share: float in [0.0, 0.3, 0.97]:
			var before: float = snappedf(40.0 * lerpf(pow(level - 1, 1.65), pow(level, 1.65), share), 0.1)
			var data: Dictionary = HeroRecord.begin("A", 0, "qingyan").to_data()
			data["version"] = 1
			data["xp"] = before
			var read: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(data)))
			assert_eq(read.level(), level, "%d and %.2f" % [level, share])
			assert_eq(HeroRecord.from_data(JSON.parse_string(JSON.stringify(read.to_data()))).xp, read.xp, "only once")
			if level < 30:
				assert_almost_eq(read.level_share(), share, 0.03)


func test_weak_enemies_teach_less() -> void:
	assert_eq(HeroRecord.xp_for(2), 40.0, "the prologue needs it")
	assert_eq([HeroRecord.teaches(3, 6), HeroRecord.teaches(6, 1), HeroRecord.teaches(30, 1)], [1.0, 1.0, 0.1])
	assert_almost_eq(HeroRecord.teaches(8, 1), 0.6, 0.001)


func test_an_art_can_be_pieced_together_but_grows_slowly() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.pages["cangfeng"] = 3
	assert_true(hero.piece_together("cangfeng"))
	hero.practise("cangfeng", 20.0)
	assert_eq(hero.styles["cangfeng"]["points"], 10.0)
	assert_eq(hero.hands.size(), 2)


func test_gear_adds_up() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	var item: Dictionary = {"base": "cold_iron", "grade": 2, "tier": 1, "traits": [["third", 25], ["ward", 20]], "family": "sword"}
	assert_true(hero.take(item))
	assert_eq(hero.worn["weapon"], item, "worn at once in place of the simple one")
	var build: Build = hero.build()
	assert_almost_eq(build.extra["strong.reach"], 0.25, 0.001)
	assert_eq(build.plus("perfectMs"), 20.0)
	assert_gt(build.factor("damage"), 1.05)
	assert_eq(Loot.lines(item).size(), 3)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for i: int in 60:
		var found: Dictionary = Loot.roll(rng, 1 + i % 5)
		assert_eq(Loot.tidy(found), found)
		hero.take(found)
	assert_eq(hero.gear.size(), Loot.MOST)
	assert_gt(hero.silver, 0, "what does not fit is sold")


func _weapon(family: String, base: String = "cold_iron") -> Dictionary:
	return {"base": base, "grade": 1, "tier": 1, "traits": [["keen", 5]], "family": family}


func test_the_weapon_decides_the_style() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_eq(hero.weapon_at(0), Loot.simple("sword"), "a sect gives a weapon")
	hero.take(_weapon("sabre"))
	assert_eq(hero.weapon_at(0)["family"], "sword", "nothing to do with it yet")
	hero.wear(hero.gear.size() - 1, 0)
	assert_eq(hero.hand(0), "", "no style for a sabre")
	assert_true(hero.unarmed())
	assert_eq(hero.build().factor("damage"), hero.build(0).factor("damage"))
	hero.hold(0, "tingyu")
	assert_eq(hero.hand(0), "", "a sword style needs a sword")
	hero.learn("duanjiang")
	assert_eq(hero.hand(0), "duanjiang", "and now there is one")
	assert_eq(hero.gear.filter(func(item: Dictionary) -> bool: return Loot.is_simple(item)).size(), 1, "there was a sabre already")
	hero.wear(hero.gear.size() - 1, 1)
	assert_eq(Array(hero.hands), ["duanjiang", "tingyu"])
	assert_gt(hero.build(0).factor("damage"), 1.05)
	assert_eq(hero.build(1).factor("damage"), 1.0, "each weapon counts for its own hand")
	hero.hold(0, "tingyu")
	assert_eq(Array(hero.hands), ["tingyu", "duanjiang"], "both hands change")
	assert_eq(hero.weapon_at(1)["base"], "cold_iron", "with their weapons")
	hero.take_off("weapon")
	assert_eq(Array(hero.hands), ["", "duanjiang"])
	assert_eq(Array(hero.in_hands()), ["duanjiang"])
	assert_eq(hero.place_of(0), 1)
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))
	assert_eq(again.to_data(), hero.to_data())
	hero.learn("fuzui")
	assert_eq(hero.hand(0), "fuzui")


func test_one_weapon_serves_two_styles() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.learn("caiyun")
	assert_eq(Array(hero.hands), ["tingyu", "caiyun"])
	assert_eq(hero.weapon_at(1), {}, "no second one is needed")
	assert_eq(hero.gear.size(), 0)
	hero.take(_weapon("sword"))
	assert_eq(hero.weapon_at(0)["base"], "cold_iron", "better than the simple one")
	assert_gt(hero.build(0).factor("damage"), 1.05)
	assert_eq(hero.build(1).factor("damage"), hero.build(0).factor("damage"), "it counts for both styles")
	hero.learn("gudeng")
	hero.hold(1, "gudeng")
	assert_eq(Array(hero.hands), ["tingyu", "gudeng"])
	hero.hold(0, "gudeng")
	assert_eq(Array(hero.hands), ["gudeng", "tingyu"], "the hands change")
	assert_eq(hero.weapon_for(0), hero.weapon_for(1))
	hero.learn("duanjiang")
	hero.wear(hero.gear.size() - 1, 0 if hero.weapon_at(1).is_empty() else 1)
	assert_true(hero.hands.has("duanjiang"), "a sabre in one hand")
	assert_eq([hero.weapon_for(0)["family"], hero.weapon_for(1)["family"]].count("sword"), 1, "and the other keeps the sword")
	assert_eq(hero.in_hands().size(), 2)
	hero.take_off("weapon")
	hero.take_off("weapon2")
	assert_eq(Array(hero.in_hands()), [], "nothing to fight with")


func test_nobody_ends_up_without_a_weapon() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.sell(0) if not hero.gear.is_empty() else hero.take_off("weapon")
	hero.sell(0)
	assert_eq(hero.gear.size(), 1, "the simple one is never sold")
	hero.take(_weapon("sabre"))
	hero.take_off("weapon2")
	hero.learn("duanjiang")
	for slot: String in Loot.HANDS:
		hero.take_off(slot)
	Shop.sell_up_to(3, hero)
	assert_true(hero.gear.any(func(item: Dictionary) -> bool: return Loot.family_of(item) == "sabre"), "a simple sabre in place of the sold one")
	hero.wear(0)
	while hero.gear.size() < Loot.MOST:
		hero.take(_weapon("sword"))
	hero.learn("pozhen")
	hero.learn("cangfeng")
	assert_gt(hero.gear.size(), Loot.MOST)
	assert_eq(HeroRecord.from_data(hero.to_data()).gear.size(), hero.gear.size(), "nothing is lost on loading")
	Shop.sell_up_to(3, hero)
	assert_true(hero.gear.all(Loot.is_simple))
	var bare: HeroRecord = HeroRecord.begin("B", 0, "zhenyue")
	bare.take_off("weapon")
	assert_eq(bare.hand(0), "hanyue", "fists need nothing")


func test_older_saves_get_weapons_of_a_kind() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "wudeng")
	hero.learn("duanjiang")
	var data: Dictionary = hero.to_data()
	data["worn"] = {"weapon": {"base": "tassel", "grade": 0, "tier": 2, "traits": []}}
	data["gear"] = [{"base": "cold_iron", "grade": 1, "tier": 1, "traits": []}, {"base": "whetstone", "grade": 0, "tier": 1, "traits": []}]
	var read: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(data)))
	assert_eq(Array(read.hands), ["cangfeng", "duanjiang"])
	assert_eq([read.weapon_at(0)["base"], read.weapon_at(0)["family"]], ["tassel", "short"])
	assert_eq(read.weapon_at(1)["family"], "sabre")
	assert_eq(HeroRecord.from_data(read.to_data()).to_data(), read.to_data(), "only once")
	data = HeroRecord.begin("A", 0, "qingyan").to_data()
	data["styles"]["caiyun"] = data["styles"]["tingyu"].duplicate(true)
	data["hands"] = ["tingyu", "caiyun"]
	data["worn"] = {"weapon": Loot.simple("sword"), "weapon2": _weapon("sword")}
	read = HeroRecord.from_data(JSON.parse_string(JSON.stringify(data)))
	assert_eq(read.weapon_for(0)["base"], "cold_iron", "the simple one of 0.23.0 no longer keeps the better one away")
	assert_eq(Array(read.hands), ["tingyu", "caiyun"])


func test_worn_attributes_count_up_to_ten() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.xp = HeroRecord.xp_for(6)
	hero.spread({"agility": 8})
	assert_eq(hero.build().feats, PackedStringArray())
	hero.worn["robe"] = {"base": "hemp", "grade": 1, "tier": 1, "traits": [["nimble", 4]]}
	assert_eq(hero.attributes()["agility"], 12)
	assert_eq(hero.build().feats, PackedStringArray(["landing"]))
	assert_almost_eq(hero.build().extra["outer.agility"], 0.12, 0.001)
	hero.worn["shoes"] = {"base": "straw", "grade": 2, "tier": 1, "traits": [["nimble", 5], ["strong", 5]]}
	hero.worn["jade"] = {"base": "bead", "grade": 1, "tier": 1, "traits": [["nimble", 5]]}
	assert_eq(hero.attributes()["agility"], 18, "ten at most from equipment")
	assert_eq(hero.points["agility"], 8)


func test_clothes_hold_off_one_kind() -> void:
	var build: Build = Build.new()
	build.extra["outer.harm"] = -0.2
	assert_almost_eq(build.harm(0.0), 0.8, 0.001)
	assert_almost_eq(build.harm(1.0), 1.0, 0.001)
	build.extra["harm"] = -0.4
	assert_almost_eq(build.harm(0.0), 0.6, 0.001, "never less than the limit")


func test_level() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "beishuo")
	hero.xp = HeroRecord.xp_for(10)
	assert_eq(hero.level(), 10)
	assert_almost_eq(hero.life(), 236.0, 0.01)


func test_a_save_comes_back_the_same() -> void:
	var hero: HeroRecord = HeroRecord.begin("听雨", 2, "wudeng")
	hero.practise("cangfeng", 60.0)
	hero.take({"base": "bead", "grade": 1, "tier": 2, "traits": [["keen", 5]]})
	hero.runs["bamboo"] = 2
	assert_true(Saves.store(1, hero))
	assert_eq(Saves.load_slot(1).to_data(), hero.to_data())
	assert_eq(Saves.read(Saves.code(hero)).to_data(), hero.to_data())


func test_a_broken_file_falls_back_to_the_copy() -> void:
	var hero: HeroRecord = HeroRecord.begin("One", 0, "zhenyue")
	Saves.store(1, hero)
	hero.silver = 50
	Saves.store(1, hero)
	FileAccess.open(Saves.path(1), FileAccess.WRITE).store_string("{\"game\": \"wux")
	assert_eq(Saves.load_slot(1).name, "One")
	assert_eq(Saves.load_slot(1).silver, 0)


func test_nonsense_and_newer_saves_are_refused() -> void:
	for text: String in ["", "hello", "WX1.abc", "WX1.!!!!", "{}", '{"game":"wuxia","hero":{}}', '{"game":"wuxia","hero":{"version":99,"styles":{"tingyu":{}}}}']:
		assert_null(Saves.read(text), text)
	var odd: HeroRecord = Saves.read('{"game":"wuxia","hero":{"version":1,"styles":{"tingyu":7,"nothing":{}},"gear":[5,{"base":"x"}],"worn":{"weapon":3},"schools":{"qingyan":{"member":true},"wudeng":{"member":true}},"xp":"many","inner":"liulan"}}')
	assert_eq(odd.styles.keys(), ["tingyu"] as Array[String])
	assert_eq(odd.gear.size(), 0)
	assert_true(odd.is_member("wudeng"), "a hero of an older version keeps both sects")
	assert_eq(odd.inner, "")


func test_ten_levels_keep_the_old_tiers() -> void:
	for one: Array in [[0.0, 0, 1], [119.0, 0, 3], [130.0, 0, 3], [130.0, 1, 4], [420.0, 2, 7], [1100.0, 2, 9], [1100.0, 3, 10]]:
		assert_eq(Mastery.level(one[0], one[1]), one[2], str(one))
	for tier: int in 4:
		assert_eq(Mastery.tier_of(Mastery.level_of(tier)), tier)


func test_ways_are_picked_after_a_breakthrough() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_false(hero.choose_way("tingyu", 0, 1))
	hero.styles["tingyu"].merge({"points": 420.0, "opened": 2}, true)
	assert_eq(hero.ways_unpicked("tingyu"), [0, 1] as Array[int])
	assert_true(hero.choose_way("tingyu", 0, 1))
	assert_eq(hero.ways_unpicked("tingyu"), [1] as Array[int])
	assert_true(hero.choose_way("tingyu", 0, 0), "and may be changed")
	hero.inners["liulan"].merge({"points": 420.0, "opened": 2}, true)
	assert_eq(hero.ways_unpicked("liulan"), [1] as Array[int], "a 内功 has one choice")
	assert_true(hero.choose_way("liulan", 1, 1))
	var build: Build = hero.build()
	assert_eq(build.inner_way, 1)
	assert_eq(build.level_of("tingyu"), 7)
	assert_almost_eq(build.kept["liulan"], 2.0 / 3.0, 0.001)
	assert_eq(HeroRecord.from_data(hero.to_data()).to_data(), hero.to_data())


func test_the_last_breakthrough_wants_a_duel() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.styles["tingyu"].merge({"points": 900.0, "opened": 2}, true)
	hero.earn_standing("qingyan", 999)
	hero.win_trial("qingyan")
	hero.pages["tingyu"] = 9
	assert_eq(hero.prove("qingyan"), PackedStringArray(), "not ripe yet")
	hero.practise("tingyu", 500.0)
	assert_eq(hero.ways_to_break("tingyu"), PackedStringArray(), "neither pages nor 贡献 nor an old trial")
	assert_eq(hero.prove("beishuo"), PackedStringArray())
	assert_eq(hero.prove("qingyan"), PackedStringArray(["tingyu"]))
	assert_true(hero.break_through("tingyu", "trial"))
	assert_eq(hero.level_in("tingyu"), 10)
	var loner: HeroRecord = HeroRecord.begin("B", 0, "qingyan")
	loner.learn("cangfeng")
	loner.styles["cangfeng"].merge({"points": 1100.0, "opened": 2}, true)
	loner.pages["cangfeng"] = 4
	assert_eq(loner.ways_to_break("cangfeng"), PackedStringArray(["page"]), "four pages without a sect")
	assert_true(loner.break_through("cangfeng", "page"))
	assert_eq(loner.pages["cangfeng"], 0)
	loner.practise("tingyu", 10.0)
	assert_eq(loner.styles["tingyu"]["points"], 15.0, "触类旁通")


func test_a_wandering_art_grows_by_deeds() -> void:
	var hero: HeroRecord = HeroRecord.begin("Lin", 0, "qingyan")
	assert_true(HeroRecord.wanders("jianxi"))
	assert_false(HeroRecord.wanders("liulan"))
	assert_false(HeroRecord.wanders("tingyu"))
	assert_false(hero.story.holds("knows:jianxi", hero))
	assert_eq(hero.story.act(["learn:jianxi"], hero).size(), 1)
	assert_eq(hero.story.act(["learn:jianxi"], hero).size(), 0, "only once")
	assert_true(hero.story.holds("knows:jianxi", hero))
	assert_eq(hero.inner, "liulan", "it does not push itself forward")
	hero.practise("jianxi", 20.0)
	assert_eq(hero.art("jianxi")["points"], 20.0, "at full speed without a sect")
	var most: Array = StyleData.inner("jianxi")["deed"]["needs"]
	for gate: int in 3:
		hero.art("jianxi")["points"] = Mastery.NEEDS[Mastery.GATES[gate]]
		assert_eq(hero.ways_to_break("jianxi"), PackedStringArray())
		hero.art("jianxi")["deeds"] = int(most[gate])
		assert_eq(hero.ways_to_break("jianxi"), PackedStringArray(["deed"]))
		assert_true(hero.break_through("jianxi", "deed"))
	assert_eq(hero.tier("jianxi"), 3)
	assert_eq(HeroRecord.from_data(hero.to_data()).deeds("jianxi"), int(most[2]))


func test_shops_do_not_sell_what_has_to_be_found() -> void:
	var hero: HeroRecord = HeroRecord.begin("Lin", 0, "qingyan")
	for i: int in 60:
		hero.count = i
		for one: Dictionary in Shop.stock("peddler", hero):
			assert_false(one["what"] == "page" and HeroRecord.wanders(str(one.get("art"))))
