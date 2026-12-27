extends GutTest
## What the milestones of the attributes do, one after another.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var ground: ProvingGround
var hero: Fighter
var near: Dummy
var other: Dummy
var seen: Array[String] = []


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	near = ground.targets[0]
	other = ground.targets[1]
	for one: Dummy in ground.targets:
		one.most_health = 5000.0
		one.health = 5000.0
	ground.targets[2].position = Vector3(40, 0, 0)
	seen.clear()
	Events.art_shown.connect(_look)


func after_each() -> void:
	Events.art_shown.disconnect(_look)


func _look(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void:
	seen.append(what)


func _learn(points: Dictionary, inner: String = "") -> void:
	var build: Build = Build.new()
	build.feats = Attributes.feats(points)
	build.inner = inner
	hero.learn(build)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


func _strike(move: String = "tingyu.light1") -> void:
	near.position = hero.position + Vector3(0, 0, 1.4)
	hero.start(move, Vector3(0, 0, 1), 0.0)
	_run(0.8)


func _finish() -> void:
	near.position = hero.position + Vector3(0, 0, 1.4)
	near.break_open()
	_strike("tingyu.finisher")


func test_where_they_begin() -> void:
	assert_eq(Attributes.feats({"force": 9}), PackedStringArray())
	assert_eq(Attributes.feats({"force": 10, "insight": 35}), PackedStringArray(["quake", "ready", "flow", "both"]))
	var all: PackedStringArray = Attributes.feats({"force": 40, "agility": 40, "body": 40, "breath": 40, "insight": 40})
	for id: String in FeatArt.ALL:
		assert_true(all.has(id), id)
	assert_eq(all.size(), 15)


func test_a_finisher_shakes_the_ground_heals_and_readies() -> void:
	other.position = Vector3(1.8, 0, 1.8)
	_finish()
	assert_eq(other.health, 5000.0, "not without the feats")
	near.rise()
	_learn({"force": 10, "body": 10, "insight": 10})
	hero.health = 100.0
	hero.kit.spend(hero.style(), "strong")
	other.position = Vector3(1.8, 0, 1.8)
	_finish()
	assert_lt(other.health, 5000.0)
	assert_almost_eq(hero.health, 120.0, 0.1)
	assert_eq(hero.kit.wait(hero.style(), "strong"), 0.0)
	for what: String in ["quake", "mend", "ready"]:
		assert_has(seen, what)


func test_a_thrown_enemy_knocks_over_others() -> void:
	_learn({"force": 20})
	other.position = Vector3(0, 0, 2.6)
	near.position = Vector3(0, 0, 1.4)
	hero.start("tingyu.1", Vector3(0, 0, 1), 0.0)
	near.push = Vector3(0, 0, 9)
	hero.feat_art.hit_landed({"target": near, "direction": Vector3(0, 0, 1), "power": Power.new(), "move": {}, "result": "hit", "heavy": true, "last": false}, "tingyu.1")
	_run(0.1)
	assert_eq(other.state, K.HURT)
	assert_has(seen, "shove")


func test_breaking_a_posture_sends_a_shockwave() -> void:
	_learn({"force": 35})
	other.position = Vector3(1.8, 0, 1.8)
	near.posture.value = near.posture.most - 1.0
	_strike()
	assert_eq(near.state, K.BROKEN)
	assert_lt(other.health, 5000.0)


func test_the_first_hit_after_a_leap() -> void:
	_learn({"agility": 10})
	_strike()
	assert_does_not_have(seen, "shove")
	hero.leap_goal = hero.position
	hero._spring()
	_run(1.0)
	hero.since_leap = 0.1
	_strike()
	assert_has(seen, "shove")
	seen.clear()
	_strike()
	assert_does_not_have(seen, "shove", "only the first")


func test_an_image_draws_the_enemies() -> void:
	near.lure(Vector3(5, 0, 5), 1.0)
	assert_eq(near.sees(hero), Vector3(5, 0, 5))
	_run(1.1)
	assert_eq(near.sees(hero), hero.position)
	_learn({"agility": 20})
	hero.press("dodge", ground.now)
	_run(0.7)
	assert_eq(seen.count("decoy"), 1)
	hero.press("dodge", ground.now)
	_run(0.7)
	assert_eq(seen.count("decoy"), 1, "not every time")


func test_slow_time_slows() -> void:
	near.start(near.style()["chain"][0], Vector3(0, 0, 1), 0.0)
	near.slowed = 1.0
	_run(0.1)
	assert_lt(near.form.ms, 60.0)


func test_a_perfect_dash() -> void:
	_learn({"agility": 35, "insight": 35})
	for style: Dictionary in hero.styles:
		hero.kit.spend(style, "strong")
	hero._dash_perfectly(near, {})
	assert_has(seen, "still")
	for style: Dictionary in hero.styles:
		assert_eq(hero.kit.wait(style, "strong"), 0.0)


func test_one_small_hit_does_not_interrupt() -> void:
	_learn({"body": 20})
	var light: Dictionary = StyleData.find_move("air.touch")
	hero.receive(near, light, Vector3(0, 0, 1))
	assert_eq(hero.state, K.FREE)
	hero.receive(near, light, Vector3(0, 0, 1))
	assert_eq(hero.state, K.HURT, "the second one does")


func test_a_deadly_blow_leaves_one_standing_once() -> void:
	_learn({"body": 35})
	var power: Power = Power.new()
	power.damage = 12.0
	hero.health = 20.0
	assert_ne(hero.receive(near, StyleData.find_move("air.shove"), Vector3(0, 0, 1), power), "fell")
	assert_eq(hero.health, 1.0)
	_run(1.2)
	assert_eq(hero.receive(near, StyleData.find_move("air.shove"), Vector3(0, 0, 1), power), "fell")
	hero.rise()
	hero.feat_art.clear()
	_run(1.0)
	hero.health = 20.0
	assert_ne(hero.receive(near, StyleData.find_move("air.shove"), Vector3(0, 0, 1), power), "fell", "again in the next room")


func test_full_breath_strengthens_inner_force() -> void:
	_learn({"breath": 10})
	var power: Power = Power.new()
	power.inner = 0.5
	hero.qi = hero.most_qi
	hero.feat_art.season(power)
	assert_almost_eq(power.damage, 1.05, 0.001)
	hero.qi = 10.0
	hero.feat_art.season(power)
	assert_almost_eq(power.damage, 1.05, 0.001)


func test_every_inner_art_can_be_let_off() -> void:
	for id: String in StyleData.inners():
		_learn({"breath": 35}, id)
		hero.feat_art.clear()
		hero.position = Vector3.ZERO
		near.rise()
		near.position = Vector3(0, 0, 1.2)
		var before: float = near.health
		seen.clear()
		hero.swap()
		_run(0.5)
		assert_lt(near.health, before, id)
		assert_false(seen.is_empty(), id)
		seen.clear()
		_run(0.2)
		near.rise()
		var last: String = Kit.ultimate(hero.style(), 0)
		_strike(last)
		_run(1.0)
		assert_has(seen, "charge", "the last blow of 绝 with " + id)


func test_the_bonus_of_a_swap_lasts() -> void:
	hero.swap()
	assert_true(hero.spend_swap())
	assert_false(hero.spend_swap())
	_learn({"insight": 20})
	hero.swap()
	for i: int in 3:
		assert_true(hero.spend_swap())
	assert_false(hero.spend_swap())
