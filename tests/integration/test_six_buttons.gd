extends GutTest
## The battle with six buttons, on trial in the training ground.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var arena: Arena
var hero: Fighter
var dummy: Dummy


func before_each() -> void:
	arena = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_until(func() -> bool: return arena.ready_to_play, 5.0)
	arena.set_process(false)
	hero = arena.hero
	dummy = arena.dummies[0]
	for other: Dummy in arena.dummies.slice(1):
		other.position = Vector3(50, 0, 50)
		hero.foes.erase(other)
	dummy.position = Vector3(0, 0, 1.5)
	hero.aim = Vector3(0, 0, 1)
	hero.face(hero.aim)
	arena.try_six(true)
	_level(0)


func _level(tier: int) -> void:
	arena.practice.change("", tier)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		arena.now += STEP
		dummy.advance(STEP, arena.now, Vector3.UP)
		hero.advance(STEP, arena.now, Vector3.UP)
		arena.missiles.tick(STEP, arena.now, Vector3.UP)


func _press(action: String) -> String:
	hero.press(action, arena.now)
	_run(0.04)
	return hero.form.id if hero.form != null else ""


func test_strong_waits_and_hits_shorten_the_wait() -> void:
	assert_eq(_press("strong"), "tingyu.2")
	_run(1.0)
	var left: float = hero.kit.wait(hero.style(), "strong")
	assert_between(left, 3.0, 6.0)
	assert_eq(_press("strong"), "", "not ready yet")
	dummy.position = hero.position + Vector3(0, 0, 1.4)
	_press("light")
	_run(0.3)
	assert_lt(hero.kit.wait(hero.style(), "strong"), left - 0.34 - Kit.HIT_BACK["strong"] + 0.02)
	_run(6.0)
	assert_eq(_press("strong"), "tingyu.2")


func test_a_higher_level_changes_the_moves() -> void:
	hero.kit.free = true
	var last: PackedStringArray = []
	for tier: int in 4:
		_level(tier)
		last.append(_press("ultimate"))
		_run(3.0)
	assert_eq(last, PackedStringArray(["tingyu.5", "tingyu.5b", "tingyu.storm", "tingyu.storm2"]))
	_level(0)
	_press("dodge")
	_run(0.2)
	assert_eq(_press("strong"), "tingyu.2", "no art after a dash at first")
	_run(2.0)
	_level(1)
	_press("dodge")
	_run(0.2)
	assert_eq(_press("strong"), "tingyu.3")


func test_the_strong_attack_goes_on_while_held() -> void:
	_level(2)
	hero.strong_held = true
	assert_eq(_press("strong"), "tingyu.2")
	_run(0.45)
	assert_eq(hero.form.id, "tingyu.4")
	hero.strong_held = false
	_run(8.0)
	assert_eq(_press("strong"), "tingyu.2")
	_run(0.45)
	assert_true(hero.form == null or hero.form.id == "tingyu.2", "a tap does not")


func test_a_dash_in_the_last_moment_opens_the_enemy() -> void:
	hero.kit.spend(hero.style(), "strong")
	dummy.begin("dummy_sabre.%s" % str(dummy.style()["chain"][0]).get_slice(".", 1), hero.position - dummy.position)
	var blow: float = float(dummy.form.windows[0]["from"])
	while dummy.form.ms < blow - 100.0:
		_run(STEP)
	hero.wish = Vector3(0, 0, -1)
	hero.press("dodge", arena.now)
	_run(0.2)
	assert_eq(arena.counts["parries"], 1)
	assert_eq(hero.health, hero.most_health)
	assert_eq(dummy.state, K.HURT, "it stumbles")
	assert_gt(dummy.posture.value, 20.0)
	assert_eq(hero.kit.wait(hero.style(), "strong"), 0.0, "ready at once")
	hero.wish = Vector3.ZERO
	assert_eq(_press("strong"), "tingyu.counter")
	_run(0.3)
	assert_lt(dummy.health, dummy.most_health, "the answer leaps back at it and lands")


func test_an_early_dash_is_only_a_dash() -> void:
	dummy.begin(dummy.style()["chain"][0], hero.position - dummy.position)
	var blow: float = float(dummy.form.windows[0]["from"])
	while dummy.form.ms < blow - 300.0:
		_run(STEP)
	hero.wish = Vector3(0, 0, -1)
	hero.press("dodge", arena.now)
	_run(0.6)
	assert_eq(arena.counts["parries"], 0)
	assert_eq(hero.kit.opening, 0.0)


func test_dashes_keep_apart() -> void:
	_press("dodge")
	_run(0.35)
	assert_ne(hero.state, K.DODGE)
	_press("dodge")
	assert_ne(hero.state, K.DODGE)
	_run(0.2)
	_press("dodge")
	assert_eq(hero.state, K.DODGE)


func test_each_weapon_has_its_own_waits() -> void:
	_press("strong")
	_run(1.0)
	_press("swap")
	assert_eq(hero.kit.wait(hero.style(), "strong"), 0.0)
	assert_eq(_press("strong"), "saoye.1")


func test_every_style_can_be_tried() -> void:
	hero.kit.free = true
	for tier: int in 4:
		_level(tier)
		for id: String in StyleData.player_styles():
			var style: Dictionary = StyleData.load_style(id)
			for move: String in Kit.chain(style, tier) + [Kit.strong(style, tier, "plain"), Kit.strong(style, tier, "counter"), Kit.ultimate(style, tier)]:
				assert_has(style["moves"], move, id)


func test_the_old_way_is_untouched() -> void:
	arena.try_six(false)
	assert_false(Settings.six)
	assert_null(hero.kit)
	hero.arm(0, "tingyu")
	hero.slot = 0
	assert_eq(_press("form_3"), "tingyu.3")
	_run(2.0)
	hero.press("parry", arena.now)
	_run(0.03)
	assert_eq(hero.state, K.PARRY)
