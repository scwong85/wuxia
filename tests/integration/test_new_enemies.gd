extends GutTest
## The animals and the eight people of the road: each loads, fights, and can be hurt, held, broken and felled; and what only it can do.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0
const ANIMALS: PackedStringArray = ["wolf", "boar", "snake", "leopard", "tiger", "bear", "heron"]
const PEOPLE: PackedStringArray = ["shieldman", "crossbowman", "drummer", "raider", "healer", "hammerer", "fanlady", "giant"]

var trial: Trial
var hero: Fighter


func before_each() -> void:
	StyleData.problems.clear()
	trial = (load("res://scenes/trial.tscn") as PackedScene).instantiate()
	add_child_autofree(trial)
	await wait_until(func() -> bool: return trial.ready_to_play, 5.0)
	trial.set_process(false)
	hero = trial.hero


func after_each() -> void:
	StyleData.encounters().erase("made_up")


## Starts a fight with these and returns them.
func _meet(who: Dictionary) -> Array[Foe]:
	StyleData.encounters()["made_up"] = {"name": "", "english": "", "waves": [who]}
	trial.start("made_up")
	hero.most_health = 100000.0
	hero.health = 100000.0
	_run(0.9)
	return trial.foes


func _run(seconds: float, each: Callable = Callable()) -> void:
	for i: int in roundi(seconds / STEP):
		trial.auto_play = true
		trial.seconds = 0.001  # the bot rests
		trial.fought = 1.0
		trial._process(STEP)
		if each.is_valid():
			each.call()


## It does nothing by itself any more.
func _calm(foe: Foe) -> void:
	foe.mind.forget()
	foe.mind.rest = 1000.0
	foe._leave()
	foe._rest()
	foe._safe = 0.0
	foe.health = foe.most_health
	foe.posture.value = 0.0


func _blow(more: Dictionary = {}) -> Dictionary:
	var move: Dictionary = StyleData.find_move("tingyu.1").duplicate(true)
	move.erase("heavy")
	move.merge(more, true)
	return move


func test_the_data_is_sound() -> void:
	StyleData.enemies()
	StyleData.encounters()
	for kind: String in ANIMALS + PEOPLE:
		StyleData.load_style(StyleData.enemies()[kind]["style"])
		assert_between((StyleData.load_style(StyleData.enemies()[kind]["style"])["moves"] as Dictionary).size(), 2 if kind == "drummer" else 3, 6, kind)
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = {"boar": StyleData.enemies()["boar"].duplicate(true), "healer": StyleData.enemies()["healer"].duplicate(true)}
	wrong["boar"]["crashes"] = "foe_boar.nothing"
	wrong["boar"]["drops"] = {"moonstone": 1.0}
	wrong["healer"]["mends"]["move"] = "foe_gourd.nothing"
	assert_eq(DataCheck.foes("f", wrong).size(), 3)


func test_every_one_of_them_fights() -> void:
	for kind: String in ANIMALS + PEOPLE:
		var foe: Foe = _meet({kind: 1.0})[0]
		var seen: Dictionary = {}
		_run(14.0, func() -> void:
			if foe.form != null:
				seen[foe.form.id] = true)
		for more: int in 31:  # who throws can miss for a while by chance: once in 75 fights for longer than 14 s
			if hero.health < 100000.0:
				break
			_run(1.0)
		assert_gt(seen.size(), 0, "%s strikes" % kind)
		assert_lt(hero.health, 100000.0, "%s hurts" % kind)
		assert_true(foe.position.is_finite())


func test_every_one_can_be_hurt_held_broken_and_felled() -> void:
	for kind: String in ANIMALS + PEOPLE:
		var foe: Foe = _meet({kind: 1.0})[0]
		_calm(foe)
		var from_behind: Vector3 = foe.facing()
		hero.position = foe.position - from_behind * 1.5
		assert_eq(foe.receive(hero, _blow(), from_behind), "hit", kind)
		assert_lt(foe.health, foe.most_health, kind)
		assert_gt(foe.flash, 0.0, kind)
		_calm(foe)
		var power: Power = Power.new()
		power.hold = Power.Hold.AIR
		power.hold_ms = 2000.0
		foe.receive(hero, _blow(), from_behind, power)
		assert_eq(foe.state, K.HELD, "%s is lifted" % kind)
		_run(0.3)
		assert_gt(foe.skeleton.position.y, 0.2, "%s hangs in the air" % kind)
		_calm(foe)
		foe.be_held(Power.Hold.FROST, 500.0)
		_run(0.1)
		assert_gt(foe._glazed, 0.5, "%s is iced over" % kind)
		_calm(foe)
		foe.break_open()
		assert_eq(foe.state, K.BROKEN, kind)
		assert_eq(foe.player.current_animation, "broken", kind)
		assert_eq(foe.receive(hero, _blow({"finisher": true}), from_behind), "finish", kind)
		assert_false(foe.alive(), kind)
		_run(2.5)
		assert_false(foe.visible, "%s is gone" % kind)


