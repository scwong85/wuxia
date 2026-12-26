extends GutTest

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var arena: Arena
var hero: Fighter
var dummy: Dummy


func before_each() -> void:
	arena = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_until(func() -> bool: return arena.ready_to_play, 5.0)
	# From here the test moves time by itself.
	arena.set_process(false)
	hero = arena.hero
	dummy = arena.dummies[0]
	for other: Dummy in arena.dummies.slice(1):
		other.position = Vector3(50, 0, 50)
		hero.foes.erase(other)
	dummy.position = Vector3(0, 0, 1.5)
	hero.aim = Vector3(0, 0, 1)
	hero.face(hero.aim)


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.00001:
		var step: float = minf(STEP, left)
		left -= step
		arena.now += step
		dummy.advance(step, arena.now, Vector3.UP)
		hero.advance(step, arena.now, Vector3.UP)


func test_light_chain_goes_through_three_cuts() -> void:
	var seen: PackedStringArray = []
	for i: int in 4:
		hero.press("light", arena.now)
		_run(0.02)
		seen.append(hero.running_move()["name"])
		while hero.busy():
			_run(STEP)
	assert_eq(seen, PackedStringArray(["起手", "回锋", "点水", "起手"]))


func test_a_pause_restarts_the_chain() -> void:
	hero.press("light", arena.now)
	_run(2.0)
	hero.press("light", arena.now)
	_run(0.02)
	assert_eq(hero.running_move()["name"], "起手")


func test_a_window_hits_once_and_triple_stab_three_times() -> void:
	var hits: Array[int] = [0]
	var count: Callable = func(_hit: Dictionary) -> void: hits[0] += 1
	Events.hit_landed.connect(count)
	hero.press("light", arena.now)
	_run(0.6)
	assert_eq(hits[0], 1)
	hits[0] = 0
	dummy.position = hero.position + Vector3(0, 0, 1.5)
	hero.press("form_2", arena.now)
	_run(1.2)
	assert_eq(hits[0], 3)
	Events.hit_landed.disconnect(count)


func test_hit_stop_holds_only_the_two_fighters() -> void:
	hero.press("form_1", arena.now)
	_run(0.02)
	while dummy.health == dummy.most_health and hero.state == K.ATTACK:
		_run(STEP)
	assert_gt(hero.clock.stop_left, 0.05)
	assert_gt(dummy.clock.stop_left, 0.05)
	assert_eq(arena.dummies[1].clock.stop_left, 0.0)
	var before: float = hero.state_ms
	_run(0.05)
	assert_lt(hero.state_ms - before, 15.0)


func test_a_flurry_flows_and_the_target_gives_way_at_once() -> void:
	hero.press("form_4", arena.now)
	_run(0.02)
	while dummy.health == dummy.most_health and hero.state == K.ATTACK:
		_run(STEP)
	assert_eq(hero.clock.stop_left, 0.0, "an early hit does not stop the attacker")
	var before: float = dummy.position.z
	_run(STEP)
	assert_gt(dummy.position.z, before)


func test_swap_waits_for_the_cancel_time_and_the_chain_goes_on() -> void:
	hero.press("light", arena.now)
	_run(0.02)
	hero.press("swap", arena.now)
	_run(0.05)
	assert_eq(hero.family(), "sword", "not yet")
	while hero.busy():
		_run(STEP)
	hero.press("swap", arena.now)
	hero.press("light", arena.now)
	_run(0.05)
	assert_eq(hero.family(), "fist")
	assert_eq(hero.running_move()["name"], "沉拳", "the second step of the chain, now with fists")
	assert_false(hero.held.visible)


func test_dodge_cancels_recovery_and_avoids_a_blow() -> void:
	hero.press("light", arena.now)
	_run(0.02)
	while hero.running_move() != {} and not FightState.allows(hero.state, hero.state_ms, "dodge", hero.running_move()):
		_run(STEP)
	hero.press("dodge", arena.now)
	_run(0.02)
	assert_eq(hero.state, K.DODGE)
	assert_eq(hero.receive(dummy, dummy.style()["moves"]["dummy_sabre.chop"], Vector3.FORWARD), "dodge")
	assert_eq(hero.health, hero.most_health)


func _let_dummy_strike(parry_before: float) -> void:
	dummy.position = Vector3(0, 0, 1.6)
	dummy.begin("dummy_sabre.chop", -dummy.position)
	var pressed: bool = false
	while dummy.state == K.ATTACK and dummy.form.ms < 1000.0:
		if not pressed and float(dummy.form.windows[0]["from"]) - dummy.form.ms <= parry_before:
			hero.press("parry", arena.now)
			pressed = true
		_run(STEP)


func test_parry_in_time_answers_with_a_thrust() -> void:
	_let_dummy_strike(100.0)
	assert_eq(hero.health, hero.most_health)
	assert_gt(dummy.posture.value, 20.0)
	assert_eq(hero.running_move().get("name"), "听雨还剑")
	_run(0.5)
	assert_lt(dummy.health, dummy.most_health, "the counter hits")


func test_parry_too_early_fails() -> void:
	_let_dummy_strike(260.0)
	assert_lt(hero.health, hero.most_health)
	assert_eq(dummy.posture.value, 0.0)


func test_broken_posture_opens_a_finisher() -> void:
	dummy.posture.value = 99.0
	hero.press("light", arena.now)
	_run(0.5)
	assert_eq(dummy.state, K.BROKEN)
	dummy.position = hero.position + Vector3(0, 0, 1.6)
	hero.press("light", arena.now)
	_run(0.03)
	assert_eq(hero.running_move()["name"], "一滴")
	_run(0.6)
	assert_eq(dummy.state, K.DOWN)
	assert_eq(arena.counts["finishers"], 1)
	_run(3.0)
	assert_eq(dummy.state, K.FREE, "it stands up again")
	assert_eq(dummy.health, dummy.most_health)


func test_every_form_of_both_styles_hits_a_target_in_front() -> void:
	for family: String in ["sword", "fist"]:
		while hero.family() != family:
			hero.swap()
		for i: int in range(1, 6):
			hero.position = Vector3.ZERO
			hero.push = Vector3.ZERO
			dummy.rise()
			dummy.position = Vector3(0, 0, 1.5)
			hero.aim = Vector3(0, 0, 1)
			hero.press("form_%d" % i, arena.now)
			_run(1.6)
			assert_lt(dummy.health, dummy.most_health, "%s form %d" % [family, i])
			_run(3.0)


func test_tuning_changes_the_running_game_and_can_be_undone() -> void:
	arena.tuning.visible = true
	arena.tuning.select("tingyu.3")
	var slider: HSlider = arena.tuning.find_child("damage", true, false)
	var move: Dictionary = hero.style()["moves"]["tingyu.3"]
	var before: float = move["damage"]
	slider.value = 3.0
	assert_eq(move["damage"], 3.0)
	arena.tuning.write(["cancelFromMs"], 5.0)
	assert_string_contains(arena.tuning._note.text, "cancelFromMs")
	arena.tuning.undo()
	assert_eq(hero.style()["moves"]["tingyu.3"]["damage"], before)


func test_bot_fight() -> void:
	arena.set_attacks(true)
	for other: Dummy in arena.dummies.slice(1):
		other.rise()
		hero.foes.append(other)
	arena.auto_play = true
	arena.set_process(true)
	await wait_seconds(25.0)
	for what: String in arena.counts:
		assert_gt(arena.counts[what], 0, what)
	assert_eq(StyleData.problems, PackedStringArray())
	assert_lt(hero.position.length(), 30.0)
