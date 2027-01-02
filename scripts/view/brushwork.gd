class_name Brushwork
extends RefCounted
## Builds houses, walls, bridges and cliffs as one mesh, painted for shaders/scenery.gdshader: the vertex colour is
## the pigment, UV.y the width of the outline. The sizes come from the same numbers that Terrain walks on.

const INK: Color = Color("38353a")
const DARK: Color = Color("6a6661")
const TILE: Color = Color("77797b")
const WALL: Color = Color("e6dfcf")
const WOOD: Color = Color("8a6c52")
const RED: Color = Color("9d5a44")
const PLANK: Color = Color("b59a74")
const STONE: Color = Color("aaaea6")
const STONE_TOP: Color = Color("c4c3b2")
const REED: Color = Color("c9ad6e")
const REED_GREEN: Color = Color("93a05f")
const REED_EAR: Color = Color("8a6348")
const RUSH: Color = Color("e6d9b8")
const RUSH_FOOT: Color = Color("a8916a")
const RUSH_TIP: Color = Color("fbf7ec")
const RUSH_PLUME: Color = Color("e9dec6")
const CANE: Color = Color("8a9c62")
const CANE_TOP: Color = Color("a3b06a")
const CANE_LEAF: Color = Color("7f9a58")
const CANE_OLD: Color = Color("b3a45c")
const DRY_GRASS: Color = Color("e6dcc0")
const DRIFT: Color = Color("a8967c")
const MOSS: Color = Color("8d9871")
const GREEN_TILE: Color = Color("5e8a76")  ## the eaves of 青檐
const CLOTH: Color = Color("cfc2a4")
const EARTH: Color = Color("a08b68")
const TEA_GRASS: Color = Color("b3b987")
const TEA: Color = Color("5f7d4e")
const CLAY: Color = Color("b0715a")
const SPINES: Array[Color] = [Color("4f6a73"), Color("8a5a44"), Color("d8cdb0"), Color("6f7f5c"), Color("b89a63"), Color("5b5560")]

var _tool: SurfaceTool = SurfaceTool.new()
var _frame: Transform3D = Transform3D.IDENTITY
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rng.seed = 5


func mesh() -> Mesh:
	return _tool.commit()


## Everything after this is placed at `at` (x, z), turned by `turn` radians.
func frame(at: Vector2, turn: float, height: float = 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, height, at.y))


func _face(points: PackedVector3Array, paint: Color, line: float) -> void:
	var normal: Vector3 = (points[2] - points[0]).cross(points[1] - points[0]).normalized()
	for i: int in range(1, points.size() - 1):
		for p: Vector3 in [points[0], points[i], points[i + 1]]:
			_tool.set_color(paint)
			_tool.set_uv(Vector2(0, line))
			_tool.set_normal(_frame.basis * normal)
			_tool.add_vertex(_frame * p)


## A box between two corners.
func box(a: Vector3, b: Vector3, paint: Color, line: float = 1.0, roof: Color = Color.TRANSPARENT) -> void:
	var c: PackedVector3Array = []
	for i: int in 8:
		c.append(Vector3(b.x if i & 1 else a.x, b.y if i & 2 else a.y, b.z if i & 4 else a.z))
	for side: Array in [[4, 6, 7, 5], [1, 3, 2, 0], [5, 7, 3, 1], [0, 2, 6, 4]]:
		_face([c[side[0]], c[side[1]], c[side[2]], c[side[3]]], paint, line)
	_face([c[2], c[3], c[7], c[6]], roof if roof.a > 0.0 else paint, line)
	if a.y > 0.1:
		_face([c[0], c[4], c[5], c[1]], paint, line)


## A gable roof with curved slopes. The ridge runs along x; heights follow Terrain.top_of.
func roof(half: Vector2, eave: float, ridge: float, paint: Color = TILE) -> void:
	var rows: int = 8
	var height: Callable = func(z: float) -> float: return lerpf(eave, ridge, clampf(1.0 - absf(z) / half.y, 0.0, 1.0) ** 1.35)
	var ribs: int = maxi(roundi(half.x * 2.0 / 0.55), 2)
	for side: float in [-1.0, 1.0]:
		for r: int in rows:
			var z0: float = half.y * r / rows * side
			var z1: float = half.y * (r + 1) / rows * side
			for i: int in ribs:
				var x0: float = lerpf(-half.x, half.x, float(i) / ribs)
				var x1: float = lerpf(-half.x, half.x, float(i + 1) / ribs)
				var tone: Color = paint.darkened(0.16 * (i % 2))
				var quad: PackedVector3Array = [Vector3(x0, height.call(z0), z0), Vector3(x1, height.call(z0), z0), Vector3(x1, height.call(z1), z1), Vector3(x0, height.call(z1), z1)]
				if side < 0.0:
					quad.reverse()
				_face(quad, tone, 0.5)
		# the edge along the eaves
		var z: float = half.y * side
		var edge: PackedVector3Array = [Vector3(-half.x, eave, z), Vector3(half.x, eave, z), Vector3(half.x, eave - 0.18, z), Vector3(-half.x, eave - 0.18, z)]
		if side < 0.0:
			edge.reverse()
		_face(edge, INK, 1.0)
	for side: float in [-1.0, 1.0]:  # the gables
		var x: float = half.x * side
		for r: int in range(-rows, rows):
			var z0: float = half.y * r / rows
			var z1: float = half.y * (r + 1) / rows
			var quad: PackedVector3Array = [Vector3(x, height.call(z0), z0), Vector3(x, height.call(z1), z1), Vector3(x, height.call(z1) - 0.18, z1), Vector3(x, height.call(z0) - 0.18, z0)]
			var under: PackedVector3Array = [Vector3(x * 0.97, height.call(z0) - 0.1, z0), Vector3(x * 0.97, height.call(z1) - 0.1, z1), Vector3(x * 0.97, eave - 0.2, z1), Vector3(x * 0.97, eave - 0.2, z0)]
			if side > 0.0:
				quad.reverse()
				under.reverse()
			_face(quad, INK, 0.8)
			_face(under, WALL, 0.4)
	box(Vector3(-half.x - 0.05, ridge - 0.12, -0.13), Vector3(half.x + 0.05, ridge + 0.02, 0.13), INK, 1.0)
	for side: float in [-1.0, 1.0]:
		box(Vector3(half.x * side - 0.15, ridge - 0.1, -0.12), Vector3(half.x * side + 0.15, ridge + 0.3, 0.12), INK, 1.0)


func house(half: Vector2, eave: float, ridge: float, storeys: int = 1, tiles: Color = TILE) -> void:
	var body: Vector2 = half - Vector2(0.55, 0.6)
	box(Vector3(-body.x - 0.2, 0, -body.y - 0.2), Vector3(body.x + 0.2, 0.22, body.y + 0.2), STONE, 1.0)
	box(Vector3(-body.x, 0.2, -body.y), Vector3(body.x, eave + 0.1, body.y), WALL, 0.7)
	var bays: int = maxi(roundi(body.x * 2.0 / 1.7), 2)
	for i: int in bays + 1:
		var x: float = lerpf(-body.x, body.x, float(i) / bays)
		for z: float in [-body.y, body.y]:
			box(Vector3(x - 0.09, 0.2, z - 0.08), Vector3(x + 0.09, eave, z + 0.08), WOOD, 0.9)
	for level: int in storeys:
		var low: float = 0.3 + eave / storeys * level
		var high: float = low + eave / storeys - 0.75
		for i: int in bays:
			var x: float = lerpf(-body.x, body.x, (i + 0.5) / bays)
			var wide: float = body.x / bays * 0.68
			for z: float in [-1.0, 1.0]:
				var face_z: float = body.y * z
				var door: bool = level == 0 and i == bays / 2 and z > 0.0
				var from: float = low if door else low + 0.75
				box(Vector3(x - wide, from, face_z - 0.05), Vector3(x + wide, high, face_z + 0.05), RED if door else DARK, 0.9)
				if not door:
					for bar: int in 3:  # the lattice
						var bx: float = x - wide + wide * 2.0 * (bar + 0.5) / 3.0
						box(Vector3(bx - 0.12, from + 0.1, face_z - 0.07), Vector3(bx + 0.12, high - 0.1, face_z + 0.07), WALL, 0.3)
		if level > 0:
			box(Vector3(-body.x - 0.35, low - 0.28, -body.y - 0.35), Vector3(body.x + 0.35, low - 0.12, body.y + 0.35), tiles, 1.0)
	box(Vector3(-body.x - 0.1, eave - 0.22, -body.y - 0.1), Vector3(body.x + 0.1, eave + 0.05, body.y + 0.1), WOOD, 0.8)
	roof(half, eave, ridge, tiles)


## A garden wall with a tiled cap.
func wall(half: Vector2, top: float, tiles: Color = TILE) -> void:
	box(Vector3(-half.x, 0, -half.y * 0.7), Vector3(half.x, top - 0.25, half.y * 0.7), WALL, 0.9)
	box(Vector3(-half.x, 0, -half.y * 0.78), Vector3(half.x, 0.35, half.y * 0.78), STONE, 0.9)
	box(Vector3(-half.x, top - 0.3, -half.y), Vector3(half.x, top - 0.12, half.y), INK, 1.0)
	box(Vector3(-half.x, top - 0.12, -half.y * 0.6), Vector3(half.x, top, half.y * 0.6), tiles, 1.0)