func test_an_animal_is_as_long_as_it_looks() -> void:
	var tiger: Foe = _meet({"tiger": 1.0})[0]
	_calm(tiger)
	tiger.position = Vector3.ZERO
	tiger.face(Vector3(0, 0, 1))
	assert_true(tiger.beast)
	assert_almost_eq(tiger.near(Vector2(0, 5)).y, 0.85 * tiger.scale.z, 0.01)
	assert_almost_eq(tiger.near(Vector2(3, 0)).x, 0.0, 0.01)
	hero.position = Vector3(0, 0, 2.6)
	hero.face(Vector3(0, 0, -1))
	var reach: Dictionary = {"move": _blow({"shape": {"type": "capsule", "length": 1.4, "radius": 0.2}}), "touched": {}, "index": 0}
	HitResolver.resolve(hero, reach, [tiger])
	assert_eq(reach["touched"].size(), 1, "its head is there")
	tiger.face(Vector3(1, 0, 0))
	reach["touched"] = {}
	HitResolver.resolve(hero, reach, [tiger])
	assert_eq(reach["touched"].size(), 0, "and now it is not")


func test_only_animals_turn_slowly_to_the_eye() -> void:
	var wolf: Foe = _meet({"wolf": 1.0})[0]
	_calm(wolf)
	wolf.face(Vector3(0, 0, 1))
	for i: int in 120:  # without its mind, which turns it all the time
		wolf.tick(STEP)
	assert_almost_eq(wolf.skeleton.rotation.y, 0.0, 0.01)
	var way: Vector3 = wolf.facing().rotated(Vector3.UP, 1.5)
	wolf.face(way)
	assert_almost_eq(wolf.facing().dot(way), 1.0, 0.01, "the rules see it at once")
	assert_gt(absf(wolf.skeleton.rotation.y), 1.0)


func test_a_boar_runs_into_a_wall() -> void:
	var boar: Foe = _meet({"boar": 1.0})[0]
	_calm(boar)
	var before: Terrain = Fighter.land
	Fighter.land = Terrain.from_layout({"half": [20.0, 20.0], "start": [0.0, 0.0], "solids": [{"kind": "wall", "at": [0.0, 6.0], "size": [8.0, 1.0], "top": 3.0}]})
	boar.position = Vector3.ZERO
	hero.position = Vector3(0, 0, 12.0)
	boar.start("foe_boar.charge", Vector3(0, 0, 1), 10.5)
	var seen: Array[bool] = [false]
	for i: int in 120:
		boar.advance(STEP, i * STEP, Vector3.UP)
		seen[0] = seen[0] or boar.state == K.HURT and boar._hurt_ms > 1500.0 or boar.state == K.BROKEN
	assert_true(seen[0], "it is dazed")
	assert_lt(boar.position.z, 5.6)
	Fighter.land = before


func test_a_shield_holds_off_the_front_until_it_is_knocked_aside() -> void:
	var man: Foe = _meet({"shieldman": 1.0})[0]
	_calm(man)
	man.position = Vector3.ZERO
	var strike: Callable = func(at: Vector3, more: Dictionary = {}) -> float:
		_calm(man)
		man.face(Vector3(0, 0, 1))
		hero.position = at
		HitResolver.settle(hero, man, _blow(more), -at.normalized(), true)
		return man.most_health - man.health
	var front: float = strike.call(Vector3(0, 0, 1.4))
	assert_eq(man.state, K.FREE, "it does not even stagger")
	var back: float = strike.call(Vector3(0, 0, -1.4))
	assert_lt(front, back * 0.35)
	assert_gt(strike.call(Vector3(0, 0, 1.4), {"heavy": true}), back * 0.8)
	assert_almost_eq(strike.call(Vector3(0, 0, 1.4)) as float, back, 0.5, "the shield is down for a while")


func test_a_drum_gives_heart_until_the_drummer_falls() -> void:
	var foes: Array[Foe] = _meet({"drummer": 1.0, "cutter": 2.0})
	var drummer: Foe = foes.filter(func(foe: Foe) -> bool: return foe.about["body"] == "Drummer")[0]
	var friend: Foe = foes.filter(func(foe: Foe) -> bool: return foe.about["body"] == "Bandit")[0]
	for foe: Foe in foes:
		_calm(foe)
	assert_eq(friend.vigour(), 1.0)
	drummer.start("foe_drum.beat", drummer.facing(), 0.0)
	_run(1.2)
	assert_gt(friend.vigour(), 1.2)
	drummer.fall()
	_run(0.1)
	assert_eq(friend.vigour(), 1.0)


