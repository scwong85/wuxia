extends GutTest

const K := FightState.Kind
const MOVE: Dictionary = {
	"lengthMs": 500.0, "dodgeFromMs": 160.0, "cancelFromMs": 230.0, "hitWindowsMs": [[80.0, 120.0], [150.0, 160.0]],
	"dash": {"metres": 2.0, "fromMs": 50.0, "toMs": 100.0}, "damage": 0.5, "posture": 5.0, "final": {"damage": 2.0},
}


func test_attack_cancels() -> void:
	assert_false(FightState.allows(K.ATTACK, 159.0, "dodge", MOVE))
	assert_true(FightState.allows(K.ATTACK, 160.0, "dodge", MOVE), "dodge cancels recovery early")
	for action: String in ["light", "strong", "ultimate", "swap"]:
		assert_false(FightState.allows(K.ATTACK, 229.0, action, MOVE), action)
		assert_true(FightState.allows(K.ATTACK, 230.0, action, MOVE), action)


func test_nothing_cancels_being_hurt() -> void:
	for state: FightState.Kind in [K.HURT, K.BROKEN, K.DOWN]:
		assert_false(FightState.allows(state, 9999.0, "dodge"))


func test_dodge_window() -> void:
	assert_true(FightState.evades(K.DODGE, 100.0))
	assert_false(FightState.evades(K.DODGE, FightState.DODGE_SAFE_MS + 1.0))


func test_hit_windows_open_and_close() -> void:
	var clock: FormClock = FormClock.new(MOVE)
	assert_eq(clock.advance(79.0).size(), 0)
	assert_eq(clock.advance(1.0).size(), 1)
	assert_eq(clock.advance(30.0).size(), 1)
	assert_eq(clock.advance(20.0).size(), 1, "it was still open when this step began")
	assert_eq(clock.advance(10.0).size(), 0)
	assert_eq(clock.advance(20.0)[0]["move"]["damage"], 2.0, "the last window uses the final values")
	assert_false(clock.over())
	clock.advance(400.0)
	assert_true(clock.over())


func test_a_slow_frame_cannot_skip_a_window() -> void:
	assert_eq(FormClock.new(MOVE).advance(300.0).size(), 2)


func test_dash_adds_up_at_any_frame_rate() -> void:
	for step: float in [4.0, 16.7, 33.3, 200.0]:
		var clock: FormClock = FormClock.new(MOVE)
		var total: float = 0.0
		while clock.ms < 200.0:
			var before: float = clock.ms
			clock.advance(step)
			total += clock.dash_between(before, clock.ms)
		assert_almost_eq(total, 2.0, 0.001)


func test_hit_stop_slows_only_its_own_clock() -> void:
	var stopped: FightClock = FightClock.new()
	var other: FightClock = FightClock.new()
	stopped.stop(60.0)
	stopped.stop(30.0)
	var first: float = stopped.take(0.02)
	var second: float = stopped.take(0.02)
	var third: float = stopped.take(0.02)
	assert_lt(first, 0.003, "it bites at once")
	assert_true(first < second and second < third, "and lets go smoothly")
	assert_eq(stopped.take(0.02), 0.02, "stops do not add up")
	assert_eq(other.take(0.05), 0.05)
	assert_eq(Engine.time_scale, 1.0)


func test_hit_stop_is_the_same_at_any_frame_rate() -> void:
	var totals: Array[float] = []
	for steps: int in [1, 3, 12]:
		var clock: FightClock = FightClock.new()
		clock.stop(60.0, FightClock.LIGHT)
		var total: float = 0.0
		for i: int in steps:
			total += clock.take(0.12 / steps)
		totals.append(total)
	assert_almost_eq(totals[0], totals[1], 0.0001)
	assert_almost_eq(totals[0], totals[2], 0.0001)


func test_hit_stop_can_be_turned_off() -> void:
	FightClock.strength = 0.0
	var clock: FightClock = FightClock.new()
	clock.stop(100.0)
	FightClock.strength = 1.0
	assert_eq(clock.take(0.02), 0.02)