## Sacks of rice in rows, one on the other, each with a stamp on it.
func sacks(half: Vector2, top: float) -> void:
	var rows: int = maxi(roundi(top / 0.44), 1)
	var across: int = maxi(roundi(half.x * 2.0 / 0.9), 1)
	for row: int in rows:
		var by: float = 0.22 * (row % 2) - 0.11
		for i: int in across:
			var x: float = lerpf(-half.x, half.x, (i + 0.5) / across) + by
			var wide: float = half.x / across - 0.03
			var y: float = top * row / rows
			var front: float = half.y - 0.05 * _rng.randf() - 0.03 * row
			box(Vector3(x - wide, y, -half.y), Vector3(x + wide, y + top / rows - 0.02, front), RUSH.darkened(_rng.randf() * 0.14), 0.9)
			if (i + row) % 2 == 0:
				box(Vector3(x - 0.13, y + 0.13, front), Vector3(x + 0.13, y + 0.31, front + 0.012), RED, 0.0)


## A platform of dressed stone, laid with large flags.
func terrace(half: Vector2, top: float) -> void:
	box(Vector3(-half.x, -0.4, -half.y), Vector3(half.x, top - 0.03, half.y), STONE, 1.0)
	var across: int = maxi(roundi(half.x * 2.0 / 2.4), 1)
	var along: int = maxi(roundi(half.y * 2.0 / 1.8), 1)
	for i: int in across:
		for j: int in along:
			var from: Vector2 = Vector2(lerpf(-half.x, half.x, float(i) / across), lerpf(-half.y, half.y, float(j) / along))
			var to: Vector2 = Vector2(lerpf(-half.x, half.x, float(i + 1) / across), lerpf(-half.y, half.y, float(j + 1) / along))
			var y: float = top
			_face([Vector3(from.x + 0.04, y, from.y + 0.04), Vector3(to.x - 0.04, y, from.y + 0.04), Vector3(to.x - 0.04, y, to.y - 0.04), Vector3(from.x + 0.04, y, to.y - 0.04)],
					STONE_TOP.darkened(_rng.randf() * 0.10), 0.35)


## The gate of a great house: four posts, two beams with a board between them, three roofs. One walks through underneath.
func arch(half: Vector2, top: float, tiles: Color = GREEN_TILE) -> void:
	var inner: float = half.x * 0.52
	for x: float in [-half.x + 0.25, -inner, inner, half.x - 0.25]:
		var high: float = top if absf(x) <= inner + 0.01 else top - 1.1
		box(Vector3(x - 0.24, 0, -0.24), Vector3(x + 0.24, high, 0.24), RED, 1.1)
		box(Vector3(x - 0.46, 0, -0.62), Vector3(x + 0.46, 0.7, 0.62), STONE, 1.0)
	box(Vector3(-inner, top - 1.75, -0.16), Vector3(inner, top - 1.4, 0.16), RED, 1.0)
	box(Vector3(-inner, top - 0.45, -0.16), Vector3(inner, top - 0.1, 0.16), RED, 1.0)
	box(Vector3(-inner * 0.62, top - 1.38, 0.05), Vector3(inner * 0.62, top - 0.47, 0.22), tiles.darkened(0.45), 1.0)
	for i: int in 4:  # four characters on the board
		var x: float = inner * (-0.42 + 0.28 * i)
		box(Vector3(x - 0.2, top - 1.18, 0.22), Vector3(x + 0.2, top - 0.68, 0.24), REED, 0.4)
	for side: float in [-1.0, 1.0]:
		box(Vector3(minf(side * inner, side * (half.x - 0.25)), top - 1.75, -0.14), Vector3(maxf(side * inner, side * (half.x - 0.25)), top - 1.35, 0.14), RED, 1.0)
	var kept: Transform3D = _frame
	roof(Vector2(inner + 0.75, 1.0), top + 0.05, top + 0.95, tiles)
	for side: float in [-1.0, 1.0]:
		_frame = kept.translated_local(Vector3(side * (inner + half.x) * 0.5, 0, 0))
		roof(Vector2((half.x - inner) * 0.5 + 0.35, 0.8), top - 1.1, top - 0.45, tiles)
	_frame = kept


## A tablet with writing on a stone foot.
func stele(half: Vector2, top: float) -> void:
	box(Vector3(-half.x - 0.12, -0.2, -half.y - 0.14), Vector3(half.x + 0.12, 0.28, half.y + 0.14), STONE.darkened(0.1), 1.0)
	box(Vector3(-half.x, 0.28, -half.y), Vector3(half.x, top - 0.2, half.y), STONE, 1.0)
	box(Vector3(-half.x - 0.08, top - 0.2, -half.y - 0.08), Vector3(half.x + 0.08, top, half.y + 0.08), STONE.darkened(0.16), 1.0)
	for i: int in maxi(roundi(half.x * 2.0 / 0.2) - 1, 1):
		var x: float = -half.x + 0.17 + 0.2 * i
		box(Vector3(x - 0.03, 0.42 + 0.1 * _rng.randf(), half.y), Vector3(x + 0.03, top - 0.34, half.y + 0.012), DARK, 0.0)


## A bookcase, full on both sides. One can stand on it.
## Drowned: what stood twenty years in the water is all one colour, and has run together.
func shelf(half: Vector2, top: float, drowned: bool = false) -> void:
	for x: float in [-half.x, half.x]:
		box(Vector3(x - 0.06, 0, -half.y), Vector3(x + 0.06, top, half.y), WOOD, 1.0)
	box(Vector3(-half.x, 0.02, -0.03), Vector3(half.x, top, 0.03), WOOD.darkened(0.3), 0.4)
	var rows: int = maxi(roundi((top - 0.1) / 0.52), 1)
	for row: int in rows + 1:
		var y: float = lerpf(0.12, top, float(row) / rows)
		box(Vector3(-half.x - 0.06, y - 0.07, -half.y), Vector3(half.x + 0.06, y, half.y), WOOD, 0.9, PLANK)
		if row == rows:
			continue
		for side: float in [-1.0, 1.0]:
			var x: float = -half.x + 0.1
			while x < half.x - 0.2:
				var wide: float = _rng.randf_range(0.14, 0.42)
				var high: float = _rng.randf_range(0.08, 0.27) if drowned else _rng.randf_range(0.2, 0.36)
				if drowned:
					box(Vector3(x, y, minf(side * 0.05, side * (half.y - 0.02))), Vector3(minf(x + wide + 0.1, half.x - 0.08), y + high, maxf(side * 0.05, side * (half.y - 0.02))), Color("3d3b36").lightened(_rng.randf() * 0.12), 0.9)
				elif _rng.randf() > 0.12:
					box(Vector3(x, y, minf(side * 0.05, side * (half.y - 0.06))), Vector3(minf(x + wide, half.x - 0.08), y + high, maxf(side * 0.05, side * (half.y - 0.06))), SPINES[_rng.randi() % SPINES.size()], 0.5)
				x += wide + 0.03


