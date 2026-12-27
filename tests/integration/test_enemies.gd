extends GutTest
## Enemies: waves, turns, phases, warnings and what cannot be parried.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var trial: Trial
var hero: Fighter


func before_each() -> void:
	trial = (load("res://scenes/trial.tscn") as PackedScene).instantiate()
	add_child_autofree(trial)
	await wait_until(func() -> bool: return trial.ready_to_play, 5.0)
	trial.set_process(false)
	hero = trial.hero


func _run(seconds: float, each: Callable = Callable()) -> void:
	var left: float = seconds
	while left > 0.00001:
		left -= STEP
		trial.auto_play = true
		trial.seconds = 0.001  # the bot rests
		trial.fought = 1.0
		trial._process(STEP)
		if each.is_valid():
			each.call()


func test_data_is_sound() -> void:
	StyleData.enemies()
	StyleData.encounters()
	assert_eq(StyleData.problems, PackedStringArray())


func test_waves_come_one_after_another() -> void:
	trial.start("bandits")
	assert_true(trial.foes.all(func(foe: Foe) -> bool: return foe.waiting and not foe.visible))
	_run(1.0)
	assert_eq(trial.tide, 1)
	assert_eq(trial.foes.filter(func(foe: Foe) -> bool: return foe.alive()).size(), 4)
	for foe: Foe in trial.foes:
		if foe.alive():
			foe.fall()
	_run(1.5)
	assert_eq(trial.tide, 2)
	for foe: Foe in trial.foes:
		if foe.alive():
			foe.fall()
	_run(1.5)
	assert_eq(trial.tide, 3, "won")
	assert_true(trial._banner.visible)


func test_the_same_plan_gives_the_same_enemies_and_grows_with_the_party() -> void:
	var waves: Array = [{"cutter": 4, "archer": 2}, {"brute": 1.0}]
	var one: Encounter = Encounter.plan(waves, 5, 1)
	var again: Encounter = Encounter.plan(waves, 5, 1)
	var four: Encounter = Encounter.plan(waves, 5, 4)
	assert_eq(one.foes.map(func(foe: Foe) -> Vector3: return foe.home), again.foes.map(func(foe: Foe) -> Vector3: return foe.home))
	assert_eq(one.foes.size(), 7)
	assert_eq(four.foes.size(), 16)
	assert_gt(four.foes[-1].most_health, one.foes[-1].most_health * 2.5)
	assert_gt(four.foes[-1].posture.most, one.foes[-1].posture.most * 2.0)
	for made: Encounter in [one, again, four]:
		for foe: Foe in made.foes:
			foe.free()


func test_only_a_few_strike_at_once() -> void:
	trial.start("bandits")
	hero.most_health = 100000.0
	hero.health = 100000.0
	var most: Array[int] = [0]
	var hits: Array[int] = [0]
	_run(14.0, func() -> void:
		var striking: int = trial.foes.filter(func(foe: Foe) -> bool: return foe.state == K.ATTACK).size()
		most[0] = maxi(most[0], striking)
		hits[0] += int(striking > 0))
	assert_lte(most[0], Encounter.TURNS)
	assert_gt(hits[0], 60, "but they do strike")
	assert_lt(hero.health, 100000.0)


func _duel(kind: String) -> Foe:
	trial.start({"keeper": "keeper", "brute": "tower"}[kind])
	_run(1.0)
	var foe: Foe = trial.foes.filter(func(one: Foe) -> bool: return one.about == StyleData.enemies()[kind])[0]
	for other: Foe in trial.foes:
		if other != foe:
			other.fall()
	foe.mind.rest = 99.0
	return foe