func test_posture() -> void:
	var posture: Posture = Posture.new(100.0)
	assert_false(posture.add(60.0))
	posture.recover(Posture.QUIET)
	assert_eq(posture.value, 60.0, "it waits before it drains")
	posture.recover(1.0)
	assert_almost_eq(posture.value, 60.0 - Posture.DRAIN, 0.001)
	assert_true(posture.add(100.0))
	assert_eq(posture.value, 0.0)


func test_damage() -> void:
	assert_almost_eq(Damage.health(MOVE, false, Power.new()), 10.0, 0.001)
	assert_almost_eq(Damage.health(MOVE, true, Power.new()), 15.0, 0.001)
	assert_eq(Damage.posture(MOVE, true, Power.new()), 0.0)


func test_wards() -> void:
	var outer: Power = Power.new()
	var inner: Power = Power.new()
	inner.inner = 1.0
	assert_almost_eq(Damage.health(MOVE, false, outer, Damage.Ward.ARMOUR), 7.0, 0.001)
	assert_almost_eq(Damage.health(MOVE, false, inner, Damage.Ward.ARMOUR), 11.5, 0.001)
	assert_almost_eq(Damage.health(MOVE, false, outer, Damage.Ward.BREATH), 11.5, 0.001)
	assert_almost_eq(Damage.health(MOVE, false, inner, Damage.Ward.BREATH), 7.0, 0.001)
	assert_almost_eq(Damage.health(MOVE, true, outer, Damage.Ward.ARMOUR), 15.0, 0.001, "破 leaves no ward")
	outer.add_inner(2.0)
	assert_eq([outer.damage, outer.inner], [2.0, 0.5], "what is added is 内劲")
	var build: Build = Build.new()
	assert_almost_eq(build.power("duanjiang").inner, 0.1, 0.001)
	build.extra["inner"] = 0.4
	assert_gt(build.power("tingyu").inner, 0.55, "points in 内息 shift the kind")


## The right kind of weapon is clearly better, the wrong one still does.
func test_the_right_weapon_against_a_ward() -> void:
	var build: Build = Build.new()
	var heavy: float = Damage.bite(build.power("duanjiang"), Damage.Ward.ARMOUR)
	var soft: float = Damage.bite(build.power("qiansi"), Damage.Ward.ARMOUR)
	assert_between(soft / heavy, 1.2, 1.5)
	assert_gt(heavy, 0.65)


func test_soft_aim() -> void:
	var ahead: Vector2 = Vector2(0, 1)
	var near: Dictionary = SoftAim.pick(Vector2.ZERO, ahead, [Vector2(0.5, 2), Vector2(-2, -1)])
	assert_almost_eq(rad_to_deg(near["facing"].angle_to(Vector2(0.5, 2))), 0.0, 0.1, "it turns to the target")
	assert_almost_eq(near["distance"], Vector2(0.5, 2).length(), 0.001)
	var far_off: Dictionary = SoftAim.pick(Vector2.ZERO, ahead, [Vector2(2.2, 2)])
	assert_almost_eq(absf(rad_to_deg(ahead.angle_to(far_off["facing"]))), SoftAim.TURN, 0.1, "but only so far")
	assert_eq(SoftAim.pick(Vector2.ZERO, ahead, [Vector2(0, -1), Vector2(0, 9)])["facing"], ahead)


func test_a_hero_does_not_stop_again_and_again() -> void:
	var hero: FightClock = FightClock.new()
	var foe: FightClock = FightClock.new()
	var lost: Vector2 = Vector2.ZERO
	for i: int in 240:  # two seconds in a crowd, a heavy blow every tenth of a second
		if i % 12 == 0:
			hero.stop(110.0, FightClock.HEAVY, true)
			foe.stop(110.0)
		lost += Vector2(1.0 / 120.0 - hero.take(1.0 / 120.0), 1.0 / 120.0 - foe.take(1.0 / 120.0))
	assert_lt(lost.x, 0.4, "time that a hero loses")
	assert_gt(lost.y, 1.0)
	for i: int in 240:
		hero.take(1.0 / 120.0)
	hero.stop(180.0, FightClock.HEAVY, true)
	assert_almost_eq(hero.stop_left, 0.18, 0.001, "a single great blow keeps its weight")
