class_name HitShapes
## Hit checks on the ground plane (x, z), without physics or nodes.


## `shape` is the "shape" entry of a move. `facing` must be a unit vector.
static func touches(shape: Dictionary, from: Vector2, facing: Vector2, target: Vector2, target_radius: float) -> bool:
	match str(shape.get("type", "")):
		"arc":
			return in_arc(from, facing, float(shape["radius"]), float(shape["degrees"]), target, target_radius)
		"capsule":
			return in_capsule(from, facing, float(shape["length"]), float(shape["radius"]), target, target_radius)
	push_error("Unknown hit shape: %s" % shape)
	return false


static func in_arc(from: Vector2, facing: Vector2, radius: float, degrees: float, target: Vector2, target_radius: float) -> bool:
	var to_target: Vector2 = target - from
	var distance: float = to_target.length()
	if distance > radius + target_radius:
		return false
	if distance <= target_radius:
		return true
	# A wide target is touched even when only its side reaches into the arc.
	var margin: float = asin(minf(target_radius / distance, 1.0))
	return absf(facing.angle_to(to_target)) <= deg_to_rad(degrees) * 0.5 + margin


static func in_capsule(from: Vector2, facing: Vector2, length: float, radius: float, target: Vector2, target_radius: float) -> bool:
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(target, from, from + facing * length)
	return nearest.distance_to(target) <= radius + target_radius
