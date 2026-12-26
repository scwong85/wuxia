class_name Grove
extends Node3D
## The place the proof is set in: bare paper, bamboo, rocks and grass.

const SCENERY: PackedScene = preload("res://assets/scenery/scenery.glb")


func _init() -> void:
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(160, 160)
	ground.mesh = plane
	ground.material_override = Ink.material("ground")
	add_child(ground)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var bamboo: Array[Transform3D] = []
	for i: int in 26:
		var turn: float = i * TAU / 26.0 + rng.randf_range(-0.1, 0.1)
		var clump: Vector3 = Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(12.0, 24.0)
		if clump.z > 5.0 and absf(clump.x) < 9.0:
			continue  # never between the camera and the fight
		for j: int in rng.randi_range(3, 6):
			bamboo.append(_place(rng, clump + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)), 0.7, 1.15))
	var rocks: Array[Transform3D] = []
	for i: int in 16:
		var turn: float = rng.randf() * TAU
		rocks.append(_place(rng, Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(9.0, 20.0), 0.5, 1.7))
	var grass: Array[Transform3D] = []
	for i: int in 150:
		grass.append(_place(rng, Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-22, 16)), 0.7, 1.4))
	var source: Node = SCENERY.instantiate()
	_plant(source, "Bamboo", bamboo)
	_plant(source, "Rock", rocks)
	_plant(source, "Grass", grass)
	source.free()


func _place(rng: RandomNumberGenerator, at: Vector3, small: float, large: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(small, large)), at)


func _plant(source: Node, kind: String, places: Array[Transform3D]) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (source.find_child(kind) as MeshInstance3D).mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = kind
	node.multimesh = many
	node.material_override = Ink.material("ink")
	add_child(node)
