extends GutTest
## A look of one's own: what others send is never trusted, and old heroes keep theirs.


func test_only_what_exists() -> void:
	var look: Dictionary = Appearance.tidy({"gender": 7, "face": -3, "skin": "x", "hair": 99.5, "own": 1, "more": true})
	for what: String in Appearance.LISTS:
		assert_between(int(look[what]), 0, Appearance.choices(look, what).size() - 1, what)
	assert_false(look["own"])
	assert_false(look.has("more"))
	assert_eq(Appearance.tidy("nonsense", 1), Appearance.usual(1))


func test_the_worn_things_of_others() -> void:
	assert_eq(Appearance.tidy_shown({"robe": ["quilted", 9], "jade": ["quilted", 1], "shoes": 3, "hat": ["x", 1]}), {"robe": ["quilted", 3]})
	assert_eq(Appearance.tidy_shown(null), {})


func test_it_is_saved_and_old_heroes_keep_their_look() -> void:
	var hero: HeroRecord = HeroRecord.begin("阿青", 0, "qingyan")
	hero.appearance = Appearance.tidy({"gender": 1, "face": 2, "hair": 3, "dye": 5, "own": true})
	var again: HeroRecord = HeroRecord.from_data(JSON.parse_string(JSON.stringify(hero.to_data())))
	assert_eq(again.appearance, hero.appearance)
	var old: Dictionary = HeroRecord.begin("老僧", 2, "qingyan").to_data()
	old.erase("appearance")
	assert_eq(HeroRecord.from_data(old).appearance, Appearance.usual(2))


func test_gender_only_proposes() -> void:
	var look: Dictionary = Appearance.of_gender(Appearance.tidy({"skin": 3, "dye": 4}), 1)
	assert_eq([look["gender"], look["skin"], look["dye"]], [1, 3, 4])
	assert_eq(Outfit.names(look.merged({"beard": 2}, true), {}).has("Beard_Pointed"), true)


func test_own_clothes_hide_the_robe_but_not_the_rest() -> void:
	var shown: Dictionary = {"robe": ["quilted", 1], "jade": ["tiger", 1]}
	var look: Dictionary = Appearance.usual(0)
	assert_has(Outfit.names(look, shown), "Wear_Quilted_m")
	look["own"] = true
	assert_has(Outfit.names(look, shown), "Wear_Robe_m")
	assert_has(Outfit.names(look, shown), "Hang_Tooth")
