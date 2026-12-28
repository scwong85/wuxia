class_name Place
extends Node3D
## Everything one sees of a layout from data/places: ground, water, houses, plants. What it looks like and where one
## can walk come from the same numbers.

const SCENERY: PackedScene = preload("res://assets/scenery/scenery.glb")
const PROPS: PackedStringArray = ["Pine", "Lantern", "Banner", "Jar", "Boat", "StoneLamp", "Chest", "Bell", "Bamboo", "Rock", "Grass", "Crate", "Post"]

var terrain: Terrain
var things: Breakables
var _spots: Dictionary[String, Array] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(layout: Dictionary) -> void:
	terrain = Terrain.from_layout(layout)
	_rng.seed = 11
	things = Breakables.new(terrain)
	add_child(things)
	var paint: Brushwork = Brushwork.new()
	if terrain.abyss:
		_plane(Vector2.ZERO, Vector2(200, 200), 0.0, "mist", -9.0)
		for one: Dictionary in terrain.floors:
			paint.frame(one["at"], one["turn"])
			paint.crag(one["half"], -0.02, 9.5, one["round"], Color("8f938d"), Color.TRANSPARENT)
			_plane(one["at"], (one["half"] as Vector2) * 2.0, one["turn"], "ground", 0.0, one["round"])
	else:
		_plane(Vector2.ZERO, Vector2(200, 200), 0.0, "ground")
	for one: Dictionary in terrain.waters:
		_plane(one["at"], (one["half"] as Vector2) * 2.0, one["turn"], "water", 0.012)
	var plain: Array = layout.get("solids", [])
	for i: int in plain.size():
		_solid(paint, str(plain[i]["kind"]), plain[i], terrain.solids[i])
	for spot: Array in layout.get("doors", []):
		paint.frame(Terrain.pair(spot), 0.0)
		paint.gate()
	for one: Dictionary in layout.get("props", []):
		_put(str(one["kind"]), Vector3(one["at"][0], float(one.get("height", 0.0)), one["at"][1]), deg_to_rad(float(one.get("turn", 0.0))), float(one.get("size", 1.0)))
	for one: Dictionary in layout.get("plants", []):
		_scatter(one)
	var built: MeshInstance3D = MeshInstance3D.new()
	built.mesh = paint.mesh()
	built.material_override = Ink.material("scenery")
	add_child(built)
	_plant()


func _solid(paint: Brushwork, kind: String, plain: Dictionary, solid: Dictionary) -> void:
	var half: Vector2 = solid["half"]
	paint.frame(solid["at"], solid["turn"])
	match kind:
		"house":
			paint.house(half, solid["top"], solid["ridge"], int(plain.get("storeys", 1)))
		"wall":
			paint.wall(half, solid["top"])
		"deck":
			paint.deck(half, solid["top"], solid["base"])
		"bridge":
			paint.bridge(half, solid["top"])
		"tower":
			paint.tower(half, solid["top"])
		"rock":
			paint.crag(half, solid["top"], 0.3, solid["round"])
		"pine":  # stands for its lower and upper pad; the trunk is no obstacle
			if plain.get("tree", true):
				_put("Pine", Vector3(solid["at"].x, 0, solid["at"].y), float(plain.get("turn", 0.0)), float(plain.get("scale", 1.0)))
		"boat":
			_put("Boat", Vector3(solid["at"].x, 0, solid["at"].y), solid["turn"], 1.0)
		"well":
			paint.well(half, solid["top"])
		"stump":
			paint.box(Vector3(-half.x, -0.4, -half.x), Vector3(half.x, solid["top"], half.x), Brushwork.WOOD, 1.0, Brushwork.PLANK)


func _plane(at: Vector2, size: Vector2, turn: float, kind: String, height: float = 0.0, round_one: bool = false) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	if round_one:
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = size.x * 0.5
		disc.bottom_radius = size.x * 0.5
		disc.height = 0.01
		disc.radial_segments = 14
		node.mesh = disc
	else:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2.ONE
		node.mesh = plane
		node.scale = Vector3(size.x, 1, size.y)
	node.basis = Basis(Vector3.UP, turn) * node.basis
	node.position = Vector3(at.x, height, at.y)
	node.material_override = Ink.material(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _put(kind: String, at: Vector3, turn: float, size: float) -> void:
	if PROPS.has(kind):
		_spots.get_or_add(kind, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at))


