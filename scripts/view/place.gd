class_name Place
extends Node3D
## Everything one sees of a layout from data/places: ground, water, houses, plants. What it looks like and where one
## can walk come from the same numbers. A zone (see Zone) is built in tiles, of which only those in sight are drawn.

const SCENERY: PackedScene = preload("res://assets/scenery/scenery.glb")
const PROPS: PackedStringArray = ["Pine", "Lantern", "Banner", "Jar", "Boat", "StoneLamp", "Chest", "Bell", "Bamboo", "Rock", "Grass", "Crate", "Post", "Reed", "Rushes", "Scarecrow", "BlueHat", "Mule", "Driftwood", "Willow", "Lotus", "Window", "Ladder", "FiveCups", "Cat", "Niches", "Kite", "PaintedLotus", "Cane", "OldCane"]
const MADE: PackedStringArray = ["Crate", "Post", "Reed", "Rushes", "Scarecrow", "BlueHat", "Mule", "Driftwood", "Willow", "Lotus", "Window", "Ladder", "FiveCups", "Cat", "Niches", "Kite", "PaintedLotus", "Cane", "OldCane"]  ## with the brush, and not in scenery.glb

const SAND: Color = Color("b3a484")
const SAND_TOP: Color = Color("cfc3a3")
const BANK: Color = Color("8c9474")
const BANK_TOP: Color = Color("aeb588")
const LARGE: float = 60.0  ## half the length of a place that is built in tiles
const TILE: float = 20.0
const RIFT_FADES: Vector2 = Vector2(24.0, 52.0)
const PLAIN: Vector2i = Vector2i.ZERO

var terrain: Terrain
var things: Breakables
var _spots: Dictionary[String, Array] = {}
var _paints: Dictionary[Vector2i, Brushwork] = {}
var _in_tiles: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(layout: Dictionary) -> void:
	terrain = Terrain.from_layout(layout)
	_rng.seed = 11
	things = Breakables.new(terrain)
	add_child(things)
	_in_tiles = terrain.half.is_finite() and maxf(terrain.half.x, terrain.half.y) > LARGE
	var paint: Brushwork = _paint_at(Vector2.ZERO)
	var painted: ZonePaint = ZonePaint.new(layout, terrain) if layout.has("paint") else null
	Ink.lay_ground(painted.ground if painted != null else null, terrain.half, layout.get("green", false))
	if terrain.abyss:
		_plane(Vector2.ZERO, Vector2(200, 200), 0.0, "mist", -9.0)
		for one: Dictionary in terrain.floors:
			paint.frame(one["at"], one["turn"])
			paint.crag(one["half"], -0.02, 9.5, one["round"], Color("8f938d"), Color.TRANSPARENT)
			_plane(one["at"], (one["half"] as Vector2) * 2.0, one["turn"], "ground", 0.0, one["round"])
	elif layout.has("gorges"):
		_rifts(layout["gorges"], terrain.half + Vector2(40, 40))
	else:
		_plane(Vector2.ZERO, (terrain.half * 2.0 + Vector2(80, 80)).max(Vector2(200, 200)) if _in_tiles else Vector2(200, 200), 0.0, "ground")
	for one: Dictionary in terrain.waters:
		if one.get("gorge", false):
			continue
		_plane(one["at"], (one["half"] as Vector2) * 2.0, one["turn"], "water", 0.012)
	var plain: Array = layout.get("solids", [])
	for i: int in plain.size():
		_solid(_paint_at(terrain.solids[i]["at"]), str(plain[i]["kind"]), plain[i], terrain.solids[i])
	for spot: Array in layout.get("doors", []):
		_paint_at(Terrain.pair(spot)).frame(Terrain.pair(spot), 0.0)
		_paint_at(Terrain.pair(spot)).gate()
	for one: Dictionary in layout.get("props", []):
		_put(str(one["kind"]), Vector3(one["at"][0], float(one.get("height", 0.0)), one["at"][1]), deg_to_rad(float(one.get("turn", 0.0))), float(one.get("size", 1.0)))
	for one: Dictionary in layout.get("plants", []):
		_scatter(one)
	for tile: Vector2i in _paints:
		var built: MeshInstance3D = MeshInstance3D.new()
		built.mesh = _paints[tile].mesh()
		built.material_override = Ink.material("scenery")
		add_child(built)
	_paints.clear()
	_plant()


