class_name Breakables
extends Node3D
## What can be cut or broken in a place, from data/breakables.json: bamboo, jars, crates. Whole things stay in one batch, as
## all scenery does; only when one breaks do its pieces come to life in Debris.
## Every game of a party sees every blow, so each breaks the same things by itself and nothing has to be sent.

const CELL: float = 2.0
const LIE: float = 9.0  ## seconds until pieces are gone
const CUT: Color = Color("e9dfb4")
const TOPS: int = 40  ## poles that lie about at once, of each kind
const AT_ONCE: int = 4  ## things that break in one frame; the others follow in the next ones, like a wave
const HIDES: int = 2  ## things in one cell from which on they hide a person
const LANDED: float = 1.22  ## radians from upright at which a falling pole strikes whoever is under it
const SETS: int = 12  ## broken things of each kind whose pieces are there at once

static var _shapes: Dictionary[String, Array] = {}  ## kind -> what it breaks into, cut once

var debris: Debris
var broken: int = 0
var guide: Callable  ## (thing, way, from) -> {"way", "life"}: whoever knows better where a pole falls and how long it lies, see Stalks
var landed: Callable  ## (thing, way, piece, from) is called when a pole comes down
var cost: int = 0  ## microseconds of work, for scripts/breaking.gd
var _falling: Array[Array] = []  ## [thing, way, heavy, from] that are struck through and wait for their frame
var _tops: Array[Dictionary] = []  ## {piece, thing, way, from} of poles that have not come down yet
var _things: Array[Dictionary] = []  ## {kind, at, reach, left, batch, place in it, form}
var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
var _cover: Dictionary[Vector2i, int] = {}  ## how much stands in each cell that hides a person ("hides"), see cover()
var _cut: Dictionary[String, int] = {}  ## how many of a kind have been cut
var _meshes: Dictionary[String, Mesh] = {}
var _stumps: Dictionary[String, MultiMesh] = {}
var _pools: Dictionary[String, Array] = {}
var _leaves: Dictionary[String, Debris.Pool] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(terrain: Terrain) -> void:
	debris = Debris.new(terrain)
	add_child(debris)


static func about(kind: String) -> Dictionary:
	return StyleData.breakables().get(kind, {})


## Takes over a batch of whole things. A large place has several of one kind, and `most` says how many things there are in all.
func add(kind: String, batch: MultiMesh, spots: Array, most: int = 0) -> void:
	var data: Dictionary = about(kind)
	if not _meshes.has(kind):
		_meshes[kind] = batch.mesh
		_prepare(kind, data, maxi(most, spots.size()))
	for i: int in spots.size():
		var form: Transform3D = spots[i]
		var reach: float = float(data["reach"])
		var index: int = _things.size()
		_things.append({"kind": kind, "at": form.origin, "reach": reach, "left": int(data.get("hits", 1)), "batch": batch, "place": i, "form": form})
		if data.get("hides", false):
			_cover[_cell(form.origin)] = _cover.get(_cell(form.origin), 0) + 1
		var from: Vector2i = _cell(form.origin - Vector3(reach, 0, reach))
		var to: Vector2i = _cell(form.origin + Vector3(reach, 0, reach))
		for x: int in range(from.x, to.x + 1):
			for z: int in range(from.y, to.y + 1):
				var here: PackedInt32Array = _cells.get(Vector2i(x, z), PackedInt32Array())
				here.append(index)
				_cells[Vector2i(x, z)] = here


func _prepare(kind: String, data: Dictionary, most: int) -> void:
	var pieces: Array = _pieces(kind, _meshes[kind])
	var few: bool = Settings.low_detail()
	_pools[kind] = []
	if data["how"] == "cut":
		_stumps[kind] = _stand(pieces[0], mini(most, int(data.get("stumps", most))))
		_pools[kind].append(debris.pool(pieces[1], TOPS / 2 if few else TOPS, "canes" if data.get("straight", false) else "scenery"))
		if float(data.get("leaves", 0)) > 0.0:
			_leaves[kind] = debris.pool(_leaf(Color(str(data["leaf"]))), 60 if few else 140, "canes")
	else:
		for one: Array in pieces:
			_pools[kind].append(debris.pool(one[0], SETS / 2 if few else SETS))


