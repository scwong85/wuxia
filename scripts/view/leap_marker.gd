class_name LeapMarker
extends Node3D
## Shows where the next leap will end: a ring at the landing place and dots along the way. Drawn over everything.

const DOTS: int = 9

var _ring: MeshInstance3D = MeshInstance3D.new()
var _dots: MultiMeshInstance3D = MultiMeshInstance3D.new()


func _ready() -> void:
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2(1.5, 1.5)
	_ring.mesh = flat
	_ring.material_override = Ink.material("leap_ring")
	Ink.material("leap_ring").render_priority = 90
	add_child(_ring)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	ball.radial_segments = 8
	ball.rings = 4
	many.mesh = ball
	many.instance_count = DOTS
	_dots.multimesh = many
	_dots.material_override = Ink.material("leap_dot")
	Ink.material("leap_dot").render_priority = 90
	_dots.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	add_child(_dots)
	visible = false


func show_it(from: Vector3, to: Vector3, now: float) -> void:
	visible = to != Vector3.INF
	if not visible:
		return
	_ring.position = to + Vector3(0, 0.06, 0)
	_ring.rotation.y = now * 1.4
	var way: Leap = Fighter.land.bound(from, to)
	for i: int in DOTS:
		var at: Vector3 = way.at(way.seconds * (i + 1.0) / (DOTS + 1.0)) + Vector3(0, 0.3, 0)
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))


func hide_it() -> void:
	visible = false