## Builds one thing more, see Terrain.add().
func add_solid(plain: Dictionary) -> void:
	var solid: Dictionary = lay(plain)["solid"]
	if terrain.picture != null:
		ZonePaint.stamp(terrain.picture, solid, terrain.half, ZonePaint.PATH)


## Something to stand on that may go again, see take_up(): {solid, built}.
func lay(plain: Dictionary) -> Dictionary:
	var paint: Brushwork = Brushwork.new()
	var solid: Dictionary = terrain.add(plain)
	_solid(paint, str(plain["kind"]), plain, solid)
	var built: MeshInstance3D = MeshInstance3D.new()
	built.mesh = paint.mesh()
	built.material_override = Ink.material("canes" if plain["kind"] == "canebridge" else "scenery")
	add_child(built)
	return {"solid": solid, "built": built}


func take_up(laid: Dictionary) -> void:
	terrain.remove(laid["solid"])
	(laid["built"] as Node3D).queue_free()


func _tile(at: Vector2) -> Vector2i:
	return Vector2i((at / TILE).floor()) if _in_tiles else PLAIN


func _paint_at(at: Vector2) -> Brushwork:
	var tile: Vector2i = _tile(at)
	if not _paints.has(tile):
		_paints[tile] = Brushwork.new()
	return _paints[tile]


func _solid(paint: Brushwork, kind: String, plain: Dictionary, solid: Dictionary) -> void:
	var half: Vector2 = solid["half"]
	paint.frame(solid["at"], solid["turn"], solid.get("lift", 0.0))
	solid = _on_the_ground(solid, plain)
	match kind:
		"level":
			_plane(solid["at"], half * 2.0, solid["turn"], "ground", solid["top"], solid["round"])
			paint.level(half, solid["top"], plain.get("stone", false))
		"stakes":
			paint.stakes(half, solid["top"])
		"house":
			paint.house(half, solid["top"], solid["ridge"], int(plain.get("storeys", 1)), Brushwork.GREEN_TILE if plain.get("green", false) else Brushwork.TILE)
		"terrace":
			paint.terrace(half, solid["top"])
		"arch":
			paint.arch(half, solid["top"])
		"stele":
			paint.stele(half, solid["top"])
		"shelf":
			paint.shelf(half, solid["top"], plain.get("drowned", false))
		"table":
			paint.table(half, solid["top"], str(plain.get("laid", "")))
		"rack":
			paint.rack(half, solid["top"])
		"tent":
			paint.tent(half, solid["top"])
		"knoll":
			paint.knoll(half.x, solid["top"])
		"mound":
			paint.brush_mound(half.x, solid["top"])
		"panel":
			paint.panel(half, solid["top"], plain.get("hull", false), plain.get("eaves", false))
		"sacks":
			paint.sacks(half, solid["top"])
		"tallies":
			paint.tallies(half, solid["top"])
		"column":
			paint.column(half.x, solid["top"])
		"canopy":
			paint.canopy(half, solid["top"], solid["ridge"])
		"ice":
			paint.ice(half, solid["top"])
		"hill":
			paint.hill(half, solid["top"])
		"hedge":
			paint.hedge(half, solid["top"], float(plain.get("foot", 0.0)))
		"bricks":
			paint.bricks(half, solid["top"])
		"kiln":
			paint.kiln(half.x, solid["top"])
		"wall":
			paint.wall(half, solid["top"], Brushwork.GREEN_TILE if plain.get("green", false) else Brushwork.TILE)
		"deck":
			paint.deck(half, solid["top"], solid["base"])
		"bridge":
			paint.bridge(half, solid["top"])
		"stonebridge":
			paint.stone_bridge(half, solid["top"])
		"canebridge":
			paint.cane_bridge(half, solid["top"])
		"tower":
			paint.tower(half, solid["top"])
		"rock":
			if plain.has("sand"):
				paint.boulder(half.x, solid["top"], SAND, SAND_TOP)
			elif plain.has("bank"):
				paint.boulder(half.x, solid["top"], BANK, BANK_TOP)
			elif _in_tiles:
				paint.boulder(half.x, solid["top"])
			else:
				paint.crag(half, solid["top"], 0.3, solid["round"])
		"pine":  # stands for its lower and upper pad; the trunk is no obstacle
			if plain.get("tree", true):
				_put("Pine", Vector3(solid["at"].x, 0, solid["at"].y), float(plain.get("turn", 0.0)), float(plain.get("scale", 1.0)))
		"willow":
			_put("Willow", Vector3(solid["at"].x, 0, solid["at"].y), float(plain.get("turn", 0.0)), float(plain.get("scale", 1.0)))
		"boat":
			_put("Boat", Vector3(solid["at"].x, 0, solid["at"].y), solid["turn"], float(plain.get("scale", 1.0)))
		"well":
			paint.well(half, solid["top"])
		"stump":
			paint.box(Vector3(-half.x, -0.4, -half.x), Vector3(half.x, solid["top"], half.x), Brushwork.WOOD, 1.0, Brushwork.PLANK)
			if plain.get("laid", false):
				paint.supper(half.x, solid["top"])


