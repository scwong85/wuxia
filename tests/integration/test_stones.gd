extends GutTest
## What each stone does in robe, shoes and pendant.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var ground: ProvingGround
var hero: Fighter
var near: Dummy
var other: Dummy


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	near = ground.targets[0]
	other = ground.targets[1]
	for one: Dummy in ground.targets:
		one.most_health = 5000.0
		one.health = 5000.0
	other.position = Vector3(-2, 0, 0)
	ground.targets[2].position = Vector3(40, 0, 0)


func _wear(slot: String, stone: String, inner: String = "") -> void:
	var build: Build = Build.new()
	build.stones[slot] = stone
	build.inner = inner
	hero.learn(build)
	hero.stone_art.clear()


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


func _strike(move: String = "tingyu.light1") -> void:
	near.position = hero.position + Vector3(0, 0, 1.4)
	hero.start(move, Vector3(0, 0, 1), 0.0)
	_run(0.9)


func _be_struck(times: int = 1) -> void:
	for i: int in times:
		hero.position = Vector3.ZERO
		hero.receive(near, StyleData.find_move("tingyu.light1"), Vector3(0, 0, -1))
		_run(0.5)


func _leap(to: Vector3) -> void:
	hero.fly(Leap.between(hero.position, to))
	_run(1.1)


func _hurt(who: Dummy) -> float:
	return 5000.0 - who.health


func test_nothing_without_a_stone() -> void:
	hero.learn(Build.new())
	_be_struck(6)
	_leap(Vector3(0, 0, -1))
	assert_eq(_hurt(near), 0.0)
	assert_eq(_hurt(other), 0.0)
	assert_eq(hero.stone_art.pace(), 0.0)
	assert_eq(hero.stone_art.steadies(), 1.0)


func test_the_robe_answers_blows() -> void:
	_wear("robe", "frost")
	_be_struck()
	assert_gt(near.chill, 1.0)
	assert_eq(other.chill, 0.0, "only whoever struck")
	near.health = 5000.0
	_wear("robe", "thunder")
	_be_struck(4)
	assert_eq(_hurt(near), 0.0)
	_be_struck()
	assert_gt(_hurt(near), 5.0, "the fifth")
	_wear("robe", "echo")
	hero.health = hero.most_health
	_be_struck()
	assert_gt(_hurt(other), 0.0, "everybody near")


func test_the_robe_throws_back_and_rests() -> void:
	_wear("robe", "wind")
	other.position = Vector3(-1.5, 0, 0)
	_be_struck()
	assert_lt(other.position.x, -2.2)
	var before: float = other.health
	other.position = Vector3(-1.5, 0, 0)
	_be_struck()
	assert_eq(other.health, before, "not again so soon")
	_run(10.0)
	other.position = Vector3(-1.5, 0, 0)
	_be_struck()
	assert_lt(other.health, before)


func test_the_robe_helps_in_need() -> void:
	_wear("robe", "fall")
	_be_struck()
	assert_eq(_hurt(other), 0.0)
	hero.health = hero.most_health * 0.29
	_be_struck()
	assert_gt(_hurt(other), 20.0)


func test_the_robe_steadies_in_a_crowd() -> void:
	_wear("robe", "lode")
	assert_eq(hero.stone_art.steadies(), 1.0, "two are no crowd")
	ground.targets[2].position = Vector3(2, 0, 0)
	assert_almost_eq(hero.stone_art.steadies(), 0.75, 0.001)
	_wear("robe", "lode++")
	assert_almost_eq(hero.stone_art.steadies(), 0.55, 0.001)


func test_shoes_and_leaps() -> void:
	near.position = Vector3(0, 0, 3)
	other.position = Vector3(0, 0, 7)
	_wear("shoes", "wind")
	_leap(Vector3(0, 0, 6))
	assert_gt(_hurt(near), 0.0, "flown over")
	near.health = 5000.0
	hero.position = Vector3.ZERO
	_wear("shoes", "frost")
	_leap(Vector3(0, 0, 6))
	assert_eq(near.chill, 0.0)
	assert_gt(other.chill, 0.5)
	other.health = 5000.0
	hero.position = Vector3(0, 0, 4)
	other.position = Vector3(0, 0, 6)
	_wear("shoes", "fall")
	_leap(Vector3(0, 0, 5))
	var low: float = _hurt(other)
	other.health = 5000.0
	hero.position = Vector3(0, 0, -3)
	other.position = Vector3(0, 0, 6)
	_leap(Vector3(0, 0, 5))
	assert_gt(low, 0.0)
	assert_gt(_hurt(other), low * 1.3, "a longer leap is higher")


func test_the_first_blow_after_a_leap() -> void:
	_strike()
	var once: float = _hurt(near)
	near.health = 5000.0
	_wear("shoes", "thunder")
	_leap(hero.position + Vector3(0, 0, -1))
	_strike()
	assert_almost_eq(_hurt(near) / once, 1.6, 0.05)
	near.health = 5000.0
	_strike()
	assert_almost_eq(_hurt(near), once, 0.5, "only the first")


