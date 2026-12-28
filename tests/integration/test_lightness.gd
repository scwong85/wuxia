extends GutTest
## 轻功: leaping, falling, walls, water, blows from above, and enemies that follow or throw.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0
const LAYOUT: Dictionary = {
	"half": [30.0, 30.0],
	"solids": [{"kind": "house", "at": [0.0, -5.0], "size": [6.0, 4.0], "top": 3.0, "ridge": 4.0}, {"kind": "deck", "at": [10.0, 0.0], "size": [4.0, 4.0], "top": 3.0}],
	"water": [{"at": [-11.5, 0.0], "size": [7.0, 40.0]}],
}

var trial: Trial
var hero: Fighter


func before_each() -> void:
	trial = (load("res://scenes/trial.tscn") as PackedScene).instantiate()
	add_child_autofree(trial)
	await wait_until(func() -> bool: return trial.ready_to_play, 5.0)
	trial.set_process(false)
	hero = trial.hero
	trial.set_place(LAYOUT)
	hero.position = Vector3.ZERO
	hero.rise()


func _run(seconds: float, wish: Vector3 = Vector3.ZERO) -> void:
	for i: int in roundi(seconds / STEP):
		trial.now += STEP
		hero.wish = wish
		hero.advance(STEP, trial.now, Vector3.UP)
		for foe: Foe in trial.foes:
			foe.advance(STEP, trial.now, Vector3.UP)
		trial.missiles.tick(STEP, trial.now, Vector3.UP)


func _leap(to: Vector3) -> void:
	hero.leap_goal = Fighter.land.landing(hero.position, to)
	hero.press("leap", trial.now)


func _foe(kind: String, at: Vector3) -> Foe:
	var foe: Foe = Foe.make(kind)
	foe.home = at
	var some: Array[Foe] = [foe]
	trial.put_foes(some)
	foe.enter()
	foe.mind.rest = 99.0
	return foe


func test_a_leap_lands_on_the_roof_and_costs_breath() -> void:
	hero.endless_qi = false
	_leap(Vector3(0, 3.6, -5))
	_run(0.1)
	assert_eq(hero.state, K.LEAP)
	_run(1.0)
	assert_eq(hero.state, K.FREE)
	assert_gt(hero.position.y, 2.9)
	assert_lt(hero.qi, 100.0)
	hero.qi = 3.0
	_leap(Vector3(0, 0, 0))
	_run(0.1)
	assert_ne(hero.state, K.LEAP, "out of breath")


func test_leaps_chain_in_the_air() -> void:
	_leap(Vector3(4, 0, 4))
	_run(0.35)
	var first: Leap = hero.leap
	_leap(Vector3(8, 0, 4))
	_run(0.05)
	assert_ne(hero.leap, first)
	assert_not_null(hero.leap)


func test_walking_off_an_edge_falls_but_a_lunge_stops() -> void:
	hero.position = Vector3(10, 3, 0)
	_run(0.6, Vector3(1, 0, 0))
	assert_eq(hero.state, K.LEAP)
	_run(1.0)
	assert_eq(hero.position.y, 0.0)
	hero.position = Vector3(11.7, 3, 0)
	hero.start("tingyu.1", Vector3(1, 0, 0), 4.0)
	_run(0.5)
	assert_almost_eq(hero.position.y, 3.0, 0.01)


func test_walls_stop_and_carry() -> void:
	_run(1.0, Vector3(0, 0, -1))
	assert_almost_eq(hero.position.z, -2.68, 0.05)
	hero.climbs = true
	_run(0.3, Vector3(0, 0, -1))
	assert_true(hero.climbing)
	assert_gt(hero.position.y, 0.8)
	_run(0.7, Vector3(0, 0, -1))
	assert_false(hero.climbing)
	assert_gt(hero.position.y, 2.9, "over the edge onto the roof")


func test_nobody_walks_dashes_or_is_thrown_into_water() -> void:
	for wish: Vector3 in [Vector3(-1, 0, 0), Vector3(-1, 0, 0.8), Vector3(-0.4, 0, -1)]:
		hero.position = Vector3(-7, 0, 0)
		for i: int in 3:
			_run(0.5, wish)
			hero.press("dodge", trial.now)
			_run(0.5, wish)
			assert_false(Fighter.land.over_water(Fighter.flat(hero.position), 0.0))
			assert_gt(hero.position.x, -8.0, "still on this side")
	assert_lt(hero.position.z, -3.0, "along the bank one can walk")
	hero.position = Vector3(-7, 0, 0)
	hero.push = Vector3(-30, 0, 0)
	_run(0.8)
	assert_between(hero.position.x, -8.0, -7.0)
	var foe: Foe = _foe("spearman", Vector3(-7, 0, 3))
	_run(0.5)
	foe.push = Vector3(-30, 0, 0)
	_run(0.8)
	assert_between(foe.position.x, -8.0, -7.0)


