extends GutTest

const VIEW: Vector3 = Vector3(0, 0.7, 0.7)


func test_a_cut_lies_between_tip_and_grip() -> void:
	var path: RibbonPath = RibbonPath.new()
	path.width = 0.5
	for i: int in 30:
		var out: Vector3 = Vector3(cos(i * 0.1), 0, sin(i * 0.1))
		path.add(out * 1.5, out * 0.5, i * 0.01)
	path.build(VIEW)
	for i: int in path.tips.size():
		assert_between(path.inner[i].length(), 0.95, 1.5)
		assert_between(path.outer[i].length(), 1.45, 1.51)


func test_a_thrust_keeps_its_width_and_its_side() -> void:
	var path: RibbonPath = RibbonPath.new()
	path.width = 0.4
	path.thrust = true
	for i: int in 30:
		path.add(Vector3(i * 0.1 + 1.0, 1, 0), Vector3(i * 0.1, 1, 0), i * 0.01)
	path.build(VIEW)
	var widest: float = 0.0
	for i: int in 30:
		var across: Vector3 = path.outer[i] - path.inner[i]
		widest = maxf(widest, across.length())
		assert_gt(across.dot(path.outer[15] - path.inner[15]), 0.0, "point %d must not flip over" % i)
	assert_almost_eq(widest, 0.4, 0.03)


func test_a_resting_blade_adds_nothing() -> void:
	var path: RibbonPath = RibbonPath.new()
	assert_true(path.add(Vector3.ONE, Vector3.ZERO, 0.0))
	assert_false(path.add(Vector3.ONE, Vector3.ZERO, 0.1))
	path.build(VIEW)
	assert_eq(path.outer.size(), 1)
	assert_true(path.outer[0].is_finite())