## {"kind", "at", "size", "count"}: loose plants within a rectangle, never on something else.
func _scatter(one: Dictionary) -> void:
	var size: Vector2 = Terrain.pair(one["size"])
	var tight: bool = one.get("clump", false)
	for i: int in int(one["count"]):
		var p: Vector2 = Terrain.pair(one["at"]) + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * size
		if terrain.surface(p) != 0.0 or terrain.wet(p, 0.0):
			continue
		for j: int in (_rng.randi_range(2, 5) if tight else 1):
			_put(str(one["kind"]), Vector3(p.x + _rng.randf_range(-1, 1) * j * 0.3, 0, p.y + _rng.randf_range(-1, 1) * j * 0.3), _rng.randf() * TAU, _rng.randf_range(0.7, 1.2))


func _plant() -> void:
	var source: Node = SCENERY.instantiate()
	for kind: String in _spots:
		if kind == "Grass" and Settings.low_detail():
			continue
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = (source.find_child(kind) as MeshInstance3D).mesh if kind not in ["Crate", "Post"] else _built(kind)
		many.instance_count = _spots[kind].size()
		for i: int in many.instance_count:
			many.set_instance_transform(i, _spots[kind][i])
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Ink.material("scenery")
		add_child(node)
		if StyleData.breakables().has(kind):
			many.custom_aabb = Debris.FAR  # or it would be measured again after every cut
			things.add(kind, many, _spots[kind])
	source.free()


static func _built(kind: String) -> Mesh:
	var paint: Brushwork = Brushwork.new()
	if kind == "Post":  # with a name tag on a nail
		paint.box(Vector3(-0.08, 0, -0.08), Vector3(0.08, 1.25, 0.08), Brushwork.WOOD)
		paint.box(Vector3(-0.13, 0.72, 0.09), Vector3(0.13, 1.1, 0.13), Brushwork.WALL)
		return paint.mesh()
	# Built a little higher and set down, because boxes that stand on the ground get no underside.
	paint.frame(Vector2.ZERO, 0.0, -1.0)
	paint.box(Vector3(-0.4, 1.05, -0.4), Vector3(0.4, 1.75, 0.4), Brushwork.PLANK)
	for x: float in [-0.43, 0.33]:
		for z: float in [-0.43, 0.33]:
			paint.box(Vector3(x, 1.0, z), Vector3(x + 0.1, 1.8, z + 0.1), Brushwork.WOOD)
	return paint.mesh()


## One prop by itself, for something that comes and goes.
## A board for notices, between two posts under a small roof.
static func notices() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.95, 0, -0.06), Vector3(-0.8, 2.0, 0.08), Brushwork.WOOD)
	paint.box(Vector3(0.8, 0, -0.06), Vector3(0.95, 2.0, 0.08), Brushwork.WOOD)
	paint.box(Vector3(-0.8, 0.8, -0.03), Vector3(0.8, 1.8, 0.05), Brushwork.PLANK)
	paint.box(Vector3(-1.15, 2.0, -0.28), Vector3(1.15, 2.12, 0.3), Brushwork.TILE)
	for one: Array in [[-0.62, 1.05, 0.4, 0.55], [-0.1, 0.95, 0.36, 0.7], [0.36, 1.12, 0.34, 0.5]]:
		paint.box(Vector3(one[0], one[1], 0.05), Vector3(one[0] + one[2], one[1] + one[3], 0.07), Brushwork.WALL, 0.4)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = Ink.material("scenery")
	return made


static func single(kind: String) -> MeshInstance3D:
	var source: Node = SCENERY.instantiate()
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = (source.find_child(kind) as MeshInstance3D).mesh if kind not in ["Crate", "Post"] else _built(kind)
	made.material_override = Ink.material("scenery")
	source.free()
	return made