## A table, and what lies on it: "books", "paper", "map", "cups", "supper", "swords", "herbs" or nothing.
func table(half: Vector2, top: float, laid: String = "") -> void:
	box(Vector3(-half.x, top - 0.09, -half.y), Vector3(half.x, top, half.y), PLANK, 1.0)
	for x: float in [-half.x + 0.12, half.x - 0.12]:
		for z: float in [-half.y + 0.12, half.y - 0.12]:
			box(Vector3(x - 0.06, 0, z - 0.06), Vector3(x + 0.06, top - 0.08, z + 0.06), WOOD, 0.9)
	var count: int = maxi(roundi(half.x * 2.0 / 0.72), 1)
	for i: int in count:
		var x: float = lerpf(-half.x, half.x, (i + 0.5) / count)
		match laid:
			"books", "paper":
				for row: int in maxi(roundi(half.y * 2.0 / 0.62), 1):
					var z: float = -half.y + 0.31 + 0.62 * row + _rng.randf_range(-0.04, 0.04)
					var wide: float = 0.24 if laid == "books" else 0.17
					if laid == "books":
						box(Vector3(x - wide - 0.03, top, z - 0.2), Vector3(x + wide + 0.03, top + 0.025, z + 0.2), SPINES[_rng.randi() % 2], 0.5)
					box(Vector3(x - wide, top + 0.01, z - 0.18), Vector3(x + wide, top + 0.05, z + 0.18), WALL, 0.5)
					for stroke: int in 4:
						var at: float = x - wide * 0.7 + wide * 1.4 * stroke / 3.0
						box(Vector3(at - 0.012, top + 0.05, z - 0.13), Vector3(at + 0.012, top + 0.054, z + 0.13 * _rng.randf_range(0.2, 1.0)), INK, 0.0)
			"supper":
				_dish(Vector3(x, top, half.y - 0.28), 0.15, 0.11, REED)
				_dish(Vector3(x, top, -half.y + 0.28), 0.15, 0.11, REED)
				_dish(Vector3(x, top, 0), 0.24, 0.07, [REED_GREEN, DRIFT, REED_EAR][i % 3])
			"swords":
				box(Vector3(x - 0.03, top, -half.y * 0.8), Vector3(x + 0.03, top + 0.05, half.y * 0.6), STONE_TOP, 0.8)
				box(Vector3(x - 0.09, top, half.y * 0.6), Vector3(x + 0.09, top + 0.06, half.y * 0.7), REED, 0.8)
			"herbs":
				_dish(Vector3(x, top, -half.y * 0.4), 0.27, 0.06, [REED_GREEN, REED, REED_EAR][i % 3])
				_dish(Vector3(x, top, half.y * 0.45), 0.27, 0.06, [REED, MOSS, REED_GREEN][i % 3])
	if laid in ["map", "cups"]:
		box(Vector3(-half.x * 0.86, top, -half.y * 0.8), Vector3(half.x * 0.86, top + 0.02, half.y * 0.8), WALL, 0.7)
		var last: Vector2 = Vector2(-half.x * 0.8, half.y * 0.3)
		for i: int in range(1, 9):  # the river and the roads
			var next: Vector2 = Vector2(lerpf(-half.x * 0.8, half.x * 0.8, i / 8.0), half.y * (0.3 * sin(i * 1.3) + 0.1))
			box(Vector3(last.x, top + 0.02, minf(last.y, next.y) - 0.02), Vector3(next.x, top + 0.026, maxf(last.y, next.y) + 0.02), Color("6f8f98"), 0.0)
			last = next
		for one: Vector2 in [Vector2(-0.6, -0.4), Vector2(-0.1, 0.5), Vector2(0.3, -0.5), Vector2(0.7, 0.2)]:
			_dish(Vector3(one.x * half.x, top + 0.02, one.y * half.y), 0.1, 0.1, REED_EAR)


## A frame with swords hung in it, points down.
func rack(half: Vector2, top: float) -> void:
	for x: float in [-half.x, half.x]:
		box(Vector3(x - 0.07, 0, -0.07), Vector3(x + 0.07, top, 0.07), WOOD, 1.0)
		box(Vector3(x - 0.09, 0, -0.36), Vector3(x + 0.09, 0.12, 0.36), WOOD, 1.0)
	for y: float in [0.42, top - 0.2]:
		box(Vector3(-half.x, y - 0.05, -0.06), Vector3(half.x, y + 0.05, 0.06), WOOD, 0.9)
	for i: int in maxi(roundi(half.x * 2.0 / 0.34) - 1, 1):
		var x: float = -half.x + 0.3 + 0.34 * i
		box(Vector3(x - 0.035, 0.2, 0.07), Vector3(x + 0.035, top - 0.05, 0.12), STONE_TOP, 0.8)
		box(Vector3(x - 0.11, top - 0.05, 0.05), Vector3(x + 0.11, top + 0.02, 0.14), REED, 0.7)
		box(Vector3(x - 0.03, top, 0.07), Vector3(x + 0.03, top + 0.25, 0.12), GREEN_TILE.darkened(0.3), 0.7)


## An army tent: a roof that begins at the ground.
func tent(half: Vector2, top: float) -> void:
	for x: float in [-half.x + 0.1, half.x - 0.1]:
		box(Vector3(x - 0.06, 0, -0.06), Vector3(x + 0.06, top + 0.3, 0.06), WOOD, 1.0)
	for side: float in [-1.0, 1.0]:
		var quad: PackedVector3Array = [Vector3(-half.x, top, 0), Vector3(half.x, top, 0), Vector3(half.x, 0.05, half.y * side), Vector3(-half.x, 0.05, half.y * side)]
		if side < 0.0:
			quad.reverse()
		_face(quad, CLOTH.darkened(0.08 if side < 0.0 else 0.0), 1.0)
	for side: float in [-1.0, 1.0]:
		var x: float = (half.x - 0.12) * side
		var end: PackedVector3Array = [Vector3(x, top, 0), Vector3(x, 0.05, half.y), Vector3(x, 0.05, -half.y)]
		if side < 0.0:
			end.reverse()
		_face(end, CLOTH.darkened(0.16), 1.0)
	box(Vector3(-0.45, 0.02, half.y * 0.72), Vector3(0.45, 0.9, half.y * 0.86), INK, 0.5)


## Where worn-out brushes are buried: a grassy mound with their handles standing in it.
func brush_mound(half: float, top: float) -> void:
	boulder(half, top, Color("8c9474"), Color("aeb588"))
	for i: int in 46:
		var out: Vector2 = Vector2.RIGHT.rotated(TAU * i * 0.382) * half * sqrt(i / 46.0) * 0.8
		var foot: float = lerpf(top, top * 0.55, clampf((out.length() / half - 0.45) * 2.0, 0.0, 1.0))
		var high: float = _rng.randf_range(0.35, 0.8)
		box(Vector3(out.x - 0.03, foot - 0.1, out.y - 0.03), Vector3(out.x + 0.03, foot + high, out.y + 0.03), [REED, REED_EAR, WOOD][i % 3], 0.6)
		box(Vector3(out.x - 0.045, foot + high, out.y - 0.045), Vector3(out.x + 0.045, foot + high + 0.16, out.y + 0.045), INK if i % 4 else WALL, 0.4)


## The inside of a room, or of a ship ("hull"): boards between posts.
func panel(half: Vector2, top: float, hull: bool = false, eaves: bool = false) -> void:
	box(Vector3(-half.x, 0, -half.y), Vector3(half.x, top, half.y), WOOD.darkened(0.12) if hull else WALL, 0.9, INK)
	var bays: int = maxi(roundi(half.x * 2.0 / 1.9), 1)
	for i: int in bays + 1:
		var x: float = lerpf(-half.x, half.x, float(i) / bays)
		box(Vector3(x - 0.12, 0, -half.y - 0.1), Vector3(x + 0.12, top + 0.05, half.y + 0.1), WOOD if hull else RED, 1.0)
	for y: float in ([0.6, 1.2, 1.8] if hull else [0.45, top - 0.3]):
		if y < top:
			box(Vector3(-half.x, y - 0.05, -half.y - 0.05), Vector3(half.x, y + 0.05, half.y + 0.05), WOOD.darkened(0.25) if hull else WOOD, 0.8)
	if eaves:  # what is left of the roof of a room that one looks into
		roof(Vector2(half.x + 0.5, 0.85), top - 0.05, top + 0.55, GREEN_TILE)


## Three rows of empty shelves cut into the rock, for the foot of a wall ten metres high.
func niches() -> void:
	for row: int in 3:
		for i: int in 3:
			var x: float = -1.95 + i * 1.95 + _rng.randf_range(-0.08, 0.08)
			var y: float = 1.3 + row * 2.9
			box(Vector3(x - 0.82, y, -0.1), Vector3(x + 0.82, y + 1.9, 0.03), Color("4a4640").lightened(_rng.randf() * 0.08), 0.2)
			box(Vector3(x - 0.92, y - 0.16, -0.1), Vector3(x + 0.92, y, 0.24), STONE_TOP.darkened(0.06), 0.6)
			box(Vector3(x - 0.25, y + 1.98, -0.1), Vector3(x + 0.25, y + 2.2, 0.08), STONE_TOP, 0.3)


## A kite that got stuck: paper on two sticks, and its tail.
func kite(paint: Color = Color("c7523a")) -> void:
	box(Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 1.9, 0.03), WOOD, 0.3)
	_face([Vector3(0, 1.95, 0.05), Vector3(0.72, 1.3, 0.05), Vector3(0, 0.35, 0.05), Vector3(-0.72, 1.3, 0.05)], paint, 0.5)
	_face([Vector3(-0.72, 1.3, 0.04), Vector3(0, 0.35, 0.04), Vector3(0.72, 1.3, 0.04), Vector3(0, 1.95, 0.04)], paint.darkened(0.15), 0.5)
	box(Vector3(-0.22, 0.95, 0.05), Vector3(0.22, 1.5, 0.07), Color("f7f1e0"), 0.2)
	for i: int in 4:
		box(Vector3(0.1 + i * 0.16, 0.34 - i * 0.07, 0.03), Vector3(0.22 + i * 0.16, 0.42 - i * 0.07, 0.06), paint if i % 2 == 0 else Color("f7f1e0"), 0.2)