func test_shoes_and_dashes() -> void:
	_wear("shoes", "lode")
	near.position = Vector3(0, 0, 3)
	other.position = Vector3(-9, 0, 0)
	hero.wish = Vector3(0, 0, -1)
	hero._dodge()
	hero.wish = Vector3.ZERO
	_run(0.8)
	assert_lt(near.position.z, 1.5, "it comes along")
	_wear("shoes", "echo")
	other.health = 5000.0
	hero.position = Vector3.ZERO
	hero._dodge()
	_run(0.6)
	other.position = hero.position + Vector3(-1, 0, 0)
	assert_eq(_hurt(other), 0.0)
	hero.wish = Vector3(-0.2, 0, 0)
	hero._dodge()
	hero.wish = Vector3.ZERO
	other.position = hero.position + Vector3(-3, 0, 0)
	_run(0.6)
	assert_gt(_hurt(other), 0.0, "the second dash")


func test_the_pendant_and_perfect_dashes() -> void:
	_wear("jade", "frost")
	hero._dodge()
	hero.receive(near, StyleData.find_move("tingyu.light1"), Vector3(0, 0, -1))
	assert_almost_eq(other.chill, 2.0, 0.01)
	var answer: String = Kit.strong(hero.style(), 0, "counter")[0]
	_run(2.0)
	hero.position = Vector3.ZERO
	_wear("jade", "")
	near.health = 5000.0
	_strike(answer)
	var once: float = _hurt(near)
	near.rise()
	near.health = 5000.0
	hero.position = Vector3.ZERO
	_wear("jade", "thunder")
	_strike(answer)
	assert_gt(_hurt(near), once * 1.1)


func test_the_pendant_and_the_ultimate() -> void:
	_wear("jade", "lode")
	other.position = Vector3(-6, 0, 0)
	hero.start(Kit.ultimate(hero.style(), 0), Vector3(0, 0, 1), 0.0)
	_run(0.5)
	assert_gt(other.position.x, -5.0)


func test_the_pendant_quickens_after_a_swap() -> void:
	_wear("jade", "wind")
	hero.swap()
	assert_almost_eq(hero.stone_art.pace(), 0.1, 0.001)
	_run(3.1)
	assert_eq(hero.stone_art.pace(), 0.0)


func test_the_pendant_lets_the_inner_art_act() -> void:
	for id: String in StyleData.inners():
		_wear("jade", "echo", id)
		hero.position = Vector3.ZERO
		var seen: Array[String] = []
		var look: Callable = func(_who: Fighter, what: String, _at: Vector3, _way: Vector3, _size: float) -> void: seen.append(what)
		Events.art_shown.connect(look)
		for i: int in 12:
			near.health = 5000.0
			near.rise()
			hero.stone_art.hit_landed({"target": near, "direction": Vector3(0, 0, 1), "last": true}, "tingyu.light1")
		assert_true(hero.stone_art.going(), id)
		seen.clear()
		_run(0.5)
		assert_false(seen.is_empty(), id)
		Events.art_shown.disconnect(look)


func test_a_strong_enemy_readies_the_ultimate() -> void:
	_wear("jade", "fall")
	var strong: Foe
	for id: String in StyleData.enemies():
		if strong == null and StyleData.enemies()[id].get("rank", "") == "elite":
			strong = Foe.make(id)
	autofree(strong)
	hero.kit.spend(hero.style(), "ultimate")
	hero.stone_art.killed(near)
	assert_gt(hero.kit.wait(hero.style(), "ultimate"), 0.0)
	hero.stone_art.killed(strong)
	assert_eq(hero.kit.wait(hero.style(), "ultimate"), 0.0)
	hero.kit.spend(hero.style(), "ultimate")
	hero.stone_art.killed(strong)
	assert_gt(hero.kit.wait(hero.style(), "ultimate"), 0.0, "it rests")


func test_quality_makes_the_numbers_larger() -> void:
	assert_almost_eq(Craft.amount("wind+", "robe", "share"), 0.49, 0.001)
	assert_almost_eq(Craft.amount("wind+", "robe", "apart"), 10.0 / 1.4, 0.001)
	assert_eq(Craft.amount("wind++", "robe", "radius"), Craft.amount("wind", "robe", "radius"))
	assert_almost_eq(float(Epiphanies.about("frost++")["chill"]), 0.72, 0.001)
	assert_eq(Craft.about("salve+"), {})
	assert_ne(Craft.about("frost+")["name"], Craft.about("frost")["name"])
	assert_almost_eq(float(StyleData.craft()["supplies"]["frost"]["chill"]), 0.4, 0.001, "the data stays as it is")
