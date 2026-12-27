class_name MeshCutter
## Cuts a mesh in two along a plane and closes both halves. Made for the simple meshes of the scenery: each closed part that
## the plane meets should be convex there, as a stalk or a jar is.


## [what lies under the plane, what lies over it]; null for an empty half. `fresh` is the paint of the cut.
static func split(mesh: ArrayMesh, plane: Plane, fresh: Color) -> Array[ArrayMesh]:
	var from: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var paints: PackedColorArray = from[Mesh.ARRAY_COLOR]
	var lines: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var tools: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	var filled: Array[bool] = [false, false]
	var rim: Array[PackedVector3Array] = []
	for tool: SurfaceTool in tools:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(0, order.size(), 3):
		var corners: Array[Array] = []
		for j: int in 3:
			var k: int = order[i + j]
			corners.append([points[k], normals[k], paints[k], lines[k]])
		var met: PackedVector3Array = []
		for side: int in 2:
			var kept: Array[Array] = []
			for j: int in 3:
				var a: Array = corners[j]
				var b: Array = corners[(j + 1) % 3]
				var here: float = plane.distance_to(a[0]) * (1.0 if side == 1 else -1.0)
				var there: float = plane.distance_to(b[0]) * (1.0 if side == 1 else -1.0)
				if here >= 0.0:
					kept.append(a)
				if here * there < 0.0:
					var share: float = here / (here - there)
					var middle: Array = []
					for part: int in 4:
						middle.append(lerp(a[part], b[part], share))
					kept.append(middle)
					if side == 0:
						met.append(middle[0])
			for j: int in range(1, kept.size() - 1):
				filled[side] = true
				for one: Array in [kept[0], kept[j], kept[j + 1]]:
					_add(tools[side], one[0], one[1], one[2], one[3])
		if met.size() == 2:
			rim.append(met)
	if not filled[0] or not filled[1]:
		return [mesh if filled[0] else null, mesh if filled[1] else null]
	for loop: Array in _loops(rim):
		_close(loop, plane, fresh, tools)
	return [tools[0].commit(), tools[1].commit()]


## The edges of the cut, sorted by the closed part that they belong to.
static func _loops(rim: Array[PackedVector3Array]) -> Array[Array]:
	var loops: Array[Array] = []
	var ends: Dictionary[Vector3i, int] = {}  ## a corner, a tenth of a millimetre wide -> its loop
	for edge: PackedVector3Array in rim:
		var a: Vector3i = Vector3i((edge[0] * 10000.0).round())
		var b: Vector3i = Vector3i((edge[1] * 10000.0).round())
		var to: int = ends.get(a, ends.get(b, -1))
		if to < 0:
			to = loops.size()
			loops.append([])
		var other: int = ends.get(b, to)
		if other != to:
			loops[to].append_array(loops[other])
			loops[other] = []
			for corner: Vector3i in ends:
				if ends[corner] == other:
					ends[corner] = to
		loops[to].append(edge)
		ends[a] = to
		ends[b] = to
	return loops


static func _close(loop: Array, plane: Plane, fresh: Color, tools: Array[SurfaceTool]) -> void:
	var centre: Vector3 = Vector3.ZERO
	for edge: PackedVector3Array in loop:
		centre += (edge[0] + edge[1]) * 0.5 / loop.size()
	for edge: PackedVector3Array in loop:
		for side: int in 2:
			var out: Vector3 = plane.normal * (1.0 if side == 0 else -1.0)
			var right: bool = (centre - edge[0]).cross(edge[1] - edge[0]).dot(out) > 0.0
			for p: Vector3 in [edge[0], edge[1] if right else centre, centre if right else edge[1]]:
				_add(tools[side], p, out, fresh, Vector2(0, 0.5))


## Breaks a mesh into about `count` pieces. Returns [mesh around its own middle, where that middle was] for each.
static func shatter(mesh: ArrayMesh, count: int, fresh: Color, luck: int = 3) -> Array[Array]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = luck
	var parts: Array[ArrayMesh] = [mesh]
	for turn: int in count * 3:
		if parts.size() >= count:
			break
		parts.sort_custom(func(a: ArrayMesh, b: ArrayMesh) -> bool: return a.get_aabb().size.length() > b.get_aabb().size.length())
		var box: AABB = parts[0].get_aabb()
		# Across its longest side, a little aslant.
		var way: Vector3 = Vector3.ZERO
		way[box.get_longest_axis_index()] = 1.0
		way = (way + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))).normalized()
		var both: Array[ArrayMesh] = split(parts[0], Plane(way, box.get_center() + box.size * rng.randf_range(-0.1, 0.1)), fresh)
		if both[0] != null and both[1] != null:
			parts.remove_at(0)
			parts.append_array(both)
	var made: Array[Array] = []
	for part: ArrayMesh in parts:
		var middle: Vector3 = part.get_aabb().get_center()
		made.append([moved(part, -middle), middle])
	return made


static func moved(mesh: ArrayMesh, by: Vector3) -> ArrayMesh:
	var from: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		points[i] += by
	from[Mesh.ARRAY_VERTEX] = points
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, from)
	return made


static func _add(tool: SurfaceTool, at: Vector3, normal: Vector3, paint: Color, line: Vector2) -> void:
	tool.set_normal(normal)
	tool.set_color(paint)
	tool.set_uv(line)
	tool.add_vertex(at)