## The numbers of a solid as seen from the ground it stands on. "seen" is for one that nobody gets over although it looks lower.
static func _on_the_ground(solid: Dictionary, plain: Dictionary) -> Dictionary:
	var lift: float = solid.get("lift", 0.0)
	if lift == 0.0 and not plain.has("seen"):
		return solid
	var made: Dictionary = solid.duplicate()
	made["top"] = float(plain.get("seen", plain["top"]))
	made["base"] = float(plain.get("base", Terrain.NOTHING))
	if plain.has("ridge"):
		made["ridge"] = float(plain["ridge"])
	return made


## The ground with the gorges cut out of it, their walls, and mist at the bottom.
func _rifts(gorges: Array, half: Vector2) -> void:
	var holes: Array[PackedVector2Array] = []
	for one: Dictionary in gorges:
		var line: PackedVector2Array = []
		for p: Array in one["points"]:
			line.append(Terrain.pair(p))
		for made: PackedVector2Array in Geometry2D.offset_polyline(line, float(one["wide"]) * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
			for i: int in range(holes.size() - 1, -1, -1):
				var both: Array[PackedVector2Array] = Geometry2D.merge_polygons(holes[i], made)
				if both.size() == 1:
					made = both[0]
					holes.remove_at(i)
			holes.append(made)
	var land: Array[PackedVector2Array] = [PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])]
	for hole: PackedVector2Array in holes:
		var left: Array[PackedVector2Array] = []
		for part: PackedVector2Array in land:
			left.append_array(Geometry2D.clip_polygons(part, hole))
		land = left
	var walls: Brushwork = Brushwork.new()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: PackedVector2Array in land:
		var order: PackedInt32Array = Geometry2D.triangulate_polygon(part)
		for i: int in range(0, order.size(), 3):
			var a: Vector2 = part[order[i]]
			var b: Vector2 = part[order[i + 1]]
			var c: Vector2 = part[order[i + 2]]
			for p: Vector2 in ([a, b, c] if (b - a).cross(c - a) > 0.0 else [a, c, b]):
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(p.x, 0, p.y))
		for i: int in part.size():  # a wall wherever the edge is not that of the land
			var from: Vector2 = part[i]
			var to: Vector2 = part[(i + 1) % part.size()]
			if _is_rim(from, half) and _is_rim(to, half):
				continue
			var pieces: int = maxi(ceili(from.distance_to(to) / 10.0), 1)
			for j: int in pieces:
				var a: Vector2 = from.lerp(to, float(j) / pieces)
				var b: Vector2 = from.lerp(to, float(j + 1) / pieces)
				walls.rift_wall(a, b, part)
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = tool.commit()
	ground.material_override = Ink.material("ground")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = walls.mesh()
	rock.material_override = Ink.material("rift_wall")
	add_child(rock)
	Ink.material("rift_wall").set_shader_parameter("fade_distance", RIFT_FADES)
	_plane(Vector2.ZERO, half * 2.0, 0.0, "rift", -10.5)


