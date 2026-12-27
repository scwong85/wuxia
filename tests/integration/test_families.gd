extends GutTest
## The six weapon families: what a perfect dash earns, missiles, swap attacks and forms that carry their own dodge.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var ground: ProvingGround
var hero: Fighter
var foe: Dummy


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	foe = ground.targets[0]
	for other: Dummy in ground.targets.slice(1):
		other.position = Vector3(60, 0, 60)


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.00001:
		left -= STEP
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		ground.missiles.tick(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


## A perfect dash, and the answer.
func _parry_with(style: String) -> void:
	hero.arm(0, style)
	hero.wish = Vector3(0, 0, -1)
	hero.press("dodge", ground.now)
	_run(STEP)
	hero.wish = Vector3.ZERO
	foe.start("dummy_sabre.chop", Vector3(0, 0, -1), 0.0)
	assert_eq(HitResolver.settle(foe, hero, foe.running_move(), Vector3(0, 0, -1), true)["result"], "parry")
	hero.press("strong", ground.now)
	_run(STEP)


func test_each_family_has_its_own_reward() -> void:
	_parry_with("tingyu")
	assert_eq(hero.running_move()["name"], "听雨还剑")
	assert_almost_eq(foe.posture.value, 26.0, 0.01)


func test_sabre_breaks_posture() -> void:
	_parry_with("duanjiang")
	assert_almost_eq(foe.posture.value, 58.0, 0.01)


func test_fists_send_the_attacker_past() -> void:
	_parry_with("hanyue")
	assert_lt(foe.push.z, -5.0)
	_run(0.5)
	assert_eq(foe.state, K.HURT)


func test_long_weapon_pushes_everyone_back() -> void:
	ground.targets[1].position = Vector3(1.6, 0, 2.0)
	_parry_with("pozhen")
	_run(0.5)
	assert_gt(foe.position.z, 2.3)
	assert_lt(ground.targets[1].health, ground.targets[1].most_health)


func test_short_weapon_slips_behind() -> void:
	_parry_with("cangfeng")
	assert_gt(hero.position.z, foe.position.z + 1.0)
	assert_lt(hero.facing().z, -0.9)
	_run(0.3)
	assert_lt(foe.health, foe.most_health)


func test_hidden_weapon_pins() -> void:
	_parry_with("liuying")
	assert_eq(foe.state, K.HELD)


func test_knives_fly_pierce_and_return() -> void:
	hero.arm(0, "liuying")
	foe.position = Vector3(0, 0, 5)
	ground.targets[1].position = Vector3(0.1, 0, 7.5)
	var seen: Array[Fighter] = []
	var look: Callable = func(hit: Dictionary) -> void: seen.append(hit["target"])
	Events.hit_landed.connect(look)
	hero.start("liuying.1", Vector3(0, 0, 1), 0.0)
	_run(1.6)
	Events.hit_landed.disconnect(look)
	assert_eq(seen.count(foe), 2, "out and back")
	assert_eq(seen.count(ground.targets[1]), 2)
	assert_eq(ground.missiles._flying.size(), 0)


func test_a_plain_knife_stops_at_the_first() -> void:
	hero.arm(0, "liuying")
	ground.targets[1].position = Vector3(0, 0, 4)
	hero.start("liuying.light1", Vector3(0, 0, 1), 0.0)
	_run(0.8)
	assert_lt(foe.health, foe.most_health)
	assert_eq(ground.targets[1].health, ground.targets[1].most_health)


func test_missiles_can_be_dashed_past_and_thrown_back() -> void:
	foe.arm(0, "liuying")
	foe.position = Vector3(0, 0, 6)
	hero.arm(0, "liuying")
	var window: Dictionary = FormClock.new(StyleData.find_move("liuying.light1")).windows[0]
	foe.face(Vector3(0, 0, -1))
	var targets: Array[Fighter] = [hero]
	ground.missiles.launch(foe, window, targets)
	_run(0.2)
	hero.press("dodge", ground.now)
	_run(1.0)
	assert_eq(hero.health, hero.most_health)
	assert_lt(foe.health, foe.most_health)


func test_first_hit_after_a_swap_is_stronger_once() -> void:
	hero.swap()
	hero.swap()
	assert_almost_eq(hero.power().damage, 1.3 * StyleData.might("tingyu"), 0.001)
	hero.start("tingyu.light1", Vector3(0, 0, 1), 0.0)
	_run(0.4)
	assert_almost_eq(hero.power().damage, StyleData.might("tingyu"), 0.001)


func test_some_forms_carry_a_dodge_and_some_cannot_be_stopped() -> void:
	hero.arm(0, "cangfeng")
	hero.start("cangfeng.3", Vector3(0, 0, 1), 0.0)
	_run(0.05)
	assert_eq(hero.receive(foe, foe.style()["moves"]["dummy_sabre.chop"], Vector3(0, 0, -1)), "dodge")
	hero.arm(0, "duanjiang")
	hero.start("duanjiang.1", Vector3(0, 0, 1), 0.0)
	_run(0.05)
	assert_eq(hero.receive(foe, foe.style()["moves"]["dummy_sabre.chop"], Vector3(0, 0, -1)), "hit")
	assert_eq(hero.state, K.ATTACK)


func test_behind_and_bleeding() -> void:
	hero.arm(0, "cangfeng")
	hero.start("cangfeng.2", Vector3(0, 0, 1), 3.4)
	_run(0.35)
	assert_gt(hero.position.z, foe.position.z)
	assert_lt(foe.health, foe.most_health, "cut from behind")
	hero.position = Vector3.ZERO
	foe.position = Vector3(0, 0, 1.4)
	hero.start("cangfeng.1", Vector3(0, 0, 1), 0.0)
	_run(0.5)
	var before: float = foe.health
	_run(0.5)
	assert_lt(foe.health, before)


func _hurt_by(move: String, held: Power.Hold) -> float:
	foe.rise()
	foe.health = foe.most_health
	foe.position = Vector3(0, 0, 1.5)
	if held != Power.Hold.NONE:
		foe.be_held(held, 2000.0)
	var move_of_it: Dictionary = StyleData.find_move(move)
	HitResolver.land(hero, foe, move_of_it, Vector3(0, 0, 1), true, move, 0)
	return foe.most_health - foe.health


func test_threads_and_the_air_make_the_right_forms_stronger() -> void:
	assert_almost_eq(_hurt_by("qiansi.4", Power.Hold.THREAD) / _hurt_by("qiansi.4", Power.Hold.NONE), 2.4, 0.05)
	assert_almost_eq(_hurt_by("talang.4", Power.Hold.AIR) / _hurt_by("talang.4", Power.Hold.NONE), 1.5, 0.05)
	assert_almost_eq(_hurt_by("talang.4", Power.Hold.THREAD) / _hurt_by("talang.4", Power.Hold.NONE), 1.0, 0.05)


func test_a_kick_throws_into_the_air_and_down_again() -> void:
	hero.arm(0, "talang")
	foe.position = Vector3(0, 0, 1.4)
	hero.start("talang.1", Vector3(0, 0, 1), 0.0)
	_run(0.7)
	assert_eq(foe.hold, Power.Hold.AIR)
	assert_gt(foe.skeleton.position.y, 0.6)
	_run(1.4)
	assert_eq(foe.skeleton.position.y, 0.0)


func test_the_open_fan_answers() -> void:
	hero.arm(0, "tingsong")
	hero.start("tingsong.1", Vector3(0, 0, 1), 0.0)
	_run(0.1)
	assert_eq(hero.receive(foe, foe.style()["moves"]["dummy_sabre.chop"], Vector3(0, 0, -1)), "parry")
	assert_eq(hero.running_move()["name"], "还风")
