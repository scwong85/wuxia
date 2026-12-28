extends GutTest
## 招牌: the small rule of each style, and what it gains with the 内功 that it is 相合 with.

const STEP: float = 1.0 / 60.0
const AHEAD: Vector3 = Vector3(0, 0, 1)

var ground: ProvingGround
var hero: Fighter
var foe: Dummy
var seen: Array[String] = []
var deeds: Array[String] = []


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	foe = ground.targets[0]
	seen.clear()
	deeds.clear()
	Events.art_shown.connect(_see)
	Events.deed_done.connect(_note)


func after_each() -> void:
	Events.art_shown.disconnect(_see)
	Events.deed_done.disconnect(_note)
	Signature.banners.clear()


func _see(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void:
	seen.append(what)


func _note(_who: Fighter, art: String) -> void:
	deeds.append(art)


func _take(style: String, accord: bool = false, tier: int = 2) -> Signature:
	hero.arm(0, style)
	hero.slot = 0
	var build: Build = Build.new()
	build.style_tiers[style] = tier
	if accord:
		build.inner = StyleData.load_style(style)["accord"]["inner"]
		build.inner_tier = 1
	hero.learn(build)
	for target: Dummy in ground.targets:
		target.most_health = 100000.0
		target.rise()
		target.posture = Posture.new(100000.0)
	return hero.signature()


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		ground.missiles.tick(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


func _do(move: String, seconds: float = 0.6, there: float = 1.5) -> void:
	foe.position = hero.position + AHEAD * there
	hero.start("%s.%s" % [hero.style()["id"], move], AHEAD, 0.0)
	_run(seconds)


func test_every_style_has_a_rule_and_every_inner_art_three_partners() -> void:
	var partners: Dictionary[String, int] = {}
	var rules: Array = []
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		rules.append(style["sign"]["rule"])
		partners[style["accord"]["inner"]] = partners.get(style["accord"]["inner"], 0) + 1
		assert_not_null(_take(id), id)
	assert_eq(rules.size(), 30)
	for rule: String in rules:
		assert_eq(rules.count(rule), 1, rule)
	for inner: String in StyleData.inners():
		assert_eq(partners.get(inner, 0), 3, inner)


func test_five_styles_for_each_weapon_and_two_for_each_school() -> void:
	var families: Dictionary[String, int] = {}
	for id: String in StyleData.player_styles():
		var family: String = StyleData.load_style(id)["family"]
		families[family] = families.get(family, 0) + 1
	assert_eq(families.size(), 6)
	for family: String in families:
		assert_eq(families[family], 5, family)
	for id: String in StyleData.schools():
		var school: Dictionary = StyleData.schools()[id]
		assert_eq(school["styles"].size(), 2)
		for style: String in school["styles"]:
			assert_eq(StyleData.load_style(style)["family"], school["weapon"], "%s teaches one weapon" % id)
			assert_eq(StyleData.load_style(style)["school"], id)
		assert_eq(StyleData.load_style(school["styles"][0])["accord"]["inner"], school["inner"], "a pupil starts with a pair")


func test_a_pair_needs_both_arts_past_the_first_breakthrough() -> void:
	var sign: Signature = _take("tingyu", true)
	assert_true(sign.chimes())
	assert_eq(sign.num("lasts"), 2.4)
	hero.build.inner_tier = 0
	assert_false(sign.chimes())
	assert_eq(sign.num("lasts"), 1.5)
	hero.build.inner_tier = 1
	hero.build.style_tiers["tingyu"] = 0
	assert_false(sign.chimes())


func test_rain_quickens_and_dries() -> void:
	var sign: Signature = _take("tingyu")
	for i: int in 5:
		_do("light1", 0.4)
	assert_eq(sign.marks(), 5)
	assert_gt(sign.pace(), 1.1)
	assert_has(deeds, "tingyu")
	_run(2.0)
	assert_eq(sign.marks(), 0)


func test_the_thrown_sword_stays_and_comes_back() -> void:
	var sign: Signature = _take("lishou")
	_do("1", 0.5, 3.0)
	assert_true(sign.away())
	assert_has(seen, "plant:Sword")
	assert_false(hero.held.visible, "the hand is empty")
	assert_eq(sign.chain(["x"]), ["lishou.palm1", "lishou.palm2", "lishou.palm3"])
	assert_eq(sign.strong(["x"], "plain"), ["lishou.recall"])
	assert_eq(hero.kit.wait(hero.style(), "strong"), 0.0)
	var before: float = foe.health
	hero.start("lishou.recall", AHEAD, 0.0)
	assert_lt(foe.health, before, "it cuts whoever stands between")
	assert_false(sign.away())
	assert_true(hero.held.visible)
	_do("1", 0.5, 3.0)
	_run(9.0)
	assert_false(sign.away(), "it does not stay for ever")


func test_a_stake_is_paid_but_never_kills() -> void:
	_take("guzhu")
	hero.health = hero.most_health
	_do("1", 1.0)
	assert_almost_eq(hero.health, hero.most_health * 0.92, 0.5)
	hero.health = 3.0
	_run(1.0)
	_do("1", 1.0)
	assert_eq(hero.health, 1.0)


func test_the_tide_goes_out_and_comes_in() -> void:
	var sign: Signature = _take("tuichao")
	for i: int in 3:
		_do("light1", 0.4)
	assert_eq(sign.marks(), 3)
	var move: Dictionary = hero.style()["moves"]["tuichao.1"]
	assert_almost_eq(float(sign.shaped(move, "tuichao.1")["dash"]["metres"]), float(move["dash"]["metres"]) + 2.7, 0.01)
	_do("1", 0.8)
	assert_eq(sign.marks(), 0)


func test_an_enemy_can_be_seized_and_hurled() -> void:
	var sign: Signature = _take("baoshi")
	_do("1", 0.5)
	assert_eq(sign.strong(["x"], "plain"), ["baoshi.hurl"])
	assert_lt(sign.harm(), 1.0, "it takes a part of the blows")
	_do("hurl", 0.6)
	assert_eq(sign.strong(["x"], "plain"), ["x"])


func test_three_points_and_then_one_palm() -> void:
	var sign: Signature = _take("wenmai", true)
	_do("light1", 0.5)
	assert_eq(sign.marks(), 1)
	foe.state = Fighter.Kind.BROKEN
	foe.state_ms = 0.0
	hero.kit.since_dash = 0.0
	_do("light2", 0.5)
	assert_eq(sign.marks(), 3)
	hero.health = 50.0
	_do("1", 0.6)
	assert_lt(sign.marks(), 3)
	assert_eq(deeds, ["wenmai"] as Array[String])
	assert_gt(hero.health, 50.0, "回春")


func test_a_cup_lets_a_small_blow_slip_past() -> void:
	var sign: Signature = _take("fuzui")
	sign.dashed(hero.position)
	assert_eq(sign.marks(), 1)
	assert_true(sign.slips(foe, {}))
	assert_false(sign.slips(foe, {}), "one cup, one blow")


func test_a_banner_shelters_who_stands_at_it() -> void:
	_take("liqi")
	_do("1", 0.6)
	assert_eq(Signature.banners.size(), 1)
	assert_true(Signature.under_banner(hero.position))
	assert_false(Signature.under_banner(hero.position + Vector3(6, 0, 0)))
	_run(8.5)
	assert_eq(Signature.banners.size(), 0)


func test_a_dash_leaves_a_shadow_to_go_back_to() -> void:
	var sign: Signature = _take("liuyingbi")
	sign.dashed(hero.position + Vector3(0, 0, 4))
	var before: float = foe.health
	_do("1", 0.3)
	assert_almost_eq(hero.position.z, 4.0, 0.8)
	assert_lt(foe.health, before)
	assert_eq(sign.stored(), 0.0)


func test_the_fan_opens_and_shuts() -> void:
	var sign: Signature = _take("tingsong")
	assert_true(sign.turns(), "open, it turns a blow away")
	assert_false(sign.turns(), "but not two at once")
	_do("1", 0.6)
	assert_eq(sign.marks(), 0)
	_run(8.0)
	assert_false(sign.turns(), "shut, it never does")


func test_the_rope_ties_one_enemy_for_four_blows() -> void:
	var sign: Signature = _take("xizhou")
	_do("1", 0.7, 4.0)
	assert_eq(sign.marks(), 4)
	_do("light1", 0.4)
	assert_eq(sign.marks(), 3)


func test_stones_close_around_who_stands_between() -> void:
	var sign: Signature = _take("luozi")
	for at: Vector3 in [Vector3(-2, 0, 0), Vector3(2, 0, 0), Vector3(0, 0, 4)]:
		sign.dashed(hero.position + at)
	assert_eq(sign.marks(), 3)
	var before: float = foe.health
	_do("1", 0.1)
	assert_lt(foe.health, before)
	assert_eq(sign.marks(), 0)
	assert_has(seen, "lift:Stone")


func test_a_new_start_forgets_everything() -> void:
	for id: String in ["tingyu", "xingcao", "baobing", "luozi"]:
		_take(id)
		_do("light1", 0.4)
		hero.forget_signs()
		assert_eq(hero.signature().marks(), 0, id)


## Every rule with its pair, through every move of the style: nothing breaks.
func test_all_of_them_with_their_partners() -> void:
	for id: String in StyleData.player_styles():
		_take(id, true, Build.TOP)
		for move: String in ProvingGround.used(hero.style(), Build.TOP) + Array(hero.style()["arts"].get("more", {}).get("strong", [])):
			hero.signature().dashed(hero.position - AHEAD)
			_do(move.get_slice(".", 1), 0.8)
		hero.forget_signs()
	assert_eq(StyleData.problems, PackedStringArray())
