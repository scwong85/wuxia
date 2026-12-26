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
	assert_almost_eq(before - foe.health, 20.0 * 1.4 * 1.6, 0.5)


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


func test_forms_cost_qi_and_light_hits_bring_it_back() -> void:
	hero.endless_qi = false
	hero.qi = 5.0
	hero.press("form_1", ground.now)
	_run(0.05)
	assert_eq(hero.state, K.FREE)
	_light()
	assert_gt(hero.qi, 12.0)
	hero.press("form_1", ground.now)
	_run(0.05)
	assert_eq(hero.state, K.ATTACK)


func test_passives_stay_without_their_inner_art() -> void:
	var build: Build = Build.new()
	build.inner = "chiyao"
	build.mastered = ["hantan", "panyue"]
	hero.learn(build)
	assert_almost_eq(hero.posture.most, 105.0, 0.01)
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
	var power: Power = Power.unpack([1e9, -4, 1, 99, 99, 77, 1e9, 1e9])
	assert_eq(power.damage, 12.0)
	assert_eq(power.posture, 0.0)
	assert_eq(power.hold, Power.Hold.POINT)
	assert_eq(Power.unpack([1.0]).damage, 1.0)
	var build: Build = Build.from_wire({"inner": "nothing", "innerTier": 9, "tiers": {"tingyu": 8, 3: 3}})
	assert_eq(build.inner, "")
	assert_eq(build.inner_tier, 3)
	assert_eq(build.style_tiers, {"tingyu": 3} as Dictionary[String, int])


func test_mastery_waits_for_a_breakthrough() -> void:
	assert_eq(Mastery.tier(500.0, 3), 2)
	assert_eq(Mastery.tier(500.0, 1), 1)
	assert_eq(Mastery.practise(419.0, 1, 50.0), 420.0)
	assert_true(Mastery.ripe(420.0, 1))
	assert_eq(Mastery.practise(5000.0, 3, 1.0), 5000.0)
