extends GutTest
## 变招: every one of them works, changes something, and is neither useless nor far too strong.

var ground: ProvingGround


func before_each() -> void:
	ground = add_child_autofree(ProvingGround.new())


## The first move of a style, as it is at the top, that this way changes.
func _move_for(style: Dictionary, place: int, pick: int) -> String:
	for id: String in ProvingGround.used(style, Build.TOP):
		var picks: Array[int] = [-1, -1, -1]
		picks[place] = pick
		if not Ways.for_move(style, picks, Build.TOP, id).is_empty():
			return id
	return ""


func test_all_of_them() -> void:
	var names: Array = []
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		assert_eq(style["ways"].size(), 3, id)
		for place: int in 3:
			for pick: int in 2:
				var way: Dictionary = Ways.pair(style, place)[pick]
				var move: String = _move_for(style, place, pick)
				names.append(way["name"])
				if move == "":
					fail_test("%s of %s changes nothing" % [way["name"], id])
					continue
				var picks: Array[int] = [-1, -1, -1]
				var plain: Dictionary = ground.measure(id, "", Build.TOP, move)
				picks[place] = pick
				var made: Dictionary = ground.measure(id, "", Build.TOP, move, picks)
				var share: float = made["damage"] / plain["damage"]
				if OS.has_environment("SHOW_WAYS"):
					print("WAY %-9s %d%s %-14s x%.2f  posture x%.2f" % [id, place + 1, "ab"[pick], way["name"], share, made["posture"] / maxf(plain["posture"], 1.0)])
				assert_between(share, 0.84, 1.75, "%s of %s" % [way["name"], id])
	assert_eq(names.size(), 180)
	for one: String in names:
		assert_eq(names.count(one), 1, "%s stands once" % one)
	assert_eq(StyleData.problems, PackedStringArray())


func test_a_longer_hold_is_longer() -> void:
	for one: Array in [["tingsong", "tingsong.counter"], ["qiansi", "qiansi.counter"]]:
		var hero: Fighter = ground.hero
		hero.take_up([one[0]])
		var build: Build = Build.new()
		build.style_tiers[one[0]] = 3
		build.ways[one[0]] = [-1, 0, -1]
		hero.learn(build, 1.0)
		var power: Power = Power.new()
		power.hold = Power.Hold.THREAD
		power.hold_ms = 700.0
		hero.way_art.hit_landing(ground.targets[0], power, one[1])
		assert_eq(power.hold_ms, 1300.0, one[0])
		assert_eq(power.hold, Power.Hold.THREAD, "as the style holds")


func test_a_way_needs_its_breakthrough() -> void:
	var build: Build = Build.new()
	build.ways["tingyu"] = [0, 0, 0]
	var style: Dictionary = StyleData.load_style("tingyu")
	assert_eq(build.way_for(style, "tingyu.2"), {})
	build.style_tiers["tingyu"] = 1
	assert_eq(build.way_for(style, "tingyu.2")["name"], "密雨")
	assert_eq(build.way_for(style, "tingyu.light1"), {}, "that is the second one")
	assert_eq(Ways.part(style, "tingyu.counter"), "answer")


func test_what_goes_on_after_an_ultimate_ends() -> void:
	var plain: Dictionary = ground.measure("tingyu", "", 3, "tingyu.storm2")
	var after: Dictionary = ground.measure("tingyu", "", 3, "tingyu.storm2", [-1, -1, 1] as Array[int])
	assert_gt(after["seconds"], plain["seconds"] + 1.0)
	assert_false(ground.hero.way_art.going())


func test_a_wounded_or_lone_enemy() -> void:
	var hero: Fighter = ground.hero
	hero.learn(Build.new())
	hero.build.style_tiers["gudeng"] = 1
	hero.build.ways["gudeng"] = [0, -1, -1]
	hero.arm(0, "gudeng")
	var target: Fighter = ground.targets[0]
	var power: Power = Power.new()
	hero.way_art.hit_landing(target, power, "gudeng.2")
	assert_almost_eq(power.damage, 1.15, 0.001)
	target.health = target.most_health * 0.2
	power = Power.new()
	hero.way_art.hit_landing(target, power, "gudeng.2")
	assert_almost_eq(power.damage, 1.5, 0.001)


func test_every_way_of_an_inner_art_changes_its_rule() -> void:
	for id: String in StyleData.inners():
		var build: Build = Build.new()
		build.inner = id
		build.inner_tier = 1
		build.inner_way = 0
		var early: Dictionary = build.rule()
		build.inner_way = -1
		assert_eq(build.rule(), early, "not before the second breakthrough")
		for tier: int in [2, 3]:
			build.inner_tier = tier
			build.inner_way = -1
			var plain: Dictionary = build.rule()
			for pick: int in 2:
				build.inner_way = pick
				assert_ne(build.rule(), plain, "%s %d" % [id, pick])


func test_friends_see_the_same_shapes() -> void:
	var build: Build = Build.new()
	build.style_tiers["pozhen"] = 2
	build.ways["pozhen"] = [-1, 1, -1] as Array
	var there: Build = Build.from_wire(build.to_wire())
	var style: Dictionary = StyleData.load_style("pozhen")
	var move: Dictionary = there.tune(style["moves"]["pozhen.counter"], "pozhen", "strong", there.way_for(style, "pozhen.counter"))
	assert_eq(move["shape"]["type"], "circle")
	assert_eq(Build.from_wire({"ways": {"pozhen": ["x", 9], 4: []}}).ways, {"pozhen": [-1, 1, -1]} as Dictionary[String, Array])