## Plaster, and on it somebody has painted a lotus. There is a door behind it, and it does not say so.
func painted_lotus() -> void:
	box(Vector3(-1.1, 0.0, -0.05), Vector3(1.1, 2.7, 0.02), Color("efe9da"), 0.2)
	for side: float in [-1.0, 1.0]:
		_face([Vector3(side * 0.1 - 0.45, 0.75, 0.05), Vector3(side * 0.75 - 0.1, 0.5, 0.05), Vector3(side * 0.9, 0.85, 0.05), Vector3(side * 0.5, 1.1, 0.05)], Color("5d8b72"), 0.4)
	box(Vector3(-0.03, 0.4, 0.03), Vector3(0.03, 1.5, 0.05), Color("4f7a62"), 0.3)
	for i: int in 7:
		var way: Vector2 = Vector2.UP.rotated((i - 3) * 0.42)
		var out: Vector2 = way.orthogonal() * 0.15
		var from: Vector2 = Vector2(0, 1.42)
		var tip: Vector2 = from + Vector2(way.x, -way.y) * (0.78 if i % 2 == 1 else 0.66)
		var mid: Vector2 = from.lerp(tip, 0.5)
		var z: float = 0.06 + 0.006 * (3 - absi(i - 3))
		_face([Vector3(from.x, from.y, z), Vector3(mid.x + out.x, mid.y - out.y, z), Vector3(tip.x, tip.y, z), Vector3(mid.x - out.x, mid.y + out.y, z)], Color("d98b94") if i % 2 == 1 else Color("e8adb0"), 0.3)


## A cat that sits and looks at whoever comes.
func cat(fur: Color = Color("4a4640")) -> void:
	_cone(Vector3(0, 0, -0.04), 0.15, Vector3(0, 0.3, 0.02), 0.085, fur, 8)
	_cone(Vector3(0, 0.27, 0.05), 0.095, Vector3(0, 0.42, 0.06), 0.07, fur, 8)
	_cone(Vector3(0, 0.02, 0.1), 0.05, Vector3(0, 0.26, 0.09), 0.04, Color("e9e4d6"), 5)
	for side: float in [-1.0, 1.0]:
		_cone(Vector3(side * 0.05, 0.4, 0.05), 0.032, Vector3(side * 0.06, 0.5, 0.05), 0.004, fur, 4)
	_cone(Vector3(0.1, 0.03, -0.12), 0.03, Vector3(0.24, 0.05, 0.06), 0.022, fur, 5)


## A window with both shutters open, to be set against a wall, and its sill.
func window() -> void:
	box(Vector3(-0.72, 0.95, -0.03), Vector3(0.72, 2.35, 0.05), Color("2f3a4d"), 0.9)
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * 0.78 - 0.07, 0.9, -0.04), Vector3(side * 0.78 + 0.07, 2.45, 0.12), RED)
		box(Vector3(side * 1.2 - 0.36, 1.0, 0.1), Vector3(side * 1.2 + 0.36, 2.35, 0.16), WOOD.lightened(0.15))
		box(Vector3(side * 1.2 - 0.03, 1.0, 0.16), Vector3(side * 1.2 + 0.03, 2.35, 0.19), WOOD)
	box(Vector3(-0.9, 2.35, -0.04), Vector3(0.9, 2.5, 0.14), RED)
	box(Vector3(-0.95, 0.82, -0.04), Vector3(0.95, 0.95, 0.42), PLANK)


## Leaning against a shelf. The third rung is a little lighter than the others.
func ladder() -> void:
	for side: float in [-0.3, 0.3]:
		_cone(Vector3(side, 0.0, 0.7), 0.055, Vector3(side, 2.9, 0.0), 0.045, WOOD, 5)
	for i: int in 8:
		var share: float = (i + 1) / 9.0
		box(Vector3(-0.3, 2.9 * share - 0.03, 0.7 * (1.0 - share) - 0.05), Vector3(0.3, 2.9 * share + 0.03, 0.7 * (1.0 - share) + 0.05), PLANK.lightened(0.35) if i == 2 else PLANK)


## A wall on which somebody has counted the days: 正, five strokes at a time.
func tallies(half: Vector2, top: float) -> void:
	panel(half, top, true)
	var chalk: Color = Color("e9e2cf")
	var z: float = half.y + 0.075
	for row: int in floori((top - 0.7) / 0.34):
		for i: int in floori((half.x * 2.0 - 0.8) / 0.32):
			var at: Vector2 = Vector2(-half.x + 0.55 + i * 0.32 + _rng.randf_range(-0.02, 0.02), 0.5 + row * 0.34 + _rng.randf_range(-0.02, 0.02))
			for line: Rect2 in [Rect2(-0.1, 0.19, 0.2, 0.025), Rect2(-0.01, 0.0, 0.025, 0.2), Rect2(0.0, 0.1, 0.09, 0.025), Rect2(-0.08, 0.0, 0.022, 0.12), Rect2(-0.12, -0.01, 0.24, 0.025)]:
				var from: Vector2 = at + line.position
				var to: Vector2 = from + line.size
				_face([Vector3(from.x, from.y, z), Vector3(from.x, to.y, z), Vector3(to.x, to.y, z), Vector3(to.x, from.y, z)], chalk, 0.0)


func column(half: float, top: float) -> void:
	box(Vector3(-half * 1.6, 0, -half * 1.6), Vector3(half * 1.6, 0.55, half * 1.6), STONE, 1.0)
	box(Vector3(-half, 0.5, -half), Vector3(half, top, half), RED, 1.0)
	box(Vector3(-half * 1.5, top - 0.25, -half * 1.5), Vector3(half * 1.5, top, half * 1.5), GREEN_TILE.darkened(0.35), 0.8)


## A roof on four posts, over whoever sits there.
func canopy(half: Vector2, eave: float, ridge: float) -> void:
	for x: float in [-half.x + 0.7, half.x - 0.7]:
		for z: float in [-half.y + 0.6, half.y - 0.6]:
			box(Vector3(x - 0.13, 0, z - 0.13), Vector3(x + 0.13, eave, z + 0.13), RED, 1.0)
	box(Vector3(-half.x + 0.5, eave - 0.3, -half.y + 0.4), Vector3(half.x - 0.5, eave - 0.02, half.y - 0.4), WOOD, 0.8)
	roof(half, eave, ridge, GREEN_TILE)


## Leaves on the water, and one flower.
func lotus() -> void:
	for i: int in 6:
		var at: Vector2 = Vector2.RIGHT.rotated(TAU * i * 0.382) * (0.28 + 0.2 * i)
		var wide: float = _rng.randf_range(0.3, 0.52)
		var leaf: PackedVector3Array = []
		for j: int in 8:
			leaf.append(Vector3(at.x + cos(TAU * j / 8.0) * wide, 0.05 + 0.012 * i, at.y + sin(TAU * j / 8.0) * wide))
		_face(leaf, REED_GREEN.lerp(GREEN_TILE, _rng.randf()), 0.6)
	for ring: Vector2 in [Vector2(0.2, 0.0), Vector2(0.12, 0.09)]:
		for i: int in 6:
			var way: Vector3 = Vector3(cos(TAU * i / 6.0 + ring.y * 5.0), 0, sin(TAU * i / 6.0 + ring.y * 5.0))
			var side: Vector3 = Vector3(-way.z, 0, way.x) * 0.075
			var foot: Vector3 = Vector3(0.2, 0.12 + ring.y, 0.1)
			var tip: Vector3 = foot + way * ring.x + Vector3(0, 0.17, 0)
			for back: float in [1.0, -1.0]:
				_face([foot, foot + way * ring.x * 0.6 - side * back + Vector3(0, 0.07, 0), tip, foot + way * ring.x * 0.6 + side * back + Vector3(0, 0.07, 0)], Color("dba3a0"), 0.3)


## Ice from one bank to the middle of a pool, along the local z axis. `worn` is how far it is gone, 0 to 1.
func ice(half: Vector2, top: float) -> void:
	var rows: int = maxi(roundi(half.y * 2.0 / 1.1), 2)
	for i: int in rows:
		var z0: float = lerpf(-half.y, half.y, float(i) / rows)
		var z1: float = lerpf(-half.y, half.y, float(i + 1) / rows) - 0.05
		var left: float = -half.x * _rng.randf_range(0.86, 1.06)
		var right: float = half.x * _rng.randf_range(0.86, 1.06)
		var split: float = _rng.randf_range(-0.4, 0.4)
		box(Vector3(left, -0.1, z0), Vector3(split - 0.03, top, z1), Color("bcd6de"), 0.6, Color("e6f1f2").darkened(_rng.randf() * 0.07))
		box(Vector3(split + 0.03, -0.1, z0), Vector3(right, top - 0.015, z1), Color("bcd6de"), 0.6, Color("eef5f4").darkened(_rng.randf() * 0.07))


## Two posts and a small roof over the way on.
func well(half: Vector2, top: float) -> void:
	var thick: float = 0.2
	for side: float in [-1.0, 1.0]:
		box(Vector3(-half.x, -0.3, side * half.x - thick * maxf(side, 0.0)), Vector3(half.x, top, side * half.x - thick * minf(side, 0.0)), STONE)
		box(Vector3(side * half.x - thick * maxf(side, 0.0), -0.3, -half.x + thick), Vector3(side * half.x - thick * minf(side, 0.0), top, half.x - thick), STONE)
		box(Vector3(side * half.x - 0.07, top, -0.07), Vector3(side * half.x + 0.07, 2.05, 0.07), WOOD)
	box(Vector3(-half.x + thick, 0, -half.x + thick), Vector3(half.x - thick, top - 0.32, half.x - thick), INK, 0.0)
	box(Vector3(-half.x - 0.1, 1.5, -0.09), Vector3(half.x + 0.1, 1.68, 0.09), PLANK)
	box(Vector3(-0.02, top + 0.1, -0.02), Vector3(0.02, 1.5, 0.02), WALL, 0.4)
	box(Vector3(-0.15, top - 0.12, -0.15), Vector3(0.15, top + 0.2, 0.15), WOOD)
	box(Vector3(-half.x - 0.25, 2.05, -half.x * 0.7), Vector3(half.x + 0.25, 2.18, half.x * 0.7), TILE)