func test_granny_mends_only_who_is_hurt() -> void:
	var foes: Array[Foe] = _meet({"healer": 1.0, "cutter": 1.0})
	var granny: Foe = foes.filter(func(foe: Foe) -> bool: return foe.about["body"] == "Healer")[0]
	var friend: Foe = foes.filter(func(foe: Foe) -> bool: return foe.about["body"] == "Bandit")[0]
	for foe: Foe in foes:
		_calm(foe)
	assert_null(granny.worst_hurt())
	assert_false(granny.mind._fits(granny.about["attacks"][0]))
	friend.health = friend.most_health * 0.3
	assert_eq(granny.worst_hurt(), friend)
	assert_true(granny.mind._fits(granny.about["attacks"][0]))
	granny.start("foe_gourd.pour", granny.facing(), 0.0)
	_run(1.3)
	assert_gt(friend.health, friend.most_health * 0.6)


func test_poison_goes_on_biting() -> void:
	var snake: Foe = _meet({"snake": 1.0})[0]
	_calm(snake)
	snake.start("foe_snake.strike", snake.facing(), 0.0)
	assert_gt(snake.power().venom, 0.0)
	hero.receive(snake, snake.running_move(), Vector3(0, 0, 1), snake.power())
	var after: float = hero.health
	_calm(snake)
	_run(1.0)
	assert_lt(hero.health, after - 1.0)


func test_close_to_the_hammer_is_safe_from_its_ring() -> void:
	var shape: Dictionary = StyleData.find_move("foe_meteor.ring")["shape"]
	assert_false(HitShapes.touches(shape, Vector2.ZERO, Vector2(0, 1), Vector2(0, 1.0), 0.4))
	assert_true(HitShapes.touches(shape, Vector2.ZERO, Vector2(0, 1), Vector2(0, 2.6), 0.4))


func test_the_iron_fan_answers() -> void:
	var lady: Foe = _meet({"fanlady": 1.0})[0]
	_calm(lady)
	hero.position = lady.position + lady.facing() * 1.6
	lady.start("foe_ironfan.veil", lady.facing(), 0.0)
	_run(0.4)
	assert_eq(lady.receive(hero, _blow(), -lady.facing()), "parry")
	assert_eq(lady.form.id, "foe_ironfan.gale")


func test_wolves_take_turns_and_look_for_the_back() -> void:
	var foes: Array[Foe] = _meet({"wolf": 3.0})
	for foe: Foe in foes:
		_calm(foe)
	foes[0].mind._pass_on()
	assert_eq(foes.filter(func(foe: Foe) -> bool: return foe.mind.rest < 1.0).size(), 1, "one is called")
	for foe: Foe in foes:
		foe.mind.rest = 1000.0
		foe.position = hero.position + hero.facing().rotated(Vector3.UP, 0.5 + 0.4 * foes.find(foe)) * 4.4
	var way: Vector3 = hero.facing()
	_run(6.0, func() -> void: hero.face(way))
	var behind: int = foes.filter(func(foe: Foe) -> bool: return (foe.position - hero.position).normalized().dot(way) < -0.3).size()
	assert_gt(behind, 1)


func test_animals_leave_their_skin_and_no_iron() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var bear: Dictionary = StyleData.enemies()["bear"]
	assert_eq(Craft.drops(rng, "elite", bear["drops"]), PackedStringArray(["hide", "hide", "hide"]))
	assert_false(Craft.drops(rng, "elite").has("hide"))


func test_dungeons_send_packs_and_great_animals_alone() -> void:
	for id: String in ["bamboo", "cliff"]:
		var dungeon: Dictionary = StyleData.dungeons()[id]
		var packs: int = 0
		var lone: int = 0
		for run_seed: int in 200:
			for wave: Dictionary in RunPlan.waves(run_seed, 1, dungeon, "horde", 1):
				packs += int(wave in dungeon["packs"])
				for kind: String in RunPlan.MOST:
					assert_lt(wave.get(kind, 0), RunPlan.MOST[kind] + 1)
			var last: Dictionary = RunPlan.waves(run_seed, 3, dungeon, "elite", 1)[-1]
			if dungeon["lone"].any(func(kind: String) -> bool: return last.has(kind)):
				lone += 1
				assert_eq(last.size(), 1)
		assert_between(packs, 50, 150)
		assert_gt(lone, 10)
