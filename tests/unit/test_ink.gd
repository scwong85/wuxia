extends GutTest
## What the strokes, traces and falling things of the styles are made of.


func test_every_way_of_the_brush_goes_somewhere() -> void:
	var ways: PackedStringArray = BrushPath.NAMES.duplicate()
	for i: int in 8:
		ways.append("yong%d" % (i + 1))
	for way: String in ways:
		assert_true(BrushPath.known(way), way)
		var gone: float = 0.0
		var last: Vector3 = BrushPath.at(way, 0.0, 2.0)
		for i: int in 20:
			var now: Vector3 = BrushPath.at(way, (i + 1) / 20.0, 2.0)
			assert_true(now.is_finite(), way)
			gone += now.distance_to(last)
			last = now
		assert_gt(gone, 0.3, way + " is long enough to be seen")
	assert_false(BrushPath.known("yong9"))
	assert_false(BrushPath.known("spiral"))


func test_every_hand_makes_a_stroke() -> void:
	for form: String in RibbonPath.FORMS:
		var path: RibbonPath = RibbonPath.new()
		path.width = 0.5
		path.thrust = true
		path.form = form
		for i: int in 30:
			path.add(Vector3(i * 0.1, 1, sin(i * 0.2) * 0.3), Vector3(i * 0.1 - 0.3, 1, 0), i * 0.01)
		path.build(Vector3(0, 0.7, 0.7))
		var widest: float = 0.0
		for i: int in path.tips.size():
			assert_true(path.outer[i].is_finite() and path.inner[i].is_finite(), form)
			widest = maxf(widest, path.outer[i].distance_to(path.inner[i]))
		assert_between(widest, 0.15, 1.6, form)


func test_ink_still_falls_after_half_an_hour_in_one_place() -> void:
	# The web renderer keeps these numbers as half floats. Below 32 they are good to a 60th of a second.
	var pool: InkPool = InkPool.new(QuadMesh.new(), 4, "rain")
	add_child_autofree(pool)
	var old: int = pool.put(Transform3D.IDENTITY, Color(0.0, 1, 0, 0), Color.WHITE)
	for second: int in 1800:
		pool.tick(float(second))
		var born: float = pool.multimesh.get_instance_custom_data(pool.put(Transform3D.IDENTITY, Color(float(second), 1, 0, 0), Color.WHITE)).r
		if born < -0.01 or born > 32.0:
			fail_test("born at %f after %d seconds" % [born, second])
			return
	assert_eq(old, 0)
	assert_eq(pool.next(), 1801 % 4)


func test_each_style_has_a_paint_of_its_own() -> void:
	var seen: Dictionary[String, String] = {}
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		assert_true(style.has("paint"), id)
		var hand: String = str(style.get("paint")) + str(style.get("brush"))
		assert_false(seen.has(hand), "%s paints like %s" % [id, seen.get(hand, "")])
		seen[hand] = id


func test_no_two_styles_share_an_ultimate() -> void:
	var owner: Dictionary = {}
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		for one: Dictionary in style["arts"]["ultimate"]["moves"]:
			var clip: String = style["moves"][one["move"]]["clip"]
			assert_eq(owner.get_or_add(clip, id), id, "%s belongs to one style" % clip)
	assert_eq(owner.values().size(), 30)


func test_every_choice_and_every_mastery_has_a_picture() -> void:
	const PAINTS: Array[String] = ["again", "splash", "around", "linger", "count", "pierce", "wide"]
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		var paint: Dictionary = style["paint"]
		assert_true(["trace", "falls", "hit"].any(func(what: String) -> bool: return paint.has(what)), id + " leaves something at the second mastery")
		if id != "saoye":  # its picture are the leaves and the dragons
			assert_true(paint.has("second"), id + " has a second motif")
			assert_true(paint.has("full") or paint.has("creature"), id + " has a whole picture")
		for pair: Array in style["ways"]:
			for way: Dictionary in pair:
				assert_true(way.has("show") or PAINTS.any(func(what: String) -> bool: return way.has(what)) or way.has("reach"), "%s: %s can be seen" % [id, way["name"]])
		assert_true(ResourceLoader.exists("res://assets/sounds/style_%s.wav" % id), id + " has a voice")


func test_upright_pictures_come_and_go() -> void:
	var stands: InkStands = add_child_autofree(InkStands.new())
	var who: Node3D = Node3D.new()
	add_child(who)
	for what: String in InkStands.PICTURES:
		stands.stand(what, "rise", Vector3.ZERO, 1.0, 1.0, 0.5, Color.WHITE, 1.0)
	stands.circle("wave", who, 2.0, 0.0, 1.0, 1.0, 1.0, 0.5, Color.WHITE, 1.0, 0.0)
	stands.fly("boulder", Vector3.ZERO, Vector3(3, 0, 0), 1.0, 1.0, 0.2, Color.WHITE, 1.0, 0.0)
	assert_eq(stands._moving.size(), 2)
	stands.tick(1.2)
	who.free()  # an enemy may be gone before its picture
	stands.tick(1.25)
	stands.tick(3.0)
	assert_true(stands._moving.is_empty())


func test_creatures_fly_a_whole_way() -> void:
	for kind: String in Creatures.KINDS:
		for i: int in int(Creatures.KINDS[kind]["count"]):
			var last: Vector3 = Creatures._way(kind, i, 0.0)
			for k: int in 40:
				var now: Vector3 = Creatures._way(kind, i, (k + 1) / 40.0)
				assert_true(now.is_finite())
				assert_lt(now.distance_to(last), 1.6, kind + " never jumps")
				last = now