## Bowls, greens and a dish of fish on a table.
func supper(half: float, top: float) -> void:
	for i: int in 4:
		var out: Vector2 = Vector2(half - 0.24, 0.12).rotated(PI * 0.5 * i)
		_dish(Vector3(out.x, top, out.y), 0.16, 0.12, REED_EAR if i != 2 else REED)
	_dish(Vector3(0.12, top, -0.16), 0.24, 0.07, REED_GREEN)
	_dish(Vector3(-0.2, top, 0.14), 0.23, 0.06, DRIFT)
	box(Vector3(-0.32, top + 0.06, 0.11), Vector3(-0.08, top + 0.1, 0.17), INK, 0.0)


func _dish(at: Vector3, wide: float, high: float, food: Color) -> void:
	var low: PackedVector3Array = []
	var rim: PackedVector3Array = []
	for i: int in 7:
		var way: Vector3 = Vector3(cos(TAU * i / 7.0), 0, sin(TAU * i / 7.0))
		low.append(at + way * wide * 0.55)
		rim.append(at + way * wide + Vector3(0, high, 0))
	for i: int in 7:
		var next: int = (i + 1) % 7
		_face(PackedVector3Array([low[i], low[next], rim[next], rim[i]]), WALL, 0.5)
	_face(rim, WALL, 0.5)
	var filled: PackedVector3Array = []
	for one: Vector3 in rim:
		filled.append(one.lerp(at + Vector3(0, high, 0), 0.28) + Vector3(0, 0.006, 0))
	_face(filled, food, 0.2)


func gate() -> void:
	for x: float in [-1.25, 1.25]:
		box(Vector3(x - 0.13, 0, -0.13), Vector3(x + 0.13, 2.7, 0.13), RED, 1.1)
		box(Vector3(x - 0.2, 0, -0.2), Vector3(x + 0.2, 0.3, 0.2), STONE, 0.9)
	box(Vector3(-1.6, 2.3, -0.09), Vector3(1.6, 2.5, 0.09), RED, 1.0)
	roof(Vector2(1.9, 0.6), 2.75, 3.2)


func deck(half: Vector2, top: float, base: float) -> void:
	var planks: int = maxi(roundi(half.x * 2.0 / 0.5), 2)
	for i: int in planks:
		var x0: float = lerpf(-half.x, half.x, float(i) / planks)
		var x1: float = lerpf(-half.x, half.x, float(i + 1) / planks) - 0.02
		box(Vector3(x0, top - 0.12, -half.y), Vector3(x1, top, half.y), PLANK.darkened(_rng.randf() * 0.18), 0.6)
	if base > -10.0 and base > 0.5:
		return
	for x: float in [-half.x + 0.15, half.x - 0.15]:
		for z: float in [-half.y + 0.12, half.y - 0.12]:
			box(Vector3(x - 0.09, -0.4, z - 0.09), Vector3(x + 0.09, top - 0.1, z + 0.09), WOOD, 0.9)


## A bridge with railings along its length, which is the local z axis.
func bridge(half: Vector2, top: float) -> void:
	var rows: int = maxi(roundi(half.y * 2.0 / 0.45), 2)
	for i: int in rows:
		var z0: float = lerpf(-half.y, half.y, float(i) / rows)
		box(Vector3(-half.x, top - 0.12, z0), Vector3(half.x, top, z0 + half.y * 2.0 / rows - 0.02), PLANK.darkened(_rng.randf() * 0.18), 0.6)
	for x: float in [-half.x, half.x]:
		box(Vector3(x - 0.05, top + 0.42, -half.y), Vector3(x + 0.05, top + 0.52, half.y), RED, 0.9)
		var posts: int = maxi(roundi(half.y * 2.0 / 1.6), 1)
		for i: int in posts + 1:
			var z: float = lerpf(-half.y, half.y, float(i) / posts)
			box(Vector3(x - 0.07, -0.4, z - 0.07), Vector3(x + 0.07, top + 0.62, z + 0.07), RED, 0.9)


## A rough block of stone with a flat top. `down` is how far it goes below its foot.
func crag(half: Vector2, top: float, down: float, round_one: bool, paint: Color = STONE, cap: Color = MOSS) -> void:
	var corners: PackedVector2Array = []
	var steps: int = 14 if round_one else 0
	if round_one:
		for i: int in steps:
			corners.append(Vector2.RIGHT.rotated(TAU * i / steps) * half.x)
	else:
		for side: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(-1, -1)]]:
			var from: Vector2 = side[0] * half
			var to: Vector2 = side[1] * half
			var parts: int = maxi(roundi(from.distance_to(to) / 1.6), 1)
			for i: int in parts:
				corners.append(from.lerp(to, float(i) / parts))
	var rings: Array[PackedVector3Array] = []
	var levels: PackedFloat32Array = [top, top - 0.25]
	var low: float = top - 0.25
	while low > -down:
		low = maxf(low - 1.5, -down)
		levels.append(low)
	for level: int in levels.size():
		var ring: PackedVector3Array = []
		for p: Vector2 in corners:
			var out: float = 1.0 if level == 0 else _rng.randf_range(0.96, 1.07) + (level * 0.015 if down < 1.0 else -level * 0.02)
			ring.append(Vector3(p.x * out, levels[level] + (_rng.randf_range(-0.2, 0.2) if level > 1 and level < levels.size() - 1 else 0.0), p.y * out))
		rings.append(ring)
	for level: int in rings.size() - 1:
		for i: int in corners.size():
			var j: int = (i + 1) % corners.size()
			_face([rings[level + 1][i], rings[level + 1][j], rings[level][j], rings[level][i]], paint.darkened(_rng.randf() * 0.12 + minf(level * 0.05, 0.3)), 1.0)
	if cap.a > 0.0:
		_face(rings[0], cap, 1.0)


## A boulder: broad at its foot, uneven all round, and flat enough on top to stand on.
func boulder(half: float, top: float, paint: Color = STONE, cap: Color = STONE_TOP) -> void:
	var steps: int = 9 if half < 1.4 else 12
	var lumps: PackedFloat32Array = []
	var start: float = _rng.randf() * TAU
	for i: int in steps:
		lumps.append(1.0 + 0.09 * sin(start + TAU * 2.0 * i / steps) + _rng.randf_range(-0.07, 0.07))
	var levels: Array[Vector2] = [Vector2(-0.3, 1.10), Vector2(top * 0.42, 1.03), Vector2(top * 0.80, 0.90), Vector2(top, 0.66)]  # height and width
	var rings: Array[PackedVector3Array] = []
	for level: int in levels.size():
		var ring: PackedVector3Array = []
		for i: int in steps:
			var out: Vector2 = Vector2.RIGHT.rotated(TAU * (i + 0.5 * (level % 2)) / steps) * half * lumps[i] * levels[level].y
			ring.append(Vector3(out.x, levels[level].x + (_rng.randf_range(-0.1, 0.1) * top if level in [1, 2] else 0.0), out.y))
		rings.append(ring)
	for level: int in rings.size() - 1:
		for i: int in steps:
			var j: int = (i + 1) % steps
			_face([rings[level][i], rings[level][j], rings[level + 1][j], rings[level + 1][i]], paint.lerp(cap, level * 0.28).darkened(_rng.randf() * 0.10 + 0.14 * (2 - level) * 0.5), 1.0)
	_face(rings[-1], cap, 1.0)


