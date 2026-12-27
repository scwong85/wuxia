extends GutTest
## 顿悟: what comes on the road changes how any style behaves, and is gone at the end.

const STEP: float = 1.0 / 60.0

var ground: ProvingGround
var hero: Fighter
var near: Dummy
var other: Dummy


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())
	hero = ground.hero
	near = ground.targets[0]
	other = ground.targets[1]
	for one: Dummy in ground.targets:
		one.most_health = 5000.0
		one.health = 5000.0
	ground.targets[2].position = Vector3(40, 0, 0)


func _learn(ids: Array) -> void:
	var build: Build = Build.new()
	build.epiphanies = Epiphanies.tidy(ids)
	hero.learn(build)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		ground.now += STEP
		hero.advance(STEP, ground.now, Vector3.UP)
		for target: Dummy in ground.targets:
			target.advance(STEP, ground.now, Vector3.UP)


## What a move does to both targets, one before the hero and one behind.
func _strike(move: String) -> Vector2:
	near.rise()
	other.rise()
	near.health = 5000.0
	other.health = 5000.0
	hero.position = Vector3.ZERO
	near.position = Vector3(0, 0, 1.4)
	other.position = Vector3(0, 0, -1.4)
	hero.start(move, Vector3(0, 0, 1), 0.0)
	_run(1.4)
	return Vector2(5000.0 - near.health, 5000.0 - other.health)


func test_the_data_is_sound() -> void:
	assert_gt(StyleData.epiphanies().size(), 8)
	assert_eq(StyleData.problems, PackedStringArray())
	var wrong: Dictionary = {"x": {"name": "x", "english": "x", "about": "x", "part": "nowhere", "flies": true, "needs": "y"}}
	assert_eq(DataCheck.epiphanies("f", wrong).size(), 3)


func test_every_style_changes() -> void:
	for style: String in ["tingyu", "saoye", "cangfeng"]:
		hero.arm(0, style)
		var light: String = Kit.chain(hero.style(), 0)[0]
		_learn([])
		var plain: Vector2 = _strike(light)
		_learn(["chain"])
		assert_gt(_strike(light).x, plain.x * 1.2, style + ": another blow follows")
		_learn(["whirl"])
		assert_gt(_strike(light).y, 0.0, style + ": reaches behind")


func test_it_joins_the_chosen_way() -> void:
	var style: Dictionary = StyleData.load_style("tingyu")
	var way: Dictionary = {"name": "x", "part": "basic", "damage": 1.2, "again": {"count": 1.0, "share": 0.3}, "moves": ["light1"]}
	var made: Dictionary = Epiphanies.on_top(way, ["chain", "whirl"], style, "basic")
	assert_almost_eq(float(made["damage"]), 1.2 * 0.85, 0.001)
	assert_eq(float(made["again"]["count"]), 2.0)
	assert_true(made["around"])
	assert_eq(way["damage"], 1.2, "the way itself stays")
	assert_eq(Epiphanies.on_top(way, ["spill"], style, "basic"), way, "another part")


func test_a_dash_a_swap_and_a_landing_strike() -> void:
	for id: String in ["trail", "draw_new", "meteor"]:
		var moment: String = Epiphanies.about(id)["part"]
		near.health = 5000.0
		near.position = Vector3(0, 0, 1.0)
		hero.position = Vector3.ZERO
		_learn([])
		hero.way_art.moment(moment)
		assert_eq(near.health, 5000.0)
		_learn([id])
		hero.way_art.moment(moment)
		assert_lt(near.health, 5000.0, id)


func test_a_dash_strikes_each_of_them_once() -> void:
	_learn(["trail"])
	near.position = Vector3(0, 0, 1.5)
	other.position = Vector3(30, 0, 0)
	var hits: Array[int] = [0]
	var count: Callable = func(_hit: Dictionary) -> void: hits[0] += 1
	Events.hit_landed.connect(count)
	hero.face(Vector3(0, 0, 1))
	hero.press("dodge", ground.now)
	_run(0.8)
	Events.hit_landed.disconnect(count)
	assert_eq(hits[0], 1)


func test_the_strong_attack_borrows_from_the_other_weapon() -> void:
	hero.arm(1, "hanyue")
	var other_strong: String = Kit.strong(hero.styles[1], 0)[0]
	var seen: Array[String] = []
	for ids: Array in [[], ["borrow"]]:
		_learn(ids)
		seen.clear()
		hero.kit = Kit.new()
		near.position = hero.position + Vector3(0, 0, 1.4)
		hero.press("strong", ground.now)
		for i: int in 200:
			_run(STEP)
			if hero.form != null and not seen.has(hero.form.id):
				seen.append(hero.form.id)
		assert_eq(seen.has(other_strong), not ids.is_empty(), str(seen))


func test_what_is_offered() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var sword: Array[Dictionary] = [StyleData.load_style("tingyu"), StyleData.load_style("caiyun")]
	for i: int in 60:
		var three: Array[String] = Epiphanies.offer(rng, [], sword)
		assert_eq(three.size(), 3)
		assert_eq(Array(three.map(func(id: String) -> String: return Epiphanies.about(id)["part"])).reduce(func(all: Dictionary, one: String) -> Dictionary:
			all[one] = true
			return all, {}).size(), 3, "for three parts")
		assert_false(three.has("chain2"), "needs the first")
		assert_false(three.has("scatter"), "no hidden weapons")
	assert_true(Epiphanies.can_come("chain2", ["chain"], sword))
	assert_false(Epiphanies.can_come("chain", ["chain"], sword), "once")
	var everything: PackedStringArray = PackedStringArray(StyleData.epiphanies().keys())
	assert_eq(Epiphanies.offer(rng, everything, sword).size(), 0)


func test_friends_get_only_what_exists() -> void:
	var build: Build = Build.new()
	build.epiphanies = ["chain", "whirl"]
	assert_eq(Build.from_wire(build.to_wire()).epiphanies, build.epiphanies)
	assert_eq(Epiphanies.tidy(["chain", "nonsense", 4, null]), PackedStringArray(["chain"]))
	assert_eq(Epiphanies.tidy("chain"), PackedStringArray())