## Whether somebody who stands here is hidden by what grows there.
func covers(at: Vector3) -> bool:
	return at.y < 0.8 and _cover.get(_cell(at), 0) >= HIDES


## The things of a kind that still stand within `reach` of a spot, by number.
func near(kind: String, at: Vector3, reach: float) -> PackedInt32Array:
	var made: PackedInt32Array = []
	var a: Vector2i = _cell(at - Vector3(reach, 0, reach))
	var b: Vector2i = _cell(at + Vector3(reach, 0, reach))
	for x: int in range(a.x, b.x + 1):
		for z: int in range(a.y, b.y + 1):
			for i: int in _cells.get(Vector2i(x, z), PackedInt32Array()):
				if _things[i]["kind"] == kind and int(_things[i]["left"]) > 0 and not made.has(i) and Fighter.flat(_things[i]["at"]).distance_to(Fighter.flat(at)) < reach:
					made.append(i)
	return made


func spot(index: int) -> Vector3:
	return _things[index]["at"]


## Stretches one thing a little, so that it seems to breathe.
func swell(index: int, share: float) -> void:
	var one: Dictionary = _things[index]
	if int(one["left"]) > 0:
		var form: Transform3D = one["form"]
		(one["batch"] as MultiMesh).set_instance_transform(one["place"], Transform3D(form.basis * Basis.from_scale(Vector3(1.0 + share * 0.7, 1.0 + share, 1.0 + share * 0.7)), form.origin))


func whole() -> int:
	return _things.size() - broken


## A blow passes: everything in its shape is struck once by this window.
func sweep(from: Fighter, window: Dictionary) -> void:
	var began: int = Time.get_ticks_usec()
	_sweep(from, window)
	cost += Time.get_ticks_usec() - began


func _sweep(from: Fighter, window: Dictionary) -> void:
	var move: Dictionary = window["move"]
	var shape: Dictionary = move["shape"]
	if _things.is_empty() or shape["type"] in ["throw", "spirits"]:
		return
	var far: float = float(shape.get("ahead", 0.0)) + float(shape.get("length", 0.0)) + float(shape.get("radius", 0.0)) + float(shape.get("width", 0.0)) + 0.5
	var facing: Vector3 = from.facing()
	var struck: Dictionary = window.get_or_add("things", {})
	var a: Vector2i = _cell(from.position - Vector3(far, 0, far))
	var b: Vector2i = _cell(from.position + Vector3(far, 0, far))
	for x: int in range(a.x, b.x + 1):
		for z: int in range(a.y, b.y + 1):
			for i: int in _cells.get(Vector2i(x, z), PackedInt32Array()):
				if struck.has(i):
					continue
				var one: Dictionary = _things[i]
				if int(one["left"]) <= 0 or absf((one["at"] as Vector3).y - from.position.y) > 2.2:
					continue
				if HitShapes.touches(shape, Fighter.flat(from.position), Fighter.flat(facing), Fighter.flat(one["at"]), one["reach"]):
					struck[i] = true
					strike(i, from, _away(from.position, one["at"], facing, 0.12 if about(one["kind"]).get("straight", false) else 0.6), bool(move.get("heavy", false)))


## A missile passes. It does not stop for these.
func pierce(at: Vector3, way: Vector3, from: Fighter) -> void:
	for i: int in _cells.get(_cell(at), PackedInt32Array()):
		var one: Dictionary = _things[i]
		if int(one["left"]) > 0 and absf((one["at"] as Vector3).y - at.y) < 2.2 and Fighter.flat(one["at"]).distance_to(Fighter.flat(at)) < float(one["reach"]):
			strike(i, from, way, false)