## A trunk that leans, and long branches that hang down to where a hand can reach them.
func willow() -> void:
	var trunk: PackedVector3Array = [Vector3(0, -0.3, 0), Vector3(0.15, 1.3, 0.05), Vector3(-0.05, 2.7, 0.1), Vector3(0.2, 3.7, 0)]
	for i: int in 3:
		var wide: float = 0.34 - 0.07 * i
		var rings: Array[PackedVector3Array] = []
		for at: int in 2:
			var ring: PackedVector3Array = []
			for j: int in 7:
				ring.append(trunk[i + at] + Vector3(cos(TAU * j / 7.0), 0, sin(TAU * j / 7.0)) * (wide - 0.07 * at))
			rings.append(ring)
		for j: int in 7:
			var k: int = (j + 1) % 7
			_face([rings[0][j], rings[0][k], rings[1][k], rings[1][j]], WOOD.darkened(_rng.randf() * 0.12), 0.8)
	# A soft crown of overlapping tufts; from its rim and its sides the branches hang down.
	for tuft: int in 9:
		var turn: float = TAU * tuft / 8.0
		var middle: Vector3 = Vector3(0.2, 4.15, 0.0) if tuft == 8 else Vector3(cos(turn) * 1.05 + 0.1, 3.75 + 0.22 * (tuft % 3), sin(turn) * 1.05)
		_tuft(middle, _rng.randf_range(0.85, 1.1), Color("7f9150").lerp(Color("a3ad6c"), _rng.randf()))
	for i: int in 96:
		var turn: float = TAU * i * 0.382
		var out: Vector3 = Vector3(cos(turn), 0, sin(turn))
		var side: Vector3 = Vector3(-out.z, 0, out.x) * _rng.randf_range(0.07, 0.12)
		var top: Vector3 = out * _rng.randf_range(1.35, 1.95) + Vector3(0.1, _rng.randf_range(3.3, 4.0), 0)
		var foot: Vector3 = Vector3(top.x, _rng.randf_range(0.7, 2.1), top.z) + out * _rng.randf_range(0.0, 0.25)
		var half: Vector3 = (top + foot) * 0.5 + out * 0.1
		var ink: Color = Color("74874a").lerp(Color("b9bd80"), _rng.randf())
		for strip: Array in [[top, half, side * 0.7, side], [half, foot, side, side * 0.2]]:
			_face([strip[0] - strip[2], strip[0] + strip[2], strip[1] + strip[3], strip[1] - strip[3]], ink, 0.2)
			_face([strip[1] - strip[3], strip[1] + strip[3], strip[0] + strip[2], strip[0] - strip[2]], ink, 0.2)


func _tuft(middle: Vector3, wide: float, ink: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	for row: Array in [[0.75, -0.35], [1.0, 0.05], [0.55, 0.45]]:
		var ring: PackedVector3Array = []
		for j: int in 7:
			ring.append(middle + Vector3(cos(TAU * j / 7.0) * wide * row[0], row[1] * wide + _rng.randf_range(-0.08, 0.08), sin(TAU * j / 7.0) * wide * row[0]))
		rings.append(ring)
	for i: int in 2:
		for j: int in 7:
			var k: int = (j + 1) % 7
			_face([rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]], ink.darkened(0.1 * (1 - i)), 0.2)
	_face(rings[2], ink.lightened(0.06), 0.2)


## Reeds in a bunch, dry by now.
func reeds() -> void:
	for i: int in 9:
		var at: Vector2 = Vector2.RIGHT.rotated(TAU * i / 9.0 * 2.4) * (0.06 + 0.035 * i)
		var tall: float = _rng.randf_range(1.15, 1.95)
		var lean: Vector2 = at * _rng.randf_range(0.5, 1.6)
		var wide: float = 0.028
		var ink: Color = REED.lerp(REED_GREEN, _rng.randf() * 0.55)
		for turn: int in 2:
			var side: Vector3 = (Vector3(1, 0, 0) if turn == 0 else Vector3(0, 0, 1)) * wide
			var foot: Vector3 = Vector3(at.x, 0, at.y)
			var tip: Vector3 = Vector3(at.x + lean.x, tall, at.y + lean.y)
			_face([foot - side, foot + side, tip + side * 0.5, tip - side * 0.5], ink, 0.3)
			_face([tip - side * 0.5, tip + side * 0.5, foot + side, foot - side], ink, 0.3)
		if i % 2 == 0:
			var ear: Vector3 = Vector3(at.x + lean.x, tall, at.y + lean.y)
			box(ear + Vector3(-0.045, -0.02, -0.045), ear + Vector3(0.045, 0.26, 0.045), REED_EAR, 0.5)


## Last year's reeds, higher than a person: broad dry blades from both sides, dark at the foot and white at the top. See shaders/reeds.gdshader.
func rushes() -> void:
	for i: int in 11:
		var at: Vector2 = Vector2.RIGHT.rotated(TAU * i * 0.382) * 0.72 * sqrt(i / 11.0)
		var tall: float = _rng.randf_range(1.75, 2.45)
		var lean: Vector2 = Vector2(_rng.randf_range(-0.22, 0.22), _rng.randf_range(-0.22, 0.22))
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7)) * _rng.randf_range(0.035, 0.055)
		var foot: Vector3 = Vector3(at.x, 0, at.y)
		var middle: Vector3 = foot + Vector3(lean.x * 0.35, tall * 0.55, lean.y * 0.35)
		var tip: Vector3 = foot + Vector3(lean.x, tall, lean.y)
		var pale: float = _rng.randf_range(0.0, 0.10)
		_blade([foot - side, foot + side, middle + side * 0.9, middle - side * 0.9], RUSH_FOOT, RUSH.darkened(pale))
		_blade([middle - side * 0.9, middle + side * 0.9, tip + side * 0.35, tip - side * 0.35], RUSH.darkened(pale), RUSH_TIP)
		if i % 3 != 2:  # the plume
			_blade([tip - side * 1.6, tip + side * 1.6, tip + side * 0.4 + Vector3(lean.x * 0.7, 0.42, lean.y * 0.7), tip - side * 0.4 + Vector3(lean.x * 0.7, 0.42, lean.y * 0.7)], RUSH_PLUME, RUSH_TIP)


## One stalk of a thicket, half again as high as a house: few faces, since thousands of them stand there.
func cane() -> void:
	var tall: float = 7.6
	var lean: Vector3 = Vector3(0.16, 0, 0.05)
	var last: Vector3 = Vector3(0, -0.1, 0)
	for i: int in 3:
		var next: Vector3 = Vector3(0, tall * (i + 1) / 3.0, 0) + lean * pow((i + 1) / 3.0, 2.0) * 3.0
		_reed_piece(last, 0.085 - 0.018 * i, next, 0.067 - 0.018 * i, CANE.lerp(CANE_TOP, i / 2.0), 4)
		last = next
	for i: int in 7:
		var up: float = lerpf(0.42, 1.0, i / 6.0)
		_spray(Vector3(0, tall * up, 0) + lean * up * up * 3.0, i * 2.4, lerpf(1.25, 0.8, up), CANE_LEAF.darkened(0.09 * (i % 3)))


## Three long leaves that hang from one knot.
func _spray(from: Vector3, turn: float, far: float, paint: Color) -> void:
	for k: int in 3:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + (k - 1) * 0.62)
		var side: Vector3 = out.cross(Vector3.UP) * far * 0.10
		var middle: Vector3 = from + out * far * 0.45 + Vector3(0, 0.10 - 0.05 * k, 0)
		_blade([from, middle + side, from + out * far + Vector3(0, -0.42 * far, 0), middle - side], paint, paint.lightened(0.16))


## Three old stalks from one root, side by side along x, so that they make a footbridge where they fall.
func old_cane() -> void:
	for k: int in 3:
		var x: float = (k - 1) * 0.42
		var tall: float = [15.6, 16.6, 15.9][k]
		for i: int in 5:
			var a: float = -0.1 if i == 0 else tall * i / 5.0
			var b: float = tall * (i + 1) / 5.0
			_cone(Vector3(x, a, 0), 0.21 - 0.022 * i, Vector3(x, b, 0), 0.188 - 0.022 * i, CANE_OLD.lerp(CANE_TOP, i * 0.12).darkened(0.07 * (k % 2)), 6)
			_cone(Vector3(x, b - 0.05, 0), 0.225 - 0.022 * i, Vector3(x, b + 0.04, 0), 0.225 - 0.022 * i, CANE_OLD.darkened(0.3), 6)
		for i: int in 8:
			var up: float = lerpf(0.5, 1.0, i / 7.0)
			_spray(Vector3(x, tall * up, 0), i * 2.4 + k, 1.7, CANE_LEAF.lerp(CANE_OLD, 0.3).darkened(0.08 * (i % 3)))


## The same three stalks where they have come to lie, along z.
func cane_bridge(half: Vector2, top: float) -> void:
	for k: int in 3:
		var x: float = (k - 1) * 0.42
		for i: int in 5:
			var a: float = lerpf(-half.y, half.y, i / 5.0)
			var b: float = lerpf(-half.y, half.y, (i + 1) / 5.0)
			_cone(Vector3(x, top - 0.2, a), 0.21 - 0.016 * i, Vector3(x, top - 0.2, b), 0.194 - 0.016 * i, CANE_OLD.lerp(CANE_TOP, i * 0.12).darkened(0.07 * (k % 2)), 6)
			_cone(Vector3(x, top - 0.2, b - 0.05), 0.225 - 0.016 * i, Vector3(x, top - 0.2, b + 0.04), 0.225 - 0.016 * i, CANE_OLD.darkened(0.3), 6)
	for i: int in 8:  # its crown, on the far side
		_spray(Vector3((i % 3 - 1) * 0.4, top - 0.05, half.y - 0.22 * i), -PI * 0.5 + (i % 5 - 2) * 0.5, 1.5, CANE_LEAF.lerp(CANE_OLD, 0.3).darkened(0.08 * (i % 3)))


## Like _cone, but open at both ends.
func _reed_piece(from: Vector3, wide: float, to: Vector3, thin: float, paint: Color, sides: int) -> void:
	for i: int in sides:
		var a: Vector3 = Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var b: Vector3 = Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		_face([from + a * wide, from + b * wide, to + b * thin, to + a * thin], paint.darkened(0.06 * (i % 2)), 0.4)


