extends GutTest
## Each 内功 does what it says, on targets that stand still.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var ground: ProvingGround
var hero: Fighter
var foe: Dummy


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	foe = ground.targets[0]


func _learn(inner: String, tier: int = 0) -> void:
	var build: Build = Build.new()
	build.inner = inner
	build.inner_tier = tier
	hero.learn(build)


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.00001:
		left -= STEP
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


func _light(times: int = 1) -> void:
	for i: int in times:
		foe.position = hero.position + Vector3(0, 0, 1.5)
		hero.start("tingyu.light1", Vector3(0, 0, 1), 0.0)
		_run(0.7)


func test_every_third_hit_bursts() -> void:
	_learn("chiyao")
	var seen: Array[String] = []
	var look: Callable = func(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void: seen.append(what)
	Events.art_shown.connect(look)
	ground.targets[1].position = Vector3(40, 0, 0)
	ground.targets[2].position = Vector3(40, 0, 3)
	_light(2)
	assert_eq(seen.size(), 0)
	_light(1)
	assert_eq(seen, ["burst"] as Array[String])
	Events.art_shown.disconnect(look)


func test_five_layers_freeze_and_a_heavy_hit_shatters() -> void:
	_learn("hantan")
	foe.most_health = 10000.0
	foe.health = 10000.0
	_light(3)
	assert_eq(foe.chill, 3.0)
	assert_eq(foe.state, K.FREE)
	_light(1)
	foe.position = hero.position + Vector3(0, 0, 1.5)
	hero.start("tingyu.light1", Vector3(0, 0, 1), 0.0)
	_run(0.3)
	assert_eq(foe.state, K.HELD)
	foe.think(0.1, hero, true)
	assert_eq(foe.wish, Vector3.ZERO)
	var before: float = foe.health
	foe.position = hero.position + Vector3(0, 0, 1.5)
	hero.start("tingyu.1", Vector3(0, 0, 1), 0.0)
	_run(0.4)
	assert_ne(foe.state, K.HELD)
	assert_almost_eq(before - foe.health, 20.0 * 1.4 * 1.6 * StyleData.might("tingyu") * hero.build.factor("damage"), 0.5)


func test_the_mountain_does_not_flinch_and_shakes_the_ground() -> void:
	_learn("panyue")
	hero.start("tingyu.1", Vector3(0, 0, 1), 0.0)
	_run(0.05)
	hero.receive(foe, foe.style()["moves"]["dummy_sabre.chop"], Vector3(0, 0, -1))
	assert_eq(hero.state, K.ATTACK, "a small hit")
	ground.targets[1].position = Vector3(0.3, 0, 4.0)
	_run(0.4)
	assert_lt(ground.targets[1].health, ground.targets[1].most_health, "the wave reaches further than the sword")
	hero.start("tingyu.1", Vector3(0, 0, 1), 0.0)
	_run(0.05)
	hero.receive(foe, StyleData.find_move("dummy_fist.punch"), Vector3(0, 0, -1))
	assert_eq(hero.state, K.HURT, "a heavy one does stop it")


func test_an_afterimage_hits_again_and_cancels_come_earlier() -> void:
	_learn("liulan")
	var hits: Array[int] = [0]
	var count: Callable = func(hit: Dictionary) -> void: hits[0] += int(hit["target"] == foe)
	Events.hit_landed.connect(count)
	_light()
	assert_eq(hits[0], 2)
	Events.hit_landed.disconnect(count)
	hero.start("tingyu.light1", Vector3(0, 0, 1), 0.0)
	assert_lt(hero.running_move()["cancelFromMs"], StyleData.find_move("tingyu.light1")["cancelFromMs"])
	assert_gte(hero.running_move()["cancelFromMs"], hero.running_move()["hitWindowsMs"][-1][1])


func test_the_void_pulls_and_pays_back() -> void:
	_learn("guixu")
	foe.position = Vector3(0, 0, 2.2)
	_light()
	assert_lt(foe.position.z, 1.9)
	var plain: float = foe.most_health - foe.health
	hero.receive(foe, foe.style()["moves"]["dummy_sabre.chop"], Vector3(0, 0, -1))
	_run(0.5)
	assert_gt(hero.art.charge, 0.1)
	hero.start("tingyu.1", Vector3(0, 0, 1), 0.0)
	assert_eq(hero.art.charge, 0.0)
	assert_gt(plain, 0.0)


func test_a_guard_keeps_what_the_void_has_stored() -> void:
	_learn("guixu")
	hero.take_up(["gudeng"])
	hero.art.charge = 0.5
	hero.start("gudeng.1", Vector3(0, 0, 1), 0.0)
	assert_eq(hero.art.charge, 0.5)
	hero.start("gudeng.2", Vector3(0, 0, 1), 0.0)
	assert_eq(hero.art.charge, 0.0)


func test_wider_milestones_reach_further() -> void:
	for id: String in ["chiyao", "panyue"]:
		var build: Build = Build.new()
		build.inner = id
		assert_false(build.rule().has("wide"))
		build.inner_tier = 1
		assert_gt(float(build.rule()["wide"]), 1.1, id)
		build.inner_tier = 2
		var plain: float = build.rule()["wide"]
		build.inner_way = 0
		assert_almost_eq(float(build.rule()["wide"]), plain * 1.45, 0.001, id)


func test_only_lightness_costs_qi() -> void:
	hero.endless_qi = false
	hero.qi = 5.0
	hero.press("strong", ground.now)
	_run(0.05)
	assert_eq(hero.running_move()["name"], "疏雨敲竹")
	_run(1.5)
	assert_gte(hero.qi, 5.0)
	hero.qi = 5.0
	hero.leap_goal = Vector3(4, 0, 0)
	hero.press("leap", ground.now)
	_run(0.05)
	assert_null(hero.leap)


# --- Milestones: what the tiers of a 内功 add

func test_shattering_ice_chills_the_neighbours() -> void:
	_learn("hantan", 2)
	ground.targets[1].position = Vector3(1.0, 0, 1.6)
	foe.be_held(Power.Hold.FROST, 2000.0)
	ground.targets[1].chill = 0.0
	hero.start("tingyu.counter", Vector3(0, 0, 1), 0.0)
	HitResolver.land(hero, foe, StyleData.find_move("tingyu.1"), Vector3(0, 0, 1), true, "tingyu.1", 0)
	assert_eq(ground.targets[1].chill, 2.0)


func test_a_burst_sets_off_what_burns() -> void:
	_learn("chiyao", 3)
	ground.targets[1].position = Vector3(40, 0, 0)
	ground.targets[2].position = Vector3(40, 0, 3)
	var seen: Array[int] = [0]
	var look: Callable = func(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void: seen[0] += int(what == "burst")
	Events.art_shown.connect(look)
	_light(3)
	assert_gt(foe.bleed, 0.0, "it burns")
	assert_eq(seen[0], 1)
	seen[0] = 0
	foe.bleed = 30.0
	_light(3)
	assert_gt(seen[0], 1)
	Events.art_shown.disconnect(look)


func test_a_strong_attack_shields_who_knows_the_mountain() -> void:
	var blow: Dictionary = foe.style()["moves"]["dummy_sabre.chop"]
	_learn("panyue", 1)
	hero.press("strong", ground.now)
	_run(0.05)
	hero.receive(foe, blow, Vector3(0, 0, -1))
	var plain: float = hero.most_health - hero.health
	_learn("panyue", 2)
	_run(9.0)
	hero.health = hero.most_health
	hero.press("strong", ground.now)
	_run(0.05)
	hero.receive(foe, blow, Vector3(0, 0, -1))
	assert_almost_eq(hero.most_health - hero.health, plain * 0.5, 0.01)


func test_nothing_stops_the_ultimate_of_the_mountain() -> void:
	for tier: int in [2, 3]:
		_learn("panyue", tier)
		hero.kit.reset()
		hero.press("ultimate", ground.now)
		_run(0.05)
		hero.receive(foe, StyleData.find_move("dummy_fist.punch"), Vector3(0, 0, -1))
		assert_eq(hero.state, K.ATTACK if tier == 3 else K.HURT)
		_run(4.0)


func test_mist_breathes_and_follows_twice() -> void:
	_learn("liulan", 3)
	hero.endless_qi = false
	hero.qi = 10.0
	hero.art.turned_away("parry")
	assert_almost_eq(hero.qi, 35.0, 0.01)
	var hits: Array[int] = [0]
	var count: Callable = func(hit: Dictionary) -> void: hits[0] += int(hit["target"] == foe)
	Events.hit_landed.connect(count)
	_light()
	assert_eq(hits[0], 3)
	Events.hit_landed.disconnect(count)


func test_the_void_lets_go_in_the_ultimate() -> void:
	_learn("guixu", 3)
	for button: String in ["strong", "ultimate"]:
		hero.kit.reset()
		hero.art.charge = 0.5
		hero.press(button, ground.now)
		_run(0.02)
		assert_almost_eq(float(hero.art._bonus), (0.5 if button == "strong" else 0.9) * hero.art.might(), 0.001)
		_run(4.0)


func test_passives_stay_without_their_inner_art() -> void:
	var build: Build = Build.new()
	build.inner = "chiyao"
	build.kept = {"hantan": 1.0, "panyue": 1.0 / 3.0}
	hero.learn(build)
	assert_almost_eq(hero.posture.most, 100.0 + 5.0 / 3.0, 0.01)
	assert_eq(build.plus("dodgeWindowMs"), 20.0)


func test_strokes_grow_with_mastery() -> void:
	var build: Build = Build.new()
	var move: Dictionary = StyleData.find_move("tingyu.light1")
	var widths: Array = []
	for tier: int in 4:
		build.style_tiers["tingyu"] = tier
		var looks: Array = build.tune(move, "tingyu")["strokes"]
		widths.append(looks[0]["width"])
		assert_eq(looks.size(), 1 if tier < 2 else 2)
	assert_true(widths[0] < widths[1] and widths[1] < widths[2] and widths[2] < widths[3])
	assert_eq(move["strokes"].size(), 1, "the data itself stays as it is")


func test_what_friends_send_is_kept_within_reason() -> void:
	var power: Power = Power.unpack([1e9, -4, 1, 99, 99, 77, 1e9, 1e9, 7, 99, 1e9, 1e9, 1e9, 1e9])
	assert_eq(power.hush, 4.0)
	assert_eq([power.venom, power.venom_bite, power.venom_s], [5.0, 40.0, 20.0])
	assert_lt(power.feeble, 0.07)
	assert_eq(power.inner, 1.0)
	assert_eq(power.damage, 12.0)
	assert_eq(power.posture, 0.0)
	assert_eq(power.hold, Power.Hold.AIR)
	assert_eq(Power.unpack([1.0]).damage, 1.0)
	var build: Build = Build.from_wire({"inner": "nothing", "innerTier": 9, "tiers": {"tingyu": 8, 3: 3}})
	assert_eq(build.inner, "")
	assert_eq(build.inner_tier, 3)
	assert_eq(build.style_tiers, {"tingyu": 3} as Dictionary[String, int])


func test_mastery_waits_for_a_breakthrough() -> void:
	assert_eq(Mastery.tier(500.0, 3), 2)
	assert_eq(Mastery.tier(500.0, 1), 1)
	assert_eq(Mastery.practise(419.0, 1, 50.0), 469.0, "the rest waits in the reserve")
	assert_eq(Mastery.practise(419.0, 1, 900.0), 620.0, "of one level")
	assert_true(Mastery.ripe(420.0, 1))
	assert_eq(Mastery.practise(5000.0, 3, 1.0), 5000.0)


# --- The wandering 内功: no element, they work on the hero and on the course of the fight

func _blow() -> void:
	hero._safe = 0.0
	HitResolver.land(foe, hero, StyleData.find_move("dummy_sabre.chop"), Vector3(0, 0, -1), true, "dummy_sabre.chop", 0)


func _seen(arts: Array[String]) -> Callable:
	var look: Callable = func(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void: arts.append(what)
	Events.art_shown.connect(look)
	return look


func test_breath_returns_health_only_in_a_fight() -> void:
	_learn("yangxi")
	hero.health = 100.0
	_run(6.0)
	assert_eq(hero.health, 100.0, "nobody to fight")
	for i: int in 9:
		_light()
	assert_almost_eq(hero.health, 100.0 + hero.most_health * 0.014, 0.01)


func test_an_undisturbed_breath_is_deeper_and_a_perfect_dash_draws_one() -> void:
	_learn("yangxi", 2)
	hero.health = 100.0
	hero.passives.fighting = 60.0
	_run(3.0)
	hero.art.turned_away("parry")
	assert_almost_eq(hero.health, 100.0 + hero.most_health * 0.014 * 1.6 * hero.art.might(), 0.01)
	var now_health: float = hero.health
	hero.art.turned_away("parry")
	assert_eq(hero.health, now_health, "not twice in a row")


func test_a_breath_at_full_health_guards() -> void:
	_learn("yangxi", 3)
	hero.passives.fighting = 60.0
	_run(5.1)
	assert_gt(hero.shield, 1.0)


func test_the_rate_of_keen_blows_is_kept() -> void:
	seed(5)
	_learn("jianxi")
	var keen: int = 0
	var gap: int = 0
	var longest: int = 0
	for i: int in 1000:
		var power: Power = Power.new()
		hero.passives.season(foe, power)
		keen += int(power.keen)
		gap = 0 if power.keen else gap + 1
		longest = maxi(longest, gap)
		assert_true(is_equal_approx(power.damage, 1.6 if power.keen else 1.0))
	assert_between(keen, 165, 195, "18 in a hundred")
	assert_lt(longest, 10, "nobody waits long")


func test_a_perfect_dash_makes_sure_and_a_wound_dulls_the_eye() -> void:
	_learn("jianxi", 2)
	hero.art.turned_away("parry")
	var power: Power = Power.new()
	hero.passives.season(foe, power)
	assert_true(power.keen)
	_light(3)
	assert_gt(hero.art.stored(), 0.2)
	_blow()
	assert_eq(hero.art.stored(), 0.0)


func test_the_mirror_turns_a_blow_away_and_harm_strikes_back() -> void:
	_learn("huijing")
	foe.position = Vector3(0, 0, 1.5)
	_blow()
	var hurt: float = hero.health
	assert_lt(hurt, hero.most_health)
	var before: float = foe.health
	_run(0.1)
	assert_lt(foe.health, before, "harm strikes back")
	hero.art.turned_away("parry")
	assert_eq(hero.art.marks(), 1)
	_blow()
	assert_eq(hero.health, hurt, "the mirror")
	assert_eq(foe.state, K.HURT, "it stumbles as after a perfect dash")
	assert_eq(hero.art.marks(), 0, "and does not raise itself again")
	_blow()
	assert_lt(hero.health, hurt)


func test_the_mirror_does_not_last_and_lets_crimson_blows_through() -> void:
	_learn("huijing", 3)
	hero.art.turned_away("parry")
	assert_eq(hero.art.marks(), 2)
	var red: Dictionary = StyleData.find_move("dummy_sabre.chop").duplicate()
	red["unparryable"] = true
	assert_ne(hero.receive(foe, red, Vector3(0, 0, -1)), "parry")
	_run(7.1)
	assert_eq(hero.art.marks(), 0)


func test_poison_eats_and_weakens_but_never_kills() -> void:
	_learn("chenke", 1)
	foe.most_health = 10000.0
	foe.health = 10000.0
	_light(10)
	assert_eq(foe.venom, 8.0, "no more than this tier allows")
	assert_almost_eq(foe.vigour(), 1.0 - 8.0 * 0.025 * hero.art.might(), 0.001)
	var before: float = foe.health
	_run(1.0)
	assert_lt(foe.health, before - 5.0)
	foe.health = 3.0
	_run(3.0)
	assert_eq(foe.health, 1.0)
	_run(3.0)
	assert_eq(foe.venom, 0.0, "it wears off")


func test_a_strong_attack_calls_poison_out_and_it_spreads() -> void:
	_learn("chenke", 3)
	foe.most_health = 10000.0
	foe.health = 10000.0
	ground.targets[1].position = Vector3(1.5, 0, 2.5)
	ground.targets[1].venom = 0.0
	var arts: Array[String] = []
	var look: Callable = _seen(arts)
	_light(6)
	ground.targets[1].venom = 0.0
	assert_false(arts.has("outbreak"))
	foe.position = hero.position + Vector3(0, 0, 1.5)
	hero.start(Kit.strong(hero.style(), 0)[0], Vector3(0, 0, 1), 0.0)
	_run(0.6)
	assert_has(arts, "outbreak")
	assert_lt(foe.venom, 5.0)
	assert_gt(ground.targets[1].venom, 0.0)
	Events.art_shown.disconnect(look)


func test_kills_whet_the_edge_and_it_drinks() -> void:
	_learn("yinfeng", 2)
	assert_eq(hero.art.marks(), 0)
	hero.art.killed(foe)
	hero.art.broke(foe)
	assert_eq(hero.art.marks(), 3)
	for i: int in 4:
		hero.art.killed(foe)
	assert_eq(hero.art.marks(), 5)
	var power: Power = Power.new()
	hero.art.hit_landing(foe, {}, power)
	assert_almost_eq(power.damage, 1.0 + 0.3 * hero.art.might(), 0.001)
	hero.health = 100.0
	_light()
	assert_gt(hero.health, 100.0)
	_run(12.5)
	assert_eq(hero.art.marks(), 0)


func test_at_the_summit_the_edge_fades_slowly() -> void:
	_learn("yinfeng", 3)
	for i: int in 5:
		hero.art.killed(foe)
	_run(12.5)
	assert_eq(hero.art.marks(), 4)


func test_wandering_passives_work_with_any_inner_art() -> void:
	var build: Build = Build.new()
	build.inner = "panyue"
	build.kept = {"yangxi": 1.0, "jianxi": 1.0, "huijing": 1.0, "chenke": 1.0, "yinfeng": 1.0}
	hero.learn(build)
	hero.health = 100.0
	foe.position = Vector3(0, 0, 1.5)
	foe.bleed = 10.0
	seed(3)
	var keen: int = 0
	for i: int in 500:
		var power: Power = Power.new()
		hero.passives.season(foe, power)
		keen += int(power.keen)
		assert_almost_eq(power.damage, 1.04 * (Passives.KEEN if power.keen else 1.0), 0.001)
	assert_between(keen, 16, 24)
	hero.passives.killed()
	assert_almost_eq(hero.health, 100.0 + hero.most_health * 0.015, 0.001)
	hero.passives.fighting = 1.0
	_run(1.0)
	assert_almost_eq(hero.health, 100.0 + hero.most_health * 0.016, 0.02)
	foe.bleed = 0.0
	var before: float = foe.health
	_blow()
	_run(0.1)
	assert_lt(foe.health, before)