func strike(index: int, from: Fighter, way: Vector3, heavy: bool) -> void:
	var one: Dictionary = _things[index]
	one["left"] = int(one["left"]) - (3 if heavy else 1)
	if int(one["left"]) <= 0:
		_falling.append([one, way, heavy, from])
	else:
		Events.thing_struck.emit(one["kind"], one["at"], way, from, false)


func tick(delta: float, people: Array[Fighter]) -> void:
	var began: int = Time.get_ticks_usec()
	for i: int in mini(_falling.size(), AT_ONCE):
		var next: Array = _falling.pop_front()
		_break(next[0], next[1], next[2], next[3])
		if is_instance_valid(next[3]):
			Events.thing_struck.emit(next[0]["kind"], next[0]["at"], next[1], next[3], true)
	debris.tick(delta)
	_come_down()
	for who: Fighter in people:
		if who.heading().length() > 0.3 and who.state in [Fighter.Kind.FREE, Fighter.Kind.DODGE]:
			debris.kick(who.position, 0.45, who.heading() * 2.0)
	cost += Time.get_ticks_usec() - began


func _come_down() -> void:
	for i: int in range(_tops.size() - 1, -1, -1):
		var top: Dictionary = _tops[i]
		var piece: Debris.Piece = top["piece"]
		if piece.lean > LANDED or not piece.moving or piece.life <= 0.0:
			_tops.remove_at(i)
			if landed.is_valid():
				landed.call(top["thing"], top["way"], piece, top["from"] if is_instance_valid(top["from"]) else null)


## Stands again as it stood.
func grow(index: int) -> void:
	var one: Dictionary = _things[index]
	if int(one["left"]) <= 0:
		broken -= 1
		(one["batch"] as MultiMesh).set_instance_transform(one["place"], one["form"])
	one["left"] = int(about(one["kind"]).get("hits", 1))


## Gone without a sound, because something else has taken its place.
func clear_away(index: int) -> void:
	var one: Dictionary = _things[index]
	if int(one["left"]) > 0:
		broken += 1
		one["left"] = 0
		(one["batch"] as MultiMesh).set_instance_transform(one["place"], Transform3D(Basis.from_scale(Vector3.ZERO), one["form"].origin))


func stands(index: int) -> bool:
	return int(_things[index]["left"]) > 0


