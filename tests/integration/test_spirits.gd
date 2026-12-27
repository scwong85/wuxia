extends GutTest
## The twin dragons, tried in the training ground.

const STEP: float = 1.0 / 60.0

var arena: Arena
var hero: Fighter
var hits: Dictionary[Fighter, int] = {}


func before_each() -> void:
	hits.clear()
	arena = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_until(func() -> bool: return arena.ready_to_play, 5.0)
	arena.set_process(false)
	hero = arena.hero
	Events.hit_landed.connect(_count)


func after_each() -> void:
	Events.hit_landed.disconnect(_count)


func _count(hit: Dictionary) -> void:
	hits[hit["target"]] = hits.get(hit["target"], 0) + 1


func _run(seconds: float, moving: Vector3 = Vector3.ZERO) -> void:
	for i: int in roundi(seconds / STEP):
		arena.now += STEP
		hero.advance(STEP, arena.now, Vector3.UP)
		for one: Dummy in arena.dummies:
			one.advance(STEP, arena.now, Vector3.UP)
			one.position += moving * STEP
		arena.missiles.tick(STEP, arena.now, Vector3.UP)


func _let_loose() -> void:
	arena.try_dragons(true)
	hero.press("form_5", arena.now)
	_run(0.05)


func test_both_dragons_hit_everybody_once_and_then_leave() -> void:
	_let_loose()
	assert_eq(hero.running_move()["name"], "双龙出海")
	_run(3.0)
	for one: Dummy in arena.dummies:
		assert_eq(hits.get(one, 0), 2, "one hit from each dragon")
	_run(3.0)
	assert_false(arena.missiles.spirits.busy(), "they are ink again")


func test_nobody_outruns_them() -> void:
	_let_loose()
	_run(3.5, Vector3(3.0, 0, 2.0))
	for one: Dummy in arena.dummies:
		assert_eq(hits.get(one, 0), 2)


func test_they_leave_an_empty_field_too() -> void:
	arena.clear_foes()
	arena.dummies.clear()
	_let_loose()
	_run(1.0)
	assert_true(arena.missiles.spirits.busy())
	_run(3.0)
	assert_false(arena.missiles.spirits.busy())


func test_a_friends_dragons_are_only_shown() -> void:
	var ally: Ally = Ally.new(2)
	arena.shared.allies[2] = ally
	arena.welcome(ally)
	ally.take_up(PackedStringArray(["saoye"]))
	ally.start("saoye.dragons", Vector3(0, 0, 1), 0.0)
	for i: int in 60:
		arena.now += STEP
		ally.advance(STEP, arena.now, Vector3.UP)
		arena.missiles.tick(STEP, arena.now, Vector3.UP)
	assert_true(arena.missiles.spirits.busy(), "they fly here as well")
	_run(4.0)
	assert_eq(hits.size(), 0, "their own game says what they hit")
	arena.shared.allies.erase(2)


func test_the_staff_is_itself_again_outside() -> void:
	arena.try_dragons(true)
	arena.try_dragons(false)
	assert_eq(StyleData.load_style("saoye")["forms"][4], "saoye.5")
