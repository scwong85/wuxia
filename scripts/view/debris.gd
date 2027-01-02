class_name Debris
extends Node3D
## Loose pieces that fall, bounce, roll and come to rest, without a physics engine: only what still moves costs anything.
## All pieces of one shape are drawn at once. When there are too many, the oldest go first.

const FALL: float = 15.0
const FAR: AABB = AABB(Vector3(-200, -12, -200), Vector3(400, 40, 400))

class Piece:
	var pool: Pool
	var at: Vector3
	var turn: Basis = Basis.IDENTITY
	var size: float = 1.0
	var speed: Vector3
	var axis: Vector3 = Vector3.RIGHT
	var spin: float = 0.0  ## radians a second
	var low: float = 0.1  ## its middle rests this high
	var life: float = 8.0  ## seconds, the last of them spent shrinking
	var moving: bool = true
	var long: float = 0.0  ## a pole of this length topples about its lower end
	var quick: float = 1.0  ## how much faster than it would it falls: nobody waits for a tall one
	var lean: float = 0.0  ## of a pole, from upright
	var drifts: bool = false  ## a leaf
	var sinks: bool = false  ## over a gorge, where there is no ground
	var turn_at_first: Basis = Basis.IDENTITY  ## of a pole


## One shape, drawn as many times as there are pieces of it.
class Pool:
	var many: MultiMesh = MultiMesh.new()
	var most: int
	var pieces: Array[Piece] = []

	func _init(owner: Node3D, mesh: Mesh, limit: int, paint: String) -> void:
		most = limit
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = limit
		many.visible_instance_count = 0
		many.custom_aabb = FAR
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = Ink.material(paint)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner.add_child(node)

	func add(piece: Piece) -> void:
		if pieces.size() >= most:
			drop(0)
		piece.pool = self
		pieces.append(piece)
		many.visible_instance_count = pieces.size()
		draw(pieces.size() - 1)

	func drop(index: int) -> void:
		pieces[index] = pieces[-1]
		pieces.pop_back()
		many.visible_instance_count = pieces.size()
		if index < pieces.size():
			draw(index)

	func draw(index: int) -> void:
		var one: Piece = pieces[index]
		many.set_instance_transform(index, Transform3D(one.turn.scaled(Vector3.ONE * one.size * clampf(one.life, 0.001, 1.0)), one.at))


var land: Terrain
var pools: Array[Pool] = []
var _odd: bool = false


func _init(terrain: Terrain) -> void:
	land = terrain


func pool(mesh: Mesh, limit: int, paint: String = "scenery") -> Pool:
	var made: Pool = Pool.new(self, mesh, limit, paint)
	pools.append(made)
	return made


func count() -> int:
	return pools.reduce(func(sum: int, one: Pool) -> int: return sum + one.pieces.size(), 0)


func moving() -> int:
	return pools.reduce(func(sum: int, one: Pool) -> int: return sum + one.pieces.filter(func(piece: Piece) -> bool: return piece.moving).size(), 0)


## Leaves move only in every second frame, half of them in each: nobody sees it, and they are the most.
func tick(delta: float) -> void:
	_odd = not _odd
	for one: Pool in pools:
		for i: int in range(one.pieces.size() - 1, -1, -1):
			var piece: Piece = one.pieces[i]
			piece.life -= delta
			if piece.life <= 0.0:
				one.drop(i)
				continue
			if piece.moving:
				if piece.long > 0.0:
					_topple(piece, delta)
				elif piece.drifts:
					if (i % 2 == 0) == _odd:
						continue
					_drift(piece, delta * 2.0)
				else:
					_fly(piece, delta)
				one.draw(i)
			elif piece.life < 1.0:
				one.draw(i)


## Pushes what lies loose at this place.
func kick(at: Vector3, reach: float, push: Vector3) -> void:
	for one: Pool in pools:
		for piece: Piece in one.pieces:
			if piece.long == 0.0 and not piece.drifts and absf(piece.at.x - at.x) < reach and absf(piece.at.z - at.z) < reach and absf(piece.at.y - at.y) < 1.0:
				var out: Vector3 = Vector3(piece.at.x - at.x, 0, piece.at.z - at.z).normalized()
				piece.speed = push * randf_range(0.5, 0.9) + out * 0.8 + Vector3(0, randf_range(0.8, 1.8), 0)
				piece.spin = randf_range(4.0, 9.0)
				piece.moving = true


func _fly(piece: Piece, delta: float) -> void:
	piece.speed.y -= FALL * delta
	piece.at += piece.speed * delta
	piece.turn = Basis(piece.axis, piece.spin * delta) * piece.turn
	if piece.speed.y >= 0.0 or piece.sinks:
		return
	var floor_at: float = land.surface(Vector2(piece.at.x, piece.at.z), piece.at.y)
	if floor_at < -100.0:
		piece.life = minf(piece.life, 1.5)  # over the edge
	elif piece.at.y < floor_at + piece.low:
		piece.at.y = floor_at + piece.low
		piece.speed.y *= -0.34
		piece.speed.x *= 0.62
		piece.speed.z *= 0.62
		# It rolls the way it slides.
		piece.axis = Vector3(piece.speed.z, 0.001, -piece.speed.x).normalized()
		piece.spin = Vector2(piece.speed.x, piece.speed.z).length() / maxf(piece.low, 0.05) * 0.7
		if piece.speed.length() < 0.7:
			piece.moving = false


func _drift(piece: Piece, delta: float) -> void:
	piece.speed.y = maxf(piece.speed.y - 6.0 * delta, -1.1)
	piece.speed.x *= 1.0 - 1.4 * delta
	piece.speed.z *= 1.0 - 1.4 * delta
	var sway: float = sin(piece.life * 5.0 + piece.spin) * 0.7
	piece.at += (piece.speed + piece.axis * sway) * delta
	piece.turn = Basis(piece.axis, piece.spin * delta) * piece.turn
	if piece.at.y < 0.03:
		piece.at.y = 0.03
		piece.turn = Basis(Vector3.UP, piece.spin)
		piece.moving = false


## A pole falls over like one: slowly at first, then its lower end slips off the stump, and the tip bounces.
func _topple(piece: Piece, delta: float) -> void:
	var way: Vector3 = piece.axis.cross(Vector3.UP)  # towards which it falls
	piece.spin += piece.quick * 1.5 * FALL / piece.long * sin(maxf(piece.lean, 0.06)) * delta
	piece.lean += piece.spin * delta
	if piece.lean > 0.35:
		piece.speed.y -= FALL * delta
	piece.at += piece.speed * delta
	var floor_at: float = maxf(land.surface(Vector2(piece.at.x, piece.at.z), piece.at.y), 0.0) + piece.low
	if piece.at.y < floor_at:
		piece.at.y = floor_at
		piece.speed = Vector3(piece.speed.x * 0.5, 0, piece.speed.z * 0.5)
	# Its middle comes to lie on whatever is there, such as a roof.
	var middle: Vector3 = piece.at + way * piece.long * 0.55
	var under: float = land.surface(Vector2(middle.x, middle.z), piece.at.y + piece.long * 0.55 * maxf(cos(piece.lean), 0.0) + 0.3)
	var most: float = acos(clampf((maxf(under, 0.0) + piece.low - piece.at.y) / (piece.long * 0.55), 0.0, 0.95))
	if piece.lean >= most:
		piece.lean = most
		if absf(piece.spin) < 0.6:
			piece.moving = false
		piece.spin *= -0.22
	piece.turn = Basis(piece.axis, piece.lean) * piece.turn_at_first
