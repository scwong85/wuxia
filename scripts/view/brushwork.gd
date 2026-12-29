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
const DRIFT: Color = Color("a8967c")
const MOSS: Color = Color("8d9871")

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


func house(half: Vector2, eave: float, ridge: float, storeys: int = 1) -> void:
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
			box(Vector3(-body.x - 0.35, low - 0.28, -body.y - 0.35), Vector3(body.x + 0.35, low - 0.12, body.y + 0.35), TILE, 1.0)
	box(Vector3(-body.x - 0.1, eave - 0.22, -body.y - 0.1), Vector3(body.x + 0.1, eave + 0.05, body.y + 0.1), WOOD, 0.8)
	roof(half, eave, ridge)


## A garden wall with a tiled cap.
func wall(half: Vector2, top: float) -> void:
	box(Vector3(-half.x, 0, -half.y * 0.7), Vector3(half.x, top - 0.25, half.y * 0.7), WALL, 0.9)
	box(Vector3(-half.x, 0, -half.y * 0.78), Vector3(half.x, 0.35, half.y * 0.78), STONE, 0.9)
	box(Vector3(-half.x, top - 0.3, -half.y), Vector3(half.x, top - 0.12, half.y), INK, 1.0)
	box(Vector3(-half.x, top - 0.12, -half.y * 0.6), Vector3(half.x, top, half.y * 0.6), TILE, 1.0)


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