static func _is_rim(p: Vector2, half: Vector2) -> bool:
	return absf(p.x) > half.x - 0.1 or absf(p.y) > half.y - 0.1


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
		if not terrain.levels.is_empty():
			at.y += terrain.relief(Vector2(at.x, at.z))
		_spots.get_or_add(kind, []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at))


## {"kind", "at", "size", "count"}: loose plants within a rectangle, never on something else. "spots" names each place instead, see Zone._grow_reeds().
func _scatter(one: Dictionary) -> void:
	if one.has("spots"):
		for at: Vector2 in one["spots"]:
			_put(str(one["kind"]), Vector3(at.x, 0, at.y), _rng.randf() * TAU, _rng.randf_range(0.84, 1.12))
		return
	var size: Vector2 = Terrain.pair(one["size"])
	if one.has("apart"):  # side by side, so that nothing is left bare
		var apart: float = one["apart"]
		for x: int in int(size.x / apart):
			for z: int in int(size.y / apart):
				var p: Vector2 = Terrain.pair(one["at"]) - size * 0.5 + (Vector2(x, z) + Vector2(_rng.randf_range(0.25, 0.75), _rng.randf_range(0.25, 0.75))) * apart
				if _is_bare(p):
					_put(str(one["kind"]), Vector3(p.x, 0, p.y), _rng.randf() * TAU, _rng.randf_range(0.84, 1.12))
		return
	var tight: bool = one.get("clump", false)
	for i: int in int(one["count"]):
		var p: Vector2 = Terrain.pair(one["at"]) + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * size
		if not _is_bare(p):
			continue
		for j: int in (_rng.randi_range(2, 5) if tight else 1):
			_put(str(one["kind"]), Vector3(p.x + _rng.randf_range(-1, 1) * j * 0.3, 0, p.y + _rng.randf_range(-1, 1) * j * 0.3), _rng.randf() * TAU, _rng.randf_range(0.7, 1.2))


func _is_bare(p: Vector2) -> bool:
	return terrain.surface(p) == (0.0 if terrain.levels.is_empty() else terrain.relief(p)) and not terrain.wet(p, 0.0)


func _plant() -> void:
	var source: Node = SCENERY.instantiate()
	for kind: String in _spots:
		if kind == "Grass" and Settings.low_detail():
			continue
		var mesh: Mesh = (source.find_child(kind) as MeshInstance3D).mesh if kind not in MADE else _built(kind)
		var tiles: Dictionary[Vector2i, Array] = {}
		for one: Transform3D in _spots[kind]:
			tiles.get_or_add(_tile(Vector2(one.origin.x, one.origin.z)), []).append(one)
		for tile: Vector2i in tiles:
			var many: MultiMesh = MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mesh
			many.instance_count = tiles[tile].size()
			for i: int in many.instance_count:
				many.set_instance_transform(i, tiles[tile][i])
			var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = Ink.material("reeds" if kind == "Rushes" else "canes" if kind in ["Cane", "OldCane"] else "scenery")
			if kind == "Cane":
				node.set_instance_shader_parameter("wind", 1.0)
			add_child(node)
			if StyleData.breakables().has(kind):
				# Or it would be measured again after every cut.
				many.custom_aabb = AABB(Vector3(tile.x - 0.25, -0.6, tile.y - 0.25) * Vector3(TILE, 1, TILE), Vector3(TILE * 1.5, 14, TILE * 1.5)) if _in_tiles else Debris.FAR
				things.add(kind, many, tiles[tile], _spots[kind].size())
	source.free()


