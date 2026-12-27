extends GutTest
## The six buttons: waits, tiers, the strong attack that goes on by itself, and the perfect dash.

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
	hero.arm(1, "saoye")
	_level(0)


func _level(tier: int) -> void:
	for id: String in StyleData.player_styles():
		hero.build.style_tiers[id] = tier
	hero.learn(hero.build)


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


func test_one_press_plays_every_stage() -> void:
	_level(3)
	dummy.position = Vector3(30, 0, 0)
	_press("strong")
	var seen: PackedStringArray = []
	for i: int in 240:
		if hero.form != null and (seen.is_empty() or seen[-1] != hero.form.id):
			seen.append(hero.form.id)
		if i == 20:
			hero.press("light", arena.now)
		_run(STEP)
	assert_eq(seen, PackedStringArray(["tingyu.2", "tingyu.4", "tingyu.1"]), "and an attack pressed too early does not cut it short")


func test_a_dash_cuts_the_strong_attack_short() -> void:
	_level(3)
	_press("strong")
	_run(0.4)
	assert_false(hero._goes_on.is_empty())
	hero.press("dodge", arena.now)
	_run(0.15)
	assert_eq(hero.state, K.DODGE)
	_run(1.0)
	assert_null(hero.form, "nothing follows")


func test_mastery_of_a_style_and_of_an_inner_art_are_two_things() -> void:
	arena.practice.change("hantan", 3)
	assert_eq(hero.tier(), 0)
	arena.practice.train("tingyu", 2)
	assert_eq(hero.build.inner_tier, 3)
	assert_eq(hero.tier(), 2)
	arena.practice.change("chiyao", 1)
	assert_eq(hero.tier(), 2)


func test_equipment_speaks_of_the_buttons() -> void:
	hero.build.extra["strong.damage"] = 0.5
	hero.build.extra["wait"] = -0.2
	hero.learn(hero.build)
	assert_almost_eq(hero.kit.whole(hero.style(), "strong"), 5.6, 0.001)
	_press("strong")
	assert_almost_eq(hero.power().damage, 1.5 * StyleData.might("tingyu"), 0.001)
	_run(2.0)
	_press("light")
	assert_almost_eq(hero.power().damage, StyleData.might("tingyu"), 0.001)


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


func test_every_style_has_its_own_arts_at_every_tier() -> void:
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		for tier: int in 4:
			assert_false(Kit.news(style, tier).is_empty(), "%s brings something at %d" % [id, tier])
			assert_eq(Kit.chain(style, tier).size(), 3 if tier < 2 else 4)
			assert_eq(Kit.strong(style, tier, "dash").size(), int(tier > 0))
			assert_eq(Kit.strong(style, tier, "counter").size(), 1)
		assert_gt(Kit.strong(style, 3).size(), Kit.strong(style, 2).size())
		assert_gt(Kit.strong(style, 2).size(), Kit.strong(style, 0).size())
		var last: Array = range(4).map(func(tier: int) -> String: return Kit.ultimate(style, tier))
		for one: String in last:
			assert_eq(last.count(one), 1, "each tier has its own ultimate")


func test_holding_the_attack_goes_on_with_the_chain() -> void:
	var begun: Array[String] = []
	hero.acted.connect(func(_kind: String, id: String, _dash: float) -> void: begun.append(id))
	arena.auto_play = false
	Settings.touch_light = true
	arena.act("light")
	var hold: Callable = func(seconds: float) -> void:
		for i: int in roundi(seconds / STEP):
			arena._keep_striking(STEP)
			_run(STEP)
	hold.call(2.5)
	assert_gt(begun.size(), 3, "one press, many blows")
	assert_eq(Array(begun).slice(0, 3), Kit.chain(hero.style(), 0).slice(0, 3), "in the order of the chain")
	hero.press("dodge", arena.now)
	hold.call(0.5)
	assert_has(begun, "", "a dash goes first")
	Settings.touch_light = false
	hold.call(1.5)
	var many: int = begun.size()
	hold.call(1.0)
	assert_eq(begun.size(), many, "letting go ends it")


func test_a_short_press_is_one_blow() -> void:
	var begun: Array[String] = []
	hero.acted.connect(func(_kind: String, id: String, _dash: float) -> void: begun.append(id))
	arena.auto_play = false
	Settings.touch_light = true
	arena.act("light")
	for i: int in 8:
		arena._keep_striking(STEP)
		_run(STEP)
	Settings.touch_light = false
	for i: int in 90:
		arena._keep_striking(STEP)
		_run(STEP)
	assert_eq(begun.size(), 1)
