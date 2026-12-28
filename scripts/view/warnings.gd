class_name Warnings
extends MultiMeshInstance3D
## Paints on the ground where enemies are about to strike. It is drawn after everything else, so no friend's 绝招 hides it.
## Amber can be parried. Crimson cannot: dodge it or get out.

const MOST: int = 24
const AMBER: Color = Color(0.86, 0.46, 0.06)
const CRIMSON: Color = Color(0.80, 0.05, 0.16)


func _init() -> void:
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = flat
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = Ink.material("warning")
	Ink.material("warning").render_priority = 100
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 60, 800))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func colour(move: Dictionary) -> Color:
	return CRIMSON if move.get("unparryable", false) else AMBER


func show_all(foes: Array[Foe]) -> void:
	var count: int = 0
	for foe: Foe in foes:
		if not foe.alive() or not foe.winding_up():
			continue
		var move: Dictionary = foe.form.move
		var shape: Dictionary = move["shape"]
		var from: float = foe.form.windows[0]["from"]
		# The blow lands where the dash will have brought it.
		var ahead: float = foe.form.dash_between(foe.form.ms, from)
		var size: float = 1.0
		var kind: Color = Color(2, 0, foe.form.ms / from, smoothstep(0.0, 120.0, foe.form.ms))
		match str(shape["type"]):
			"arc":
				size = shape["radius"]
				kind.r = 0.0
				kind.g = deg_to_rad(float(shape["degrees"])) * 0.5
			"line":
				size = shape["length"]
				kind.r = 1.0
				kind.g = float(shape["width"]) * 0.5 / size
			"capsule":
				size = shape["length"] + shape["radius"]
				kind.r = 1.0
				kind.g = float(shape["radius"]) / size
			"throw":
				size = shape["range"] if int(shape["count"]) == 1 else minf(shape["range"], 5.0)
				kind.r = 1.0 if int(shape["count"]) == 1 else 0.0
				kind.g = 0.2 / size if kind.r > 0.5 else deg_to_rad(float(shape["spread"])) * 0.5
			"circle":
				size = shape["radius"]
				kind.g = float(shape.get("inner", 0.0)) / size
				ahead += float(shape.get("ahead", 0.0))
		if move.get("through", false):
			# It strikes all along the way.
			size += ahead
			ahead = 0.0
		kind.a = minf(kind.a, 0.99) + roundf(size * 10.0)
		var facing: Vector3 = foe.heading()
		var at: Vector3 = foe.position + facing * ahead + Vector3(0, 0.05, 0)
		multimesh.set_instance_transform(count, Transform3D(Basis(Vector3(facing.z, 0, -facing.x), Vector3.UP, facing).scaled_local(Vector3.ONE * size), at))
		multimesh.set_instance_custom_data(count, kind)
		multimesh.set_instance_color(count, colour(move))
		count += 1
		if count == MOST:
			break
	multimesh.visible_instance_count = count