static func _built(kind: String) -> Mesh:
	var paint: Brushwork = Brushwork.new()
	if kind == "Post":  # with a name tag on a nail
		paint.box(Vector3(-0.08, 0, -0.08), Vector3(0.08, 1.25, 0.08), Brushwork.WOOD)
		paint.box(Vector3(-0.13, 0.72, 0.09), Vector3(0.13, 1.1, 0.13), Brushwork.WALL)
		return paint.mesh()
	if kind == "Reed":
		paint.reeds()
		return paint.mesh()
	if kind == "Scarecrow":
		paint.scarecrow(Color("86776a"), Brushwork.RUSH)
		return paint.mesh()
	if kind == "BlueHat":
		paint.scarecrow(Color("9c5a48"), Color("3f6f9a"))
		return paint.mesh()
	if kind == "Mule":
		paint.mule()
		return paint.mesh()
	if kind == "Rushes":
		paint.rushes()
		return paint.mesh()
	if kind == "Willow":
		paint.willow()
		return paint.mesh()
	if kind == "Lotus":
		paint.lotus()
		return paint.mesh()
	if kind == "Cane":
		paint.cane()
		return paint.mesh()
	if kind == "OldCane":
		paint.old_cane()
		return paint.mesh()
	if kind == "Window":
		paint.window()
		return paint.mesh()
	if kind == "Niches":
		paint.niches()
		return paint.mesh()
	if kind == "Kite":
		paint.kite()
		return paint.mesh()
	if kind == "PaintedLotus":
		paint.painted_lotus()
		return paint.mesh()
	if kind == "Cat":
		paint.cat()
		return paint.mesh()
	if kind == "FiveCups":  # on a table; all of them are full
		for i: int in 5:
			var at: Vector3 = Vector3(-0.9 + 0.45 * i, 0.0, 0.1 if i % 2 == 0 else -0.06)
			paint._cone(at, 0.06, at + Vector3(0, 0.1, 0), 0.085, Color("dfe3da"), 8)
			paint._cone(at + Vector3(0, 0.085, 0), 0.07, at + Vector3(0, 0.105, 0), 0.07, Color("8a6a3a"), 8)
		return paint.mesh()
	if kind == "Ladder":
		paint.ladder()
		return paint.mesh()
	if kind == "Driftwood":
		paint.driftwood()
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


## The cloth of a shadow play between two poles, see shaders/shadow_cloth.gdshader.
static func shadow_cloth() -> Node3D:
	var made: Node3D = Node3D.new()
	var paint: Brushwork = Brushwork.new()
	for x: float in [-3.25, 3.15]:
		paint.box(Vector3(x, 0, -0.05), Vector3(x + 0.1, 3.0, 0.05), Brushwork.WOOD)
	paint.box(Vector3(-3.4, 2.9, -0.04), Vector3(3.4, 2.98, 0.04), Brushwork.WOOD)
	var poles: MeshInstance3D = MeshInstance3D.new()
	poles.mesh = paint.mesh()
	poles.material_override = Ink.material("scenery")
	made.add_child(poles)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = Vector2(6.2, 2.7)
	sheet.center_offset = Vector3(0, 1.35, 0)
	sheet.subdivide_width = 24
	sheet.subdivide_depth = 10
	var cloth: MeshInstance3D = MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = sheet
	cloth.material_override = Ink.material("shadow_cloth")
	cloth.position.y = 0.2
	made.add_child(cloth)
	return made


static func single(kind: String) -> MeshInstance3D:
	var source: Node = SCENERY.instantiate()
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = (source.find_child(kind) as MeshInstance3D).mesh if kind not in MADE else _built(kind)
	made.material_override = Ink.material("scenery")
	source.free()
	return made