## One arch of gray stone over a gorge, along z. The lions on its posts have lost their faces.
func stone_bridge(half: Vector2, top: float) -> void:
	var rows: int = maxi(roundi(half.y * 2.0 / 1.3), 2)
	for i: int in rows:
		for k: int in 3:
			var z0: float = lerpf(-half.y, half.y, float(i) / rows)
			var z1: float = lerpf(-half.y, half.y, float(i + 1) / rows) - 0.03
			box(Vector3(lerpf(-half.x, half.x, k / 3.0), top - 0.5, z0), Vector3(lerpf(-half.x, half.x, (k + 1) / 3.0) - 0.03, top, z1), STONE.darkened(_rng.randf() * 0.14), 0.5, STONE_TOP.darkened(_rng.randf() * 0.12))
	var parts: int = 14
	for side: float in [-1.0, 1.0]:  # the face of the arch
		for i: int in parts:
			var a: float = lerpf(-1.0, 1.0, float(i) / parts)
			var b: float = lerpf(-1.0, 1.0, float(i + 1) / parts)
			var wide: float = half.y - 1.6
			var x: float = side * (half.x - 0.06)
			var low_a: float = top - 1.1 - 8.5 * (1.0 - sqrt(maxf(1.0 - a * a, 0.0)))
			var low_b: float = top - 1.1 - 8.5 * (1.0 - sqrt(maxf(1.0 - b * b, 0.0)))
			var points: PackedVector3Array = [Vector3(x, low_a, a * wide), Vector3(x, low_b, b * wide), Vector3(x, top - 0.4, b * wide), Vector3(x, top - 0.4, a * wide)]
			if side < 0.0:
				points.reverse()
			_face(points, STONE.darkened(0.10 + 0.08 * (i % 2)), 0.7)
			_face([Vector3(-half.x, low_a, a * wide), Vector3(half.x, low_a, a * wide), Vector3(half.x, low_b, b * wide), Vector3(-half.x, low_b, b * wide)], STONE.darkened(0.3), 0.3)
		var posts: int = maxi(roundi(half.y * 2.0 / 2.4), 1)
		for i: int in posts + 1:
			var z: float = lerpf(-half.y + 0.15, half.y - 0.15, float(i) / posts)
			var x: float = side * (half.x - 0.16)
			box(Vector3(x - 0.14, top, z - 0.14), Vector3(x + 0.14, top + 0.86, z + 0.14), STONE, 0.9)
			_cone(Vector3(x, top + 0.84, z), 0.15, Vector3(x, top + 1.08, z), 0.13, STONE.darkened(0.08), 6)
			_cone(Vector3(x, top + 1.04, z + 0.03), 0.11, Vector3(x, top + 1.24, z + 0.05), 0.08, MOSS, 6)
			if i < posts:
				var next: float = lerpf(-half.y + 0.15, half.y - 0.15, float(i + 1) / posts)
				box(Vector3(x - 0.07, top + 0.1, z + 0.14), Vector3(x + 0.07, top + 0.62, next - 0.14), STONE_TOP.darkened(0.06 * (i % 3)), 0.7)


## The rock below the edge of a rift; `land` is the ground it belongs to.
func rift_wall(from: Vector2, to: Vector2, land: PackedVector2Array) -> void:
	frame(Vector2.ZERO, 0.0)
	var out: Vector2 = (to - from).orthogonal().normalized()
	if Geometry2D.is_point_in_polygon((from + to) * 0.5 + out * 0.2, land):
		out = -out
	var parts: int = maxi(roundi(from.distance_to(to) / 2.4), 1)
	for i: int in parts:
		var a: Vector2 = from.lerp(to, float(i) / parts)
		var b: Vector2 = from.lerp(to, float(i + 1) / parts)
		var above: Array[Vector3] = [Vector3(a.x, 0.01, a.y), Vector3(b.x, 0.01, b.y)]
		for row: int in 4:
			var down: float = [-0.5, -3.2, -7.0, -12.0][row]
			var in_a: float = (0.12 + 0.28 * row) * _rough(a, row)
			var in_b: float = (0.12 + 0.28 * row) * _rough(b, row)
			var below: Array[Vector3] = [Vector3(a.x + out.x * in_a, down, a.y + out.y * in_a), Vector3(b.x + out.x * in_b, down, b.y + out.y * in_b)]
			var points: PackedVector3Array = [above[0], above[1], below[1], below[0]]
			if (points[2] - points[0]).cross(points[1] - points[0]).dot(Vector3(out.x, 0, out.y)) < 0.0:
				points.reverse()
			_face(points, (MOSS if row == 0 else STONE.darkened(0.10 + 0.15 * row)).darkened(0.12 * _rough(b, row + 7)), 0.6)
			above = below


## The same for both neighbours of a corner, 0 to 1.
static func _rough(p: Vector2, row: int) -> float:
	return fposmod(sin(snappedf(p.x, 0.01) * 12.99 + snappedf(p.y, 0.01) * 78.2 + row * 3.7) * 437.5, 1.0)


