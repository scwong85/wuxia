extends GutTest

const AHEAD: Vector2 = Vector2(0, 1)
const ARC: Dictionary = {"type": "arc", "radius": 2.0, "degrees": 90}
const LINE: Dictionary = {"type": "capsule", "length": 3.0, "radius": 0.5}


func _hits(shape: Dictionary, target: Vector2, radius: float = 0.0) -> bool:
	return HitShapes.touches(shape, Vector2.ZERO, AHEAD, target, radius)


func test_arc_reaches_ahead_and_not_behind() -> void:
	assert_true(_hits(ARC, Vector2(0, 1.9)))
	assert_false(_hits(ARC, Vector2(0, 2.1)))
	assert_true(_hits(ARC, Vector2(0, 2.1), 0.2), "a wide target is reached earlier")
	assert_false(_hits(ARC, Vector2(0, -1)))


func test_arc_edges() -> void:
	assert_true(_hits(ARC, Vector2.from_angle(deg_to_rad(50))))
	assert_false(_hits(ARC, Vector2.from_angle(deg_to_rad(40))))
	assert_true(_hits(ARC, Vector2.from_angle(deg_to_rad(40)), 0.2), "its side reaches into the arc")
	assert_true(_hits(ARC, Vector2(0, -0.1), 0.4), "somebody standing on the attacker is always hit")


func test_capsule() -> void:
	assert_true(_hits(LINE, Vector2(0.4, 2.0)))
	assert_false(_hits(LINE, Vector2(0.6, 2.0)))
	assert_true(_hits(LINE, Vector2(0, 3.4)), "the round end counts")
	assert_false(_hits(LINE, Vector2(0, 3.6)))
	assert_false(_hits(LINE, Vector2(0, -0.6)))


func test_facing_turns_the_shape() -> void:
	assert_true(HitShapes.touches(LINE, Vector2(5, 5), Vector2(1, 0), Vector2(7.5, 5), 0.0))
	assert_false(HitShapes.touches(LINE, Vector2(5, 5), Vector2(1, 0), Vector2(5, 7.5), 0.0))


func test_circle_and_line() -> void:
	var circle: Dictionary = {"type": "circle", "radius": 1.0, "ahead": 1.5}
	assert_true(_hits(circle, Vector2(0, 2.4)))
	assert_false(_hits(circle, Vector2(0, 0.4)))
	assert_true(_hits({"type": "circle", "radius": 1.0}, Vector2(0, -0.9)), "without ahead it lies around the attacker")
	var line: Dictionary = {"type": "line", "length": 4.0, "width": 0.6}
	assert_true(_hits(line, Vector2(0.25, 3.9)))
	assert_false(_hits(line, Vector2(0.25, 4.1)))
	assert_false(_hits(line, Vector2(0.35, 2.0)))
	assert_true(_hits(line, Vector2(0.35, 2.0), 0.1))
