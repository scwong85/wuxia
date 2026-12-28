class_name InkMarks
extends Node3D
## Everything ink leaves behind: flying drops, stains and traces on the ground, and the shadow under each person.
## All of it is pooled in three meshes, so a hit costs no new nodes and no extra draw calls.

const DROPS: int = 14  ## in a normal splash
const SPLASHES: int = 30
const STAINS: int = 96
const SHADOWS: int = 80
const STAIN_LIFE: float = 5.5
const TRACE_LIFE: float = 3.2

## From RIPPLE on they are pictures in assets/textures/marks.png, painted by art/make_marks.py in this order.
enum Mark { BLOT, RING, FROST, RIPPLE, CRACK, ICE, TIDE, SLIT, DEEP, GAP, WIND, DUST, BROOM, HOLLOW, WINE, BARS, CRATER, FLAGS, SHADE, FLOWER,
	BOARD, SETTLE, GLOW, DARK, BRUSH, CLOUD, PINE, WEB, SURF }
const LIVES: Dictionary[Mark, float] = {Mark.BLOT: STAIN_LIFE, Mark.RING: 0.5, Mark.FROST: 3.0}

var _drops: InkPool
var _stains: InkPool
var _shadows: InkPool
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 7
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2(2, 2)
	Ink.material("stain").set_shader_parameter("sheet", preload("res://assets/textures/marks.png"))
	_shadows = _pool(flat, SHADOWS, "stain", 0)
	_stains = _pool(flat, STAINS, "stain", 1)
	_drops = _pool(quad, DROPS * SPLASHES, "splash", 2)
	_shadows.multimesh.visible_instance_count = 0


func _pool(shape: Mesh, count: int, kind: String, order: int) -> InkPool:
	var pool: InkPool = InkPool.new(shape, count, kind)
	pool.sorting_offset = order * 0.5 - 40.0 if kind == "stain" else 0.0
	add_child(pool)
	return pool


func clear() -> void:
	_drops.clear()
	_stains.clear()


func tick(time: float) -> void:
	_drops.tick(time)
	_stains.tick(time)


## "crack" and so on, as the data of a style names it. BLOT for a name that does not exist.
static func named(what: String) -> Mark:
	return Mark.get(what.to_upper(), Mark.BLOT) as Mark


## `tint` colours part of the drops; its alpha says how strongly. `strength` is 1 for a normal hit.
func splash(at: Vector3, direction: Vector3, time: float, tint: Color, strength: float = 1.0) -> void:
	for i: int in roundi(DROPS * strength * (0.6 if Settings.low_detail() else 1.0)):
		var speed: Vector3 = direction * _rng.randf_range(1.5, 6.5) * lerpf(1.0, strength, 0.5)
		speed += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.6), _rng.randf_range(-1, 1)) * 2.0
		_drop(at, speed, _rng.randf_range(0.03, 0.09) if i > 2 else _rng.randf_range(0.12, 0.2), time, tint, i % 3 == 0)
	stain(Vector3(at.x, maxf(at.y - 1.15, 0.0), at.z) + Vector3(direction.x, 0, direction.z) * _rng.randf_range(0.5, 1.1), _rng.randf_range(0.45, 0.9) * lerpf(1.0, strength, 0.5), time)


## A heavy blow on the ground: a stain, and drops thrown out all around. The stain covers little of it, so the ground stays to be seen.
func shock(at: Vector3, size: float, time: float, tint: Color, stained: float = 0.62) -> void:
	if stained > 0.0:
		stain(at, size * stained, time)
	for i: int in 26:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 26.0 + _rng.randf_range(-0.1, 0.1))
		_drop(at + out * size * 0.35 + Vector3(0, 0.1, 0), out * _rng.randf_range(2.0, 3.6) * sqrt(size) + Vector3(0, _rng.randf_range(1.5, 3.6), 0),
				_rng.randf_range(0.05, 0.16), time, tint, i % 3 == 0)


## Drops that rush towards a place instead of away from it.
func gather(at: Vector3, size: float, time: float, tint: Color) -> void:
	for i: int in 14:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 14.0) * size * _rng.randf_range(1.2, 1.9)
		_drop(at + out + Vector3(0, _rng.randf_range(0.2, 1.4), 0), -out * 2.4 + Vector3(0, 1.4, 0), _rng.randf_range(0.05, 0.12), time, tint, i % 4 != 0)


## Sparks that rise, all in colour.
func sparks(at: Vector3, size: float, time: float, tint: Color) -> void:
	for i: int in 18:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 18.0 + _rng.randf()) * size
		_drop(at + out * 0.2, out * _rng.randf_range(1.0, 2.6) + Vector3(0, _rng.randf_range(2.0, 5.5), 0), _rng.randf_range(0.05, 0.15), time, tint, true)


func _drop(at: Vector3, speed: Vector3, size: float, time: float, tint: Color, tinted: bool) -> void:
	_drops.put(Transform3D(speed, Vector3(0, 1, 0), Vector3(0, 0, 1), at), Color(time, _rng.randf_range(0.28, 0.6), size, _rng.randf() * 9.0),
			Color(tint, tint.a if tinted else 0.0))


func stain(at: Vector3, size: float, time: float, tint: Color = Color.TRANSPARENT, mark: Mark = Mark.BLOT) -> void:
	_lay(at, Basis(Vector3.UP, _rng.randf() * TAU), size, time, tint, mark, LIVES.get(mark, TRACE_LIFE), 0.45 if mark == Mark.BLOT else 0.8)


## A picture on the ground that points somewhere: cracks, tide lines, the bars of a gate.
func trace(mark: Mark, at: Vector3, way: Vector3, size: float, time: float, tint: Color, life: float = TRACE_LIFE, dark: float = 0.85) -> void:
	_lay(at, Basis(Vector3.UP, atan2(-way.x, -way.z)), size, time, tint, mark, life, dark)


func _lay(at: Vector3, turn: Basis, size: float, time: float, tint: Color, mark: Mark, life: float, dark: float) -> void:
	# Each stain lies a hair above the last, so two never flicker through each other.
	_stains.put(Transform3D(turn.scaled(Vector3(size, 1, size)), Vector3(at.x, at.y + 0.012 + _stains.next() * 0.0002, at.z)),
			Color(time, life, _rng.randf() * 9.0 + mark * 10.0, dark), tint)


func shadows(places: PackedVector3Array) -> void:
	var pool: MultiMesh = _shadows.multimesh
	pool.visible_instance_count = mini(places.size(), SHADOWS)
	for i: int in pool.visible_instance_count:
		pool.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.5)), places[i] + Vector3(0, 0.008, 0)))
		pool.set_instance_color(i, Color.TRANSPARENT)
		pool.set_instance_custom_data(i, Color(0, 0, i % 7, 0.42))