func test_what_is_crimson_does_not_stumble() -> void:
	var foe: Foe = _duel("brute")
	foe.position = hero.position + Vector3(0, 0, -2)  # from afar nobody stumbles
	var quake: Dictionary = StyleData.find_move("foe_brute.quake")
	hero.press("dodge", trial.now)
	hero.advance(STEP, trial.now, Vector3.UP)
	assert_eq(hero.receive(foe, quake, Vector3.BACK), "dodge")
	assert_gt(hero.kit.opening, 0.0, "but it can be answered")
	hero._safe = 0.0
	hero.rise()
	hero.press("dodge", trial.now)
	hero.advance(STEP, trial.now, Vector3.UP)
	assert_eq(hero.receive(foe, StyleData.find_move("foe_brute.split"), Vector3.BACK), "parry")
	assert_eq(Warnings.colour(quake), Warnings.CRIMSON)


func test_a_warning_shows_while_it_winds_up() -> void:
	var foe: Foe = _duel("brute")
	foe.position = hero.position + Vector3(0, 0, -4)
	foe.start("foe_brute.split", Vector3(0, 0, 1), 3.0)
	_run(0.3)
	assert_eq(trial.warnings.multimesh.visible_instance_count, 1)
	var there: Vector3 = trial.warnings.multimesh.get_instance_transform(0).origin
	assert_almost_eq(there.z, foe.position.z + 4.0, 0.8, "where the leap will end")
	_run(1.5)
	assert_eq(trial.warnings.multimesh.visible_instance_count, 0)


func test_small_hits_do_not_stop_an_elite() -> void:
	var foe: Foe = _duel("brute")
	foe.start("foe_brute.cut", Vector3(0, 0, 1), 0.0)
	assert_eq(foe.receive(hero, StyleData.find_move("tingyu.light1"), Vector3.BACK), "hit")
	assert_eq(foe.state, K.ATTACK)


func test_a_finisher_ends_a_phase_and_then_the_fight() -> void:
	var foe: Foe = _duel("keeper")
	foe.break_open()
	assert_eq(foe.receive(hero, StyleData.find_move("tingyu.finisher"), Vector3.BACK), "hit")
	assert_eq(foe.phase, 2)
	assert_almost_eq(foe.health, foe.most_health * 0.5, 1.0)
	assert_eq(foe.running_move()["name"], "天黑")
	assert_eq(foe.receive(hero, StyleData.find_move("tingyu.1"), Vector3.BACK), "dodge", "nothing touches it now")
	_run(2.0)
	foe.break_open()
	assert_eq(foe.receive(hero, StyleData.find_move("tingyu.finisher"), Vector3.BACK), "finish")
	_run(2.0)
	assert_eq(trial.tide, 2)


func test_the_raised_lamp_answers() -> void:
	var foe: Foe = _duel("keeper")
	foe.start("keeper.guard", Vector3(0, 0, 1), 0.0)
	_run(0.2)
	var before: float = foe.health
	assert_eq(HitResolver.settle(hero, foe, StyleData.find_move("tingyu.1"), Vector3.BACK, true)["result"], "parry")
	assert_eq(foe.health, before)
	assert_eq(hero.state, K.HURT)
	assert_eq(foe.running_move()["name"], "灯焰")


func test_the_hero_can_learn_to_answer_too() -> void:
	var foe: Foe = _duel("brute")
	foe.position = Vector3(0, 0, -1.8)
	hero.arm(0, "gudeng")
	hero.start("gudeng.1", Vector3(0, 0, -1), 0.0)
	_run(0.3)
	assert_eq(HitResolver.settle(foe, hero, StyleData.find_move("foe_brute.split"), Vector3.BACK, true)["result"], "parry")
	assert_eq(hero.running_move()["name"], "灯焰")
	assert_gt(foe.posture.value, 20.0)


func test_defeat_is_explained() -> void:
	var foe: Foe = _duel("keeper")
	hero.health = 1.0
	HitResolver.settle(foe, hero, StyleData.find_move("keeper.night"), Vector3.BACK, true)
	_run(2.0)
	assert_eq(trial.tide, -1)
	assert_string_contains(trial._advice(), "长夜独明")
	trial.start("keeper")
	assert_true(hero.alive())
	assert_eq(trial.foes.size(), 1)