func test_a_leap_crosses_water_and_a_short_one_leads_back() -> void:
	hero.position = Vector3(-7.4, 0, 0)
	_run(0.5)
	_leap(Fighter.land.landing(hero.position, hero.position + Vector3(-4, 0, 0), true))
	_run(1.5)
	assert_lt(hero.position.x, -15.0, "aimed at the water it goes on to the far bank")
	hero.position = Vector3(-7.4, 0, 0)
	_run(0.5)
	hero.leap_goal = Vector3(-12, 0, 0)
	hero.press("leap", trial.now)
	_run(0.7)
	assert_almost_eq(hero.position.x, -12.0, 0.01, "in the water")
	_run(0.15, Vector3(-1, 0, 0))
	assert_almost_eq(hero.position.x, -12.0, 0.01, "nobody walks there")
	_leap(Vector3(-17, 0, 0))
	_run(1.5)
	assert_almost_eq(hero.position.x, -17.0, 0.01, "but another leap is possible")
	hero.leap_goal = Vector3(-12, 0, 0)
	hero.press("leap", trial.now)
	_run(1.8)
	assert_almost_eq(hero.position.x, -17.0, 0.01, "back where they stood")
	assert_eq(hero.health, hero.most_health)


func test_who_wakes_up_in_the_water_gets_out() -> void:
	var foe: Foe = _foe("spearman", Vector3(-7, 0, 3))
	_run(0.5)
	foe.position = Vector3(-12, 0, 3)
	hero.position = Vector3(-7, 0, 0)
	_run(0.6)
	hero.position = Vector3(-12, 0, 0)
	_run(0.6)
	for who: Fighter in [hero, foe] as Array[Fighter]:
		assert_false(Fighter.land.over_water(Fighter.flat(who.position), 0.0), who.name)


func test_blows_from_the_air() -> void:
	var foe: Foe = _foe("spearman", Vector3(3, 0, 3))
	_run(0.5)
	var before: float = foe.health
	_leap(Vector3(3, 0, 3))
	_run(0.45)
	hero.press("light", trial.now)
	_run(0.1)
	assert_eq(hero.form.id, "air.plunge")
	_run(0.5)
	assert_lt(foe.health, before)
	assert_eq(hero.position.y, 0.0)


func test_height_keeps_blows_apart() -> void:
	var foe: Foe = _foe("cutter", Vector3(8.2, 0, 0))
	_run(0.5)
	hero.position = Vector3(9.2, 3, 0)
	foe.begin("foe_sabre.cut", Vector3(1, 0, 0))
	_run(1.5)
	assert_eq(hero.health, hero.most_health)


func test_one_that_can_leap_follows() -> void:
	var foe: Foe = _foe("cutter", Vector3(6, 0, 3))
	hero.position = Vector3(10, 3, 0)
	for i: int in 200:
		foe.mind.think(STEP, hero)
		_run(STEP)
	assert_almost_eq(foe.position.y, 3.0, 0.1)


func test_one_that_cannot_throws_stones() -> void:
	var foe: Foe = _foe("spearman", Vector3(6, 0, 4))
	hero.position = Vector3(8.4, 3, 1.6)
	hero.health = hero.most_health
	foe.mind.rest = 0.0
	foe.mind.granted = true
	for i: int in 400:
		foe.mind.think(STEP, hero)
		foe.mind.granted = true
		_run(STEP)
	assert_almost_eq(foe.position.y, 0.0, 0.1)
	assert_lt(hero.health, hero.most_health, "hit by a stone from below")


func test_houses_stop_arrows() -> void:
	assert_true(Fighter.land.blocks(Vector3(0, 1.2, -5)))
	assert_false(Fighter.land.blocks(Vector3(0, 1.2, 0)))
	assert_false(Fighter.land.blocks(Vector3(0, 5.2, -5)))


func test_a_blow_ends_a_leap() -> void:
	_leap(Vector3(6, 0, 4))
	_run(0.3)
	hero.stagger(true, Vector3.BACK)
	_run(1.2)
	assert_null(hero.leap)
	assert_eq(hero.position.y, 0.0)


func test_a_friend_is_seen_leaping() -> void:
	var ally: Ally = Ally.new(2)
	trial.add_child(ally)
	ally.hear_act("leap", "", Vector3.ZERO, Vector3(0, 3.6, -5), 0, 0.0)
	assert_eq(ally.state, K.LEAP)
	for i: int in 80:
		ally.guide.hear(Vector3(0, 3.6, -5), Vector3.BACK, Vector3.ZERO)
		ally.advance(STEP, trial.now, Vector3.UP)
	assert_almost_eq(ally.position.y, 3.6, 0.1)
	assert_eq(ally.state, K.FREE)
