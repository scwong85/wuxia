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