func _break(one: Dictionary, way: Vector3, heavy: bool, from: Variant = null) -> void:
	broken += 1
	var kind: String = one["kind"]
	var data: Dictionary = about(kind)
	var form: Transform3D = one["form"]
	if data.get("hides", false):
		_cover[_cell(form.origin)] -= 1
	var size: float = form.basis.x.length()
	(one["batch"] as MultiMesh).set_instance_transform(one["place"], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), form.origin - Vector3(0, 20, 0)))
	if data["how"] == "cut":
		var stumps: MultiMesh = _stumps[kind]
		stumps.set_instance_transform(_cut.get(kind, 0) % stumps.instance_count, form)  # where there are very many, the oldest go
		_cut[kind] = _cut.get(kind, 0) + 1
		stumps.visible_instance_count = mini(_cut[kind], stumps.instance_count)
		way = way.rotated(Vector3.UP, _rng.randf_range(-0.1, 0.1) if data.get("straight", false) else _rng.randf_range(-0.5, 0.5))
		if data.has("cell"):
			debris.land.canes.erase(Terrain.cane_cell(Vector2(form.origin.x, form.origin.z)))
		var told: Dictionary = guide.call(one, way, from) if guide.is_valid() else {}
		way = told.get("way", way)
		var top: Debris.Piece = Debris.Piece.new()
		top.at = form.origin + Vector3(0, float(data["at"]) * size, 0)
		top.turn_at_first = form.basis.orthonormalized()
		top.turn = top.turn_at_first
		top.size = size
		top.long = (_meshes[kind].get_aabb().size.y - float(data["at"])) * size
		top.axis = Vector3.UP.cross(way).normalized()
		top.spin = 0.5 if heavy else 0.25
		if data.get("straight", false):
			top.spin += 0.6
			top.quick = float(data.get("quick", 1.0))
		top.speed = way * (1.6 if heavy else 0.8)
		top.low = 0.06
		top.life = LIE + _rng.randf() * 2.0
		top.life = float(told.get("life", top.life))
		_pools[kind][0].add(top)
		if landed.is_valid() and data.get("straight", false):
			_tops.append({"piece": top, "thing": one, "way": way, "from": from})
		for i: int in (int(data.get("leaves", 0)) if _leaves.has(kind) else 0):
			var leaf: Debris.Piece = Debris.Piece.new()
			leaf.drifts = true
			leaf.at = top.at + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(1.0, 3.6) * size, _rng.randf_range(-0.6, 0.6))
			leaf.speed = way * _rng.randf_range(0.5, 2.5) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0, 1.5), _rng.randf_range(-1, 1))
			leaf.axis = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1, 1)).normalized()
			leaf.spin = _rng.randf_range(2.0, 6.0)
			leaf.life = _rng.randf_range(4.0, 6.0)
			_leaves[kind].add(leaf)
		return
	var pieces: Array = _pieces(kind, _meshes[kind])
	for i: int in pieces.size():
		var middle: Vector3 = form * (pieces[i][1] as Vector3)
		var out: Vector3 = middle - form.origin
		out.y = 0.0
		var bit: Debris.Piece = Debris.Piece.new()
		bit.at = middle
		bit.turn = form.basis.orthonormalized()
		bit.size = size
		bit.speed = way * _rng.randf_range(1.0, 3.4) * (1.5 if heavy else 1.0) + out.normalized() * _rng.randf_range(0.6, 1.8) + Vector3(0, _rng.randf_range(1.2, 3.6), 0)
		bit.axis = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
		bit.spin = _rng.randf_range(3.0, 11.0)
		var box: Vector3 = (pieces[i][0] as Mesh).get_aabb().size
		bit.low = minf(box.x, minf(box.y, box.z)) * 0.5 * size
		bit.life = LIE + _rng.randf() * 2.0
		_pools[kind][i].add(bit)


static func _pieces(kind: String, mesh: Mesh) -> Array:
	if not _shapes.has(kind):
		var data: Dictionary = about(kind)
		if data["how"] == "cut":
			var high: float = float(data["at"])
			var both: Array[ArrayMesh] = MeshCutter.split(mesh, Plane(Vector3.UP, high), CUT)
			_shapes[kind] = [both[0], MeshCutter.moved(both[1], Vector3(0, -high, 0))]
		else:
			_shapes[kind] = MeshCutter.shatter(mesh, 7, Color(str(data["dust"])))
	return _shapes[kind]


func _stand(mesh: Mesh, most: int) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = most
	many.visible_instance_count = 0
	many.custom_aabb = Debris.FAR
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = Ink.material("scenery")
	add_child(node)
	return many


## A bent leaf that is seen from both sides.
static func _leaf(paint: Color) -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: PackedVector3Array = [Vector3(-0.17, 0, 0), Vector3(0, 0.025, 0.045), Vector3(0.17, 0, 0), Vector3(0, 0.025, -0.045)]
	for face: Array in [[0, 1, 2], [0, 2, 3], [2, 1, 0], [3, 2, 0]]:
		for i: int in face:
			tool.set_color(paint)
			tool.set_uv(Vector2.ZERO)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(p[i])
	return tool.commit()


static func _away(from: Vector3, to: Vector3, facing: Vector3, share: float = 0.6) -> Vector3:
	var way: Vector3 = to - from
	way.y = 0.0
	way = way.normalized() * share + facing
	return way.normalized() if way.length() > 0.05 else facing


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))
