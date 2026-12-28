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
	hero.press("strong", arena.now)
	_run(1.2)
	assert_eq(hits[0], 3)
	Events.hit_landed.disconnect(count)


func test_hit_stop_holds_only_the_two_fighters() -> void:
	hero.begin("tingyu.1", hero.aim)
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
	hero.begin("tingyu.4", hero.aim)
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
	assert_eq(hero.receive(dummy, dummy.style()["moves"]["dummy_sabre.chop"], Vector3.FORWARD), "parry")
	assert_eq(hero.health, hero.most_health)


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


func test_every_button_of_both_styles_hits_a_target_in_front() -> void:
	for family: String in ["sword", "fist"]:
		while hero.family() != family:
			hero.swap()
		for button: String in ["light", "strong", "ultimate"]:
			hero.position = Vector3.ZERO
			hero.push = Vector3.ZERO
			dummy.rise()
			dummy.position = Vector3(0, 0, 1.5)
			hero.aim = Vector3(0, 0, 1)
			hero.press(button, arena.now)
			_run(1.6)
			assert_lt(dummy.health, dummy.most_health, "%s %s" % [family, button])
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


# --- Slow frames must not make a slow fight

func test_long_frames_do_not_slow_the_fight_down() -> void:
	for long: float in [0.016, 0.1, 0.12, 0.2, 0.25]:
		var before: float = arena.now
		for i: int in 8:
			arena._process(long)
		assert_almost_eq(arena.now - before, long * 8.0, 0.001, "%s seconds a frame" % long)
	assert_gt(float(Engine.max_physics_steps_per_frame) / Engine.physics_ticks_per_second, Stage.HITCH, "the engine hands over the whole frame")


func test_running_covers_as_much_ground_with_long_frames() -> void:
	arena.auto_play = false
	var ways: PackedFloat32Array = []
	for long: float in [1.0 / 60.0, 0.2]:
		hero.position = Vector3(-8, 0, -8)
		Settings._use(false, true)
		Settings.touch_stick = Vector2(1, 0)
		for i: int in roundi(2.0 / long):
			arena._process(long)
		ways.append(hero.position.x + 8.0)
	Settings._use(false, false)
	assert_almost_eq(ways[1], ways[0], ways[0] * 0.05)


func test_a_stop_of_many_seconds_passes_as_a_short_one() -> void:
	var before: float = arena.now
	arena._process(20.0)
	assert_almost_eq(arena.now - before, Stage.HITCH, 0.001)
