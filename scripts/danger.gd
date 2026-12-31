class_name Danger
extends MultiMeshInstance3D
## Places on the ground where something is about to come down that no enemy strikes by hand: arrows, logs. Painted as in Warnings.

const MOST: int = 16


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
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 60, 800))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Each: {"at", "wide": radius in metres, "share": 0 to 1 until it comes down}; with "inner" everything between that and the edge.
func show_all(places: Array[Dictionary]) -> void:
	var count: int = mini(places.size(), MOST)
	for i: int in count:
		var one: Dictionary = places[i]
		var wide: float = one["wide"]
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), (one["at"] as Vector3) + Vector3(0, 0.06, 0)))
		multimesh.set_instance_custom_data(i, Color(2.0, float(one.get("inner", 0.0)) / wide, one["share"], 0.98 + roundf(wide * 10.0)))
		multimesh.set_instance_color(i, Warnings.CRIMSON)
	multimesh.visible_instance_count = count
