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
	assert_eq(hero.styles["tingyu"]["points"], 120.0)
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


func test_rivals_close_each_other() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	assert_eq(hero.rival_in_the_way("wudeng"), "qingyan")
	assert_false(hero.join("wudeng"))
	assert_true(hero.join("zhenyue"))
	hero.earn_standing("qingyan", 50)
	assert_true(hero.leave("qingyan"))
	assert_eq(hero.standing("qingyan"), 0)
	assert_true(hero.styles.has("tingyu"), "what was learned stays")
	assert_true(hero.join("wudeng"))
	assert_false(hero.join("qingyan"))


func test_an_art_can_be_pieced_together_but_grows_slowly() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	hero.pages["cangfeng"] = 3
	assert_true(hero.piece_together("cangfeng"))
	hero.practise("cangfeng", 20.0)
	assert_eq(hero.styles["cangfeng"]["points"], 10.0)
	assert_eq(hero.hands.size(), 2)


func test_gear_adds_up() -> void:
	var hero: HeroRecord = HeroRecord.begin("A", 0, "qingyan")
	var item: Dictionary = {"base": "cold_iron", "grade": 2, "tier": 1, "traits": [["third", 25], ["ward", 20]]}
	assert_true(hero.take(item))
	assert_eq(hero.worn["weapon"], item, "worn at once when the place is empty")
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
	assert_false(odd.is_member("wudeng"), "never two rivals")
	assert_eq(odd.inner, "")