## A flat piece whose colour changes from its foot to its top.
func _blade(points: PackedVector3Array, low: Color, high: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_color(low if i < 2 else high)
		_tool.set_uv(Vector2(0, 0))
		_tool.set_normal(_frame.basis * Vector3(0, 0.55, 0.83))
		_tool.add_vertex(_frame * points[i])


## A low rise with grass on it. Several on top of each other make a hill that one simply walks up.
func knoll(half: float, top: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for level: Vector2 in [Vector2(-0.2, 1.04), Vector2(top * 0.6, 1.0), Vector2(top, 0.95)]:
		var ring: PackedVector3Array = []
		for i: int in 26:
			var out: Vector2 = Vector2.RIGHT.rotated(TAU * i / 26.0) * half * level.y
			ring.append(Vector3(out.x, level.x, out.y))
		rings.append(ring)
	for level: int in 2:
		for i: int in 26:
			var j: int = (i + 1) % 26
			_face([rings[level][i], rings[level][j], rings[level + 1][j], rings[level + 1][i]], EARTH.lerp(DRY_GRASS, 0.35 + level * 0.3).darkened(_rng.randf() * 0.06), 0.3)
	_face(rings[2], DRY_GRASS, 0.2)


## Straw on two sticks, in somebody's old coat.
func scarecrow(coat: Color, hat: Color) -> void:
	box(Vector3(-0.04, 0, -0.04), Vector3(0.04, 1.5, 0.04), WOOD, 0.7)
	box(Vector3(-0.72, 1.18, -0.035), Vector3(0.72, 1.26, 0.035), WOOD, 0.7)
	_cone(Vector3(0, 0.62, 0), 0.36, Vector3(0, 1.34, 0), 0.17, coat, 7)
	for side: float in [-1.0, 1.0]:
		_cone(Vector3(side * 0.16, 1.22, 0), 0.13, Vector3(side * 0.62, 1.18, 0), 0.10, coat.darkened(0.08), 6)
		_cone(Vector3(side * 0.62, 1.18, 0), 0.05, Vector3(side * 0.86, 1.10, 0), 0.10, RUSH, 5)
	_cone(Vector3(0, 0.34, 0), 0.30, Vector3(0, 0.70, 0), 0.16, RUSH, 7)
	_cone(Vector3(0, 1.34, 0), 0.13, Vector3(0, 1.62, 0), 0.15, RUSH.lightened(0.15), 7)
	if hat == RUSH:
		_cone(Vector3(0, 1.58, 0), 0.40, Vector3(0, 1.84, 0), 0.02, RUSH.darkened(0.12), 9)
	else:
		_cone(Vector3(0, 1.56, 0), 0.19, Vector3(0, 1.80, 0), 0.15, hat, 8)


## A mule, who has all the time in the world.
func mule() -> void:
	var hide: Color = Color("7a675a")
	_cone(Vector3(0, 0.98, -0.52), 0.27, Vector3(0, 1.0, 0.0), 0.33, hide, 8)
	_cone(Vector3(0, 1.0, 0.0), 0.33, Vector3(0, 1.03, 0.5), 0.26, hide, 8)
	_cone(Vector3(0, 1.10, 0.42), 0.21, Vector3(0, 1.52, 0.86), 0.12, hide, 7)
	_cone(Vector3(0, 1.56, 0.80), 0.135, Vector3(0, 1.28, 1.20), 0.085, hide.lightened(0.08), 7)
	_cone(Vector3(0, 1.30, 1.17), 0.09, Vector3(0, 1.22, 1.28), 0.08, Color("cdbfae"), 7)
	for side: float in [-1.0, 1.0]:
		_cone(Vector3(side * 0.06, 1.60, 0.80), 0.045, Vector3(side * 0.15, 1.92, 0.76), 0.012, hide, 5)
		for along: float in [-0.44, 0.40]:
			_cone(Vector3(side * 0.16, 0.86, along), 0.10, Vector3(side * 0.16, 0.42, along - 0.03), 0.055, hide, 6)
			_cone(Vector3(side * 0.16, 0.42, along - 0.03), 0.05, Vector3(side * 0.16, 0.0, along), 0.06, INK, 6)
	box(Vector3(-0.03, 1.14, 0.38), Vector3(0.03, 1.70, 0.62), INK, 0.4)
	_cone(Vector3(0, 1.08, -0.74), 0.04, Vector3(0, 0.52, -0.86), 0.07, INK, 5)
	box(Vector3(-0.36, 0.98, -0.24), Vector3(0.36, 1.36, 0.22), RED, 0.5)


## A round piece from one middle to another.
func _cone(from: Vector3, wide: float, to: Vector3, thin: float, paint: Color, sides: int) -> void:
	var up: Vector3 = (to - from).normalized()
	var a: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	var b: Vector3 = up.cross(a)
	var last: PackedVector3Array = []
	var low: PackedVector3Array = []
	for i: int in sides:
		var out: Vector3 = a * cos(TAU * i / sides) + b * sin(TAU * i / sides)
		low.append(from + out * wide)
		last.append(to + out * thin)
	for i: int in sides:
		var j: int = (i + 1) % sides
		_face([low[j], low[i], last[i], last[j]], paint.darkened(0.05 * (i % 2)), 0.6)
	_face(low, paint, 0.6)
	last.reverse()
	_face(last, paint, 0.6)


## A trunk that the river has left.
func driftwood() -> void:
	var last: PackedVector3Array = []
	for i: int in 6:
		var share: float = i / 5.0
		var middle: Vector3 = Vector3(lerpf(-1.3, 1.4, share), 0.16 + 0.10 * sin(share * 5.0), 0.16 * sin(share * 3.6))
		var r: float = lerpf(0.21, 0.07, share)
		var ring: PackedVector3Array = []
		for j: int in 6:
			ring.append(middle + Vector3(0, cos(TAU * j / 6.0), sin(TAU * j / 6.0)) * r)
		for j: int in (6 if i > 0 else 0):
			_face([last[j], last[(j + 1) % 6], ring[(j + 1) % 6], ring[j]], DRIFT.darkened(_rng.randf() * 0.16), 0.8)
		last = ring
	box(Vector3(-1.32, 0.02, -0.17), Vector3(-1.26, 0.34, 0.17), DRIFT.darkened(0.25))
	for one: Array in [[-0.3, 0.25, 0.5, 0.45], [0.5, 0.2, -0.45, 0.4]]:
		box(Vector3(one[0], one[1], minf(0.0, one[2])), Vector3(one[0] + 0.07, one[1] + 0.07, maxf(0.0, one[2])), DRIFT, 0.8)


func tower(half: Vector2, top: float) -> void:
	for x: float in [-half.x + 0.2, half.x - 0.2]:
		for z: float in [-half.y + 0.2, half.y - 0.2]:
			box(Vector3(x - 0.12, 0, z - 0.12), Vector3(x + 0.12, top, z + 0.12), WOOD, 1.0)
	for level: int in floori(top / 1.6):
		var y: float = 1.2 + level * 1.6
		box(Vector3(-half.x + 0.1, y, -half.y + 0.12), Vector3(half.x - 0.1, y + 0.12, -half.y + 0.24), WOOD, 0.8)
		box(Vector3(-half.x + 0.1, y, half.y - 0.24), Vector3(half.x - 0.1, y + 0.12, half.y - 0.12), WOOD, 0.8)
	deck(half, top, 5.0)


## A step of a tea hill: earth with grass on it, held by a low bank of stones.
func hill(half: Vector2, top: float) -> void:
	box(Vector3(-half.x, -0.4, -half.y), Vector3(half.x, top - 0.02, half.y), EARTH, 0.8)
	var across: int = maxi(roundi(half.x * 2.0 / 4.0), 1)
	for i: int in across:
		var a: float = lerpf(-half.x, half.x, float(i) / across)
		var b: float = lerpf(-half.x, half.x, float(i + 1) / across)
		_face([Vector3(a, top, -half.y), Vector3(b, top, -half.y), Vector3(b, top, half.y), Vector3(a, top, half.y)], TEA_GRASS.darkened(_rng.randf() * 0.07), 0.2)


## A row of tea, clipped round.
func hedge(half: Vector2, top: float, base: float) -> void:
	var parts: int = maxi(roundi(half.x * 2.0 / 1.5), 1)
	for i: int in parts:
		var a: float = lerpf(-half.x, half.x, float(i) / parts)
		var b: float = lerpf(-half.x, half.x, float(i + 1) / parts)
		var h: float = top * _rng.randf_range(0.93, 1.05)
		var paint: Color = TEA.lightened(_rng.randf() * 0.10)
		var low: float = lerpf(base, h, 0.62)
		box(Vector3(a + 0.03, base - 0.1, -half.y), Vector3(b - 0.03, low, half.y), paint.darkened(0.22), 0.7)
		box(Vector3(a + 0.12, low, -half.y * 0.72), Vector3(b - 0.12, h, half.y * 0.72), paint, 0.6, paint.lightened(0.14))


## Bricks, stacked with gaps so that the wind gets through.
func bricks(half: Vector2, top: float) -> void:
	var rows: int = maxi(roundi(top / 0.42), 1)
	for i: int in rows:
		var in_by: float = 0.07 * (i % 2)
		box(Vector3(-half.x + in_by, top * i / rows - (0.3 if i == 0 else 0.0), -half.y + in_by), Vector3(half.x - in_by, top * (i + 1) / rows - 0.05, half.y - in_by), CLAY.darkened(_rng.randf() * 0.16), 0.9)


## A great round kiln with its mouth to the south, where one looks in.
func kiln(half: float, top: float) -> void:
	boulder(half, top, CLAY.darkened(0.14), CLAY.darkened(0.05))
	box(Vector3(-half * 0.36, 0, half * 0.62), Vector3(half * 0.36, top * 0.52, half * 1.02), CLAY.darkened(0.3), 1.1)
	box(Vector3(-half * 0.22, 0, half * 1.0), Vector3(half * 0.22, top * 0.38, half * 1.05), Color("d9622e"), 0.5)
	box(Vector3(-half * 0.2, top * 0.9, -half * 0.2), Vector3(half * 0.2, top * 1.55, half * 0.2), CLAY.darkened(0.2), 1.0, INK)


## The side of a terrace in the land. Its top is ground like any other, see Place. "stone": a cliff instead of a bank with grass over the edge.
func level(half: Vector2, top: float, stone: bool = false) -> void:
	var corners: PackedVector2Array = [Vector2(-half.x, half.y), Vector2(half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)]
	for side: int in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var out: Vector2 = Vector2(0, 1).rotated(-side * PI * 0.5)
		var parts: int = maxi(roundi(from.distance_to(to) / (1.6 if stone else 2.6)), 1)
		var lean: PackedFloat32Array = []
		for i: int in parts + 1:
			lean.append(_rng.randf_range(0.1, 0.55 if stone else 0.3) if i > 0 and i < parts else 0.12)
		for i: int in parts:
			var a: Vector2 = from.lerp(to, float(i) / parts)
			var b: Vector2 = from.lerp(to, float(i + 1) / parts)
			var low_a: Vector2 = a + out * lean[i]
			var low_b: Vector2 = b + out * lean[i + 1]
			var paint: Color = (STONE.darkened(0.12) if stone else EARTH.lerp(DRY_GRASS, 0.25)).darkened(_rng.randf() * 0.14)
			_face([Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(low_b.x, -0.1, low_b.y), Vector3(low_a.x, -0.1, low_a.y)], paint, 0.8)
			if top > 0.6:  # where the edge breaks off
				var rim: float = _rng.randf_range(0.12, 0.3)
				_face([Vector3(a.x, top + 0.01, a.y), Vector3(b.x, top + 0.01, b.y), Vector3(b.x + out.x * 0.1, top - rim, b.y + out.y * 0.1), Vector3(a.x + out.x * 0.1, top - rim, a.y + out.y * 0.1)],
						MOSS.lerp(DRY_GRASS, _rng.randf() * 0.6) if not stone else STONE_TOP.darkened(0.1), 0.6)


## Sharpened trunks side by side, tied together.
func stakes(half: Vector2, top: float) -> void:
	var count: int = maxi(roundi(half.x * 2.0 / 0.42), 1)
	for i: int in count:
		var x: float = lerpf(-half.x, half.x, (i + 0.5) / count)
		var high: float = top * _rng.randf_range(0.92, 1.04)
		var paint: Color = WOOD.lightened(_rng.randf() * 0.16)
		box(Vector3(x - 0.18, -0.3, -0.18), Vector3(x + 0.18, high - 0.4, 0.18), paint, 0.9)
		_cone(Vector3(x, high - 0.4, 0), 0.2, Vector3(x, high, 0), 0.02, PLANK, 5)
	for y: float in [top * 0.3, top * 0.7]:
		box(Vector3(-half.x, y - 0.06, 0.16), Vector3(half.x, y + 0.06, 0.26), WOOD.darkened(0.2), 0.7)
