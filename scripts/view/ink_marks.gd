class_name InkMarks
extends Node3D
## Everything ink leaves behind: flying drops, stains on the ground and the shadow under each person.
## All of it is pooled in three meshes, so a hit costs no new nodes and no extra draw calls.

const DROPS: int = 14  ## in a normal splash
const SPLASHES: int = 30
const STAINS: int = 64
const SHADOWS: int = 80
const STAIN_LIFE: float = 5.5

var _drops: MultiMesh
var _stains: MultiMesh
var _shadows: MultiMesh
var _next_drop: int = 0
var _next_stain: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 7
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2(2, 2)
	_shadows = _pool(flat, SHADOWS, "stain", 0)
	_stains = _pool(flat, STAINS, "stain", 1)
	_drops = _pool(quad, DROPS * SPLASHES, "splash", 2)
	_shadows.visible_instance_count = 0
	clear()


func _pool(shape: Mesh, count: int, kind: String, order: int) -> MultiMesh:
	var pool: MultiMesh = MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_custom_data = true
	pool.use_colors = true
	pool.mesh = shape
	pool.instance_count = count
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = pool
	node.material_override = Ink.material(kind)
	node.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 12, 120))
	node.sorting_offset = order * 0.5 - 40.0 if kind == "stain" else 0.0
	add_child(node)
	return pool


func clear() -> void:
	for i: int in _drops.instance_count:
		_drops.set_instance_custom_data(i, Color(-100, 1, 0, 0))
	for i: int in _stains.instance_count:
		_stains.set_instance_custom_data(i, Color(-100, 1, 0, 0))


func tick(time: float) -> void:
	Ink.material("splash").set_shader_parameter("clock", time)
	Ink.material("stain").set_shader_parameter("clock", time)


## `tint` colours part of the drops; its alpha says how strongly. `strength` is 1 for a normal hit.
func splash(at: Vector3, direction: Vector3, time: float, tint: Color, strength: float = 1.0) -> void:
	for i: int in roundi(DROPS * strength * (0.6 if Settings.low_detail() else 1.0)):
		var speed: Vector3 = direction * _rng.randf_range(1.5, 6.5) * lerpf(1.0, strength, 0.5)
		speed += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.2, 1.6), _rng.randf_range(-1, 1)) * 2.0
		_drop(at, speed, _rng.randf_range(0.03, 0.09) if i > 2 else _rng.randf_range(0.12, 0.2), time, tint, i % 3 == 0)
	stain(Vector3(at.x, maxf(at.y - 1.15, 0.0), at.z) + Vector3(direction.x, 0, direction.z) * _rng.randf_range(0.5, 1.1), _rng.randf_range(0.45, 0.9) * lerpf(1.0, strength, 0.5), time)


## A heavy blow on the ground: a large stain, and drops thrown out all around.
func shock(at: Vector3, size: float, time: float, tint: Color) -> void:
	stain(at, size, time)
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
	_drops.set_instance_transform(_next_drop, Transform3D(speed, Vector3(0, 1, 0), Vector3(0, 0, 1), at))
	_drops.set_instance_custom_data(_next_drop, Color(time, _rng.randf_range(0.28, 0.6), size, _rng.randf() * 9.0))
	_drops.set_instance_color(_next_drop, Color(tint, tint.a if tinted else 0.0))
	_next_drop = (_next_drop + 1) % _drops.instance_count


enum Mark { BLOT, RING, FROST }


func stain(at: Vector3, size: float, time: float, tint: Color = Color.TRANSPARENT, mark: Mark = Mark.BLOT) -> void:
	# Each stain lies a hair above the last, so two never flicker through each other.
	var turn: Basis = Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, 1, size))
	_stains.set_instance_transform(_next_stain, Transform3D(turn, Vector3(at.x, at.y + 0.012 + _next_stain * 0.0002, at.z)))
	_stains.set_instance_custom_data(_next_stain, Color(time, {Mark.BLOT: STAIN_LIFE, Mark.RING: 0.5, Mark.FROST: 3.0}[mark], _rng.randf() * 9.0 + mark * 11.0, 0.45 if mark == Mark.BLOT else 0.8))
	_stains.set_instance_color(_next_stain, tint)
	_next_stain = (_next_stain + 1) % _stains.instance_count


func shadows(places: PackedVector3Array) -> void:
	_shadows.visible_instance_count = mini(places.size(), SHADOWS)
	for i: int in _shadows.visible_instance_count:
		_shadows.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.5)), places[i] + Vector3(0, 0.008, 0)))
		_shadows.set_instance_color(i, Color.TRANSPARENT)
		_shadows.set_instance_custom_data(i, Color(0, 0, i % 7, 0.42))
