class_name Person
extends Node3D
## A character's body: the shared skeleton, one mesh from people.glb and its clips.
## The owner moves its clock with tick(), so each body can later be slowed or stopped on its own.

const MODEL: PackedScene = preload("res://assets/characters/people.glb")
const POSES: PackedScene = preload("res://assets/characters/poses.glb")  ## what they do when nobody fights
const EASY: PackedStringArray = ["sit", "eat", "drink", "write", "sit_floor", "hands_back", "hands_sleeves", "arms_folded", "hand_on_hip", "talk", "hold_low", "hold_tall"]
const GESTURES: PackedStringArray = ["point", "give", "wave", "nod", "bow", "tell"]  ## each also with "_tall", for a long weapon in the right hand; see Acting
const SEATED: PackedStringArray = ["sit", "eat", "drink", "write"]  ## on a stool
const IN_HAND: Dictionary[String, String] = {"eat": "sticks", "drink": "cup", "write": "brush"}
const SEAT: float = 0.44  ## height of a stool, as in art/blender/build_poses.py
const GUARDS: String = "Guards"  ## 铁护手 and 铁护腿: a weapon that is worn on the arms and legs and not held
const ARM: Vector2 = Vector2(1.441, -0.066)  ## height and depth of the arms in the pose in which people.glb is made
const KEPT: int = 16  ## bodies with tied sleeves that are remembered
const LOOPS: PackedStringArray = ["idle", "sword_idle", "fist_idle", "cloud_idle", "sabre_idle", "spear_idle", "dagger_idle", "knife_idle", "wind_idle", "kick_idle", "staff_idle", "fan_idle", "needle_idle", "lamp_idle", "bow_idle", "run", "walk", "graze", "tug"]

static var _weapons: Dictionary[String, Mesh] = {}
static var _clips: PackedStringArray = []
static var _guards_skin: Skin
static var _tied: Dictionary[Mesh, Mesh] = {}

var iron: MeshInstance3D  ## what is worn as a weapon, see GUARDS
var body: MeshInstance3D
var held: MeshInstance3D  ## the weapon in the hand; hidden when there is none, or when it is part of the body
var other: MeshInstance3D  ## its twin in the left hand; only a few weapons have one
var tip: float = 0.98  ## metres from the grip to its point
var skeleton: Skeleton3D
var player: AnimationPlayer
var step: float = 0.0  ## seconds between animation updates; 0 updates every frame
var flash: float = 0.0
var _glazed: float = 0.0
var _waiting: float = 0.0
var beast: bool = false  ## an animal from beasts.glb, see Beast
var _late: float = 0.0  ## how far an animal's body is still behind its turn
var _grip: int
var _weapon: String = ""
var _loose: Mesh  ## the body with its sleeves as they were sewn
var _shown: Dictionary = {}  ## the equipment that can be seen
var _carried: MeshInstance3D  ## see carry()
var _left: int = -1
var _stool: MeshInstance3D  ## see live()
var _tool: BoneAttachment3D


## `kind` is a mesh in people.glb or beasts.glb.
func _init(kind: String, weapon: String = "") -> void:
	beast = Beast.is_one(kind)
	var model: Node = Beast.model(kind) if beast else MODEL.instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D")[0]
	player = model.find_children("*", "AnimationPlayer")[0]
	if not beast:
		_learn_poses(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip: String in LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_grip = skeleton.find_bone("weapon.R")
	for found: Node in model.find_children("*", "MeshInstance3D"):
		var piece: MeshInstance3D = found
		if piece.name == kind:
			body = piece
			_loose = piece.mesh
			_paint(piece)
		else:
			piece.free()
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(hand)
	hand.bone_idx = _grip
	held = MeshInstance3D.new()
	hand.add_child(held)
	_paint(held)
	wield(weapon)


## All bodies share one library of clips, so the first one brings the poses for all.
static func _learn_poses(all: AnimationPlayer) -> void:
	var library: AnimationLibrary = all.get_animation_library("")
	if library.has_animation(EASY[0]):
		return
	var model: Node = POSES.instantiate()
	var bones: String = str(library.get_animation("idle").track_get_path(0)).get_slice(":", 0)
	var from: AnimationPlayer = model.find_children("*", "AnimationPlayer")[0]
	var all_of_them: PackedStringArray = EASY + PackedStringArray(["walk"]) + GESTURES
	for clip: String in GESTURES:
		all_of_them.append(clip + "_tall")
	for clip: String in all_of_them:
		var pose: Animation = from.get_animation(clip).duplicate()
		for i: int in pose.get_track_count():
			pose.track_set_path(i, bones + ":" + str(pose.track_get_path(i)).get_slice(":", 1))
		pose.loop_mode = Animation.LOOP_NONE if GESTURES.has(clip.trim_suffix("_tall")) else Animation.LOOP_LINEAR
		library.add_animation(clip, pose)
	model.free()


## Takes up a clip of daily life with all that belongs to it: a stool, chopsticks, a cup. Weapons are put away, unless it is a pose with one.
func live(clip: String, blend: float = 0.0, speed: float = 1.0, seat: String = "stool") -> void:
	play(clip, blend, speed)
	if beast:
		return
	if EASY.has(clip) and not clip.begins_with("hold"):
		wield("")
	if SEATED.has(clip) and _stool == null:
		_stool = MeshInstance3D.new()
		_stool.mesh = _small_thing(seat)
		_paint(_stool)
		add_child(_stool)
	if _stool != null:
		_stool.visible = SEATED.has(clip)
	if _tool != null:
		_tool.queue_free()
		_tool = null
	if IN_HAND.has(clip):
		_tool = BoneAttachment3D.new()
		skeleton.add_child(_tool)
		_tool.bone_idx = _grip
		var small: MeshInstance3D = MeshInstance3D.new()
		small.mesh = _small_thing(IN_HAND[clip])
		_paint(small)
		_tool.add_child(small)
	if clip == "eat" and _carried == null:
		carry("bowl")


## Where a body with this clip belongs: a stool stands on the ground, and not on the bench or the table next to it.
## "high": on top of what stands there, or a number: not higher than that, so that a roof over the place does not count.
static func place_for(clip: String, at: Vector2, high: Variant = false) -> Vector3:
	if high is float or high is int:
		return Vector3(at.x, maxf(Fighter.land.surface(at, float(high)), 0.0), at.y)
	if SEATED.has(clip) and not high:
		return Vector3(at.x, maxf(Fighter.land.surface(at, SEAT - 0.04), 0.0), at.y)
	return Fighter.land.footing(at, 9.0 if high else 0.6)


## Something small on the left hand, always upright: "book" or "bowl".
func carry(what: String) -> void:
	_carried = MeshInstance3D.new()
	_carried.mesh = _small_thing(what)
	_paint(_carried)
	add_child(_carried)
	_left = skeleton.find_bone("DEF-hand.L")


## Something on the head that does not belong there, such as a "pot".
func put_on(what: String) -> void:
	var there: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(there)
	there.bone_idx = skeleton.find_bone("DEF-head")
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.mesh = _small_thing(what)
	thing.position = Vector3(0, 0.13, 0.02)
	_paint(thing)
	there.add_child(thing)


## The arm bends, whatever the clip does with it.
func _hold_up() -> void:
	if not IN_HAND.has(player.assigned_animation):
		_point("DEF-upper_arm.L", Vector3(0.28, -1.0, 0.12))
		_point("DEF-forearm.L", Vector3(-0.35, 0.18, 1.0))
	var hand: Transform3D = skeleton.get_bone_global_pose(_left)
	_carried.position = skeleton.transform * (hand.origin + hand.basis.y.normalized() * 0.09) + Vector3(0, 0.03, 0)


func _point(bone_name: String, way: Vector3) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var now: Basis = skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var up: Basis = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(bone, (up.inverse() * Basis(Quaternion(now.y, way.normalized())) * now).get_rotation_quaternion())


static func _small_thing(what: String) -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if what == "book":  # open, with its spine down
		for side: float in [-1.0, 1.0]:
			var lies: Transform3D = Transform3D(Basis(Vector3.BACK, side * 0.32).rotated(Vector3.RIGHT, 0.5), Vector3(side * 0.082, 0.05, 0.06))
			_block(tool, lies, Vector3(0.17, 0.012, 0.23), Color(0.20, 0.29, 0.40))
			_block(tool, lies * Transform3D(Basis.IDENTITY, Vector3(0, 0.014, 0)), Vector3(0.155, 0.018, 0.21), Color(0.90, 0.86, 0.75))
	elif what == "stool":
		var wood: Color = Color(0.47, 0.33, 0.22)
		_block(tool, Transform3D(Basis.IDENTITY, Vector3(0, SEAT - 0.03, 0)), Vector3(0.42, 0.06, 0.34), wood.lightened(0.12))
		for x: float in [-0.16, 0.16]:
			for z: float in [-0.12, 0.12]:
				_block(tool, Transform3D(Basis.IDENTITY, Vector3(x, SEAT * 0.5 - 0.03, z)), Vector3(0.055, SEAT - 0.06, 0.055), wood)
	elif what == "sack":
		for i: int in 3:
			_block(tool, Transform3D(Basis(Vector3.UP, 0.12 * (i - 1)), Vector3(0, SEAT * (0.25 + 0.25 * i), 0)), Vector3(0.86 - 0.1 * absi(i - 1), SEAT * 0.5, 0.62 - 0.08 * absi(i - 1)), Color(0.80, 0.70, 0.50).darkened(0.05 * i))
	elif what == "pot":  # upside down, for a head
		for i: int in 8:
			var turn: Basis = Basis(Vector3.UP, TAU * i / 8.0)
			_block(tool, Transform3D(turn * Basis(Vector3.RIGHT, -0.16), turn * Vector3(0, 0.12, 0.155)), Vector3(0.15, 0.22, 0.03), Color(0.24, 0.23, 0.25).lightened(0.04 * (i % 2)))
			_block(tool, Transform3D(turn, turn * Vector3(0, 0.235, 0.07)), Vector3(0.13, 0.03, 0.16), Color(0.30, 0.29, 0.31))
	elif what == "bricks":
		for i: int in 4:
			_block(tool, Transform3D(Basis.IDENTITY, Vector3(0.03 * (i % 2), SEAT * (i + 0.5) / 4.0, 0)), Vector3(0.78, SEAT / 4.0 - 0.012, 0.5), Color(0.62, 0.27, 0.19).darkened(0.08 * (i % 2)))
	elif what == "sticks":
		for x: float in [-0.012, 0.012]:
			_block(tool, Transform3D(Basis(Vector3.BACK, x * 3.0), Vector3(x, 0.10, 0)), Vector3(0.012, 0.27, 0.012), Color(0.55, 0.20, 0.14))
	elif what == "brush":
		_block(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.016, 0.24, 0.016), Color(0.62, 0.47, 0.28))
		_block(tool, Transform3D(Basis.IDENTITY, Vector3(0, -0.14, 0)), Vector3(0.026, 0.05, 0.026), Color(0.12, 0.11, 0.12))
	elif what == "cup":
		_block(tool, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(0.085, 0.08, 0.085), Color(0.86, 0.87, 0.82))
	else:
		var last: Vector2 = Vector2(0.045, 0.0)
		for ring: Vector2 in [Vector2(0.05, 0.02), Vector2(0.10, 0.06), Vector2(0.135, 0.115), Vector2(0.12, 0.108), Vector2(0.0, 0.112)]:
			var ink: Color = Color(0.88, 0.80, 0.58) if ring.x == 0.0 else Color(0.30, 0.42, 0.52)
			for i: int in 14:
				var a: Vector3 = Vector3(sin(TAU * i / 14.0), 0, cos(TAU * i / 14.0))
				var b: Vector3 = Vector3(sin(TAU * (i + 1) / 14.0), 0, cos(TAU * (i + 1) / 14.0))
				_face(tool, [a * last.x + Vector3.UP * last.y, a * ring.x + Vector3.UP * ring.y, b * ring.x + Vector3.UP * ring.y, b * last.x + Vector3.UP * last.y], ink)
			last = ring
	return tool.commit()


static func _block(tool: SurfaceTool, at: Transform3D, size: Vector3, ink: Color) -> void:
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var out: Vector3 = Vector3.ZERO
			out[axis] = side
			var u: Vector3 = Vector3(out.y, out.z, out.x)
			var v: Vector3 = out.cross(u)
			var corners: Array[Vector3] = []
			for one: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				corners.append(at * ((out + u * one.x + v * one.y) * size * 0.5))
			_face(tool, corners, ink)


## Four corners, clockwise when seen from outside.
static func _face(tool: SurfaceTool, corners: Array, ink: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(ink)
		tool.set_uv(Vector2(0.0, 0.5))
		tool.set_normal(((corners[2] - corners[0]) as Vector3).cross(corners[1] - corners[0]).normalized())
		tool.add_vertex(corners[i])


## Takes a weapon from people.glb into the hand; "" empties it. `twin` puts the same into the left hand.
func wield(weapon: String, length: float = 0.98, twin: bool = false) -> void:
	held.visible = weapon != "" and weapon != GUARDS
	_strap_on(weapon == GUARDS)
	if twin and other == null:
		_grow_left()
	if other != null:
		other.visible = twin
	tip = length
	_weapon = weapon
	if held.visible:
		held.mesh = Outfit.weapon(weapon, _shown)
		if twin:
			other.mesh = held.mesh


## Puts the iron on or off. It bends with the arms and legs, and the sleeves are tied under it.
func _strap_on(on: bool) -> void:
	if beast:
		return
	if on:
		if iron == null:
			iron = MeshInstance3D.new()
			body.get_parent().add_child(iron)
			iron.skeleton = body.skeleton
			_paint(iron)
		iron.mesh = Outfit.weapon(GUARDS, _shown)
		iron.skin = _guards_skin
	if iron != null:
		iron.visible = on
	body.mesh = tie(_loose) if on else _loose


## The same body with narrow sleeves from the elbows on.
static func tie(loose: Mesh) -> Mesh:
	if _tied.has(loose):
		return _tied[loose]
	if _tied.size() >= KEPT:
		_tied.erase(_tied.keys()[0])
	var arrays: Array = loose.surface_get_arrays(0)
	var places: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in places.size():
		var out: float = absf(places[i].x)
		if out < 0.45 or out > 0.80 or places[i].y < 1.1:
			continue
		var off: Vector2 = Vector2(places[i].y, places[i].z) - ARM
		var most: float = lerpf(0.082, 0.070, clampf((out - 0.5) / 0.2, 0.0, 1.0)) if out > 0.5 else 0.12
		if off.length() > most:
			off = ARM + off.normalized() * most
			places[i] = Vector3(places[i].x, off.x, off.y)
	arrays[Mesh.ARRAY_VERTEX] = places
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tied[loose] = made
	return made


## The left hand has no bone for a weapon: it holds one the way the right hand does, mirrored.
func _grow_left() -> void:
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(hand)
	hand.bone_idx = skeleton.find_bone("DEF-hand.L")
	other = MeshInstance3D.new()
	hand.add_child(other)
	var right: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone("DEF-hand.R"))
	var grip: Transform3D = right.affine_inverse() * skeleton.get_bone_global_rest(_grip)
	var mirror: Basis = Basis.from_scale(Vector3(-1, 1, 1))
	other.transform = Transform3D(mirror * grip.basis * mirror, mirror * grip.origin)
	_paint(other)


static func weapon_mesh(kind: String) -> Mesh:
	if not _weapons.has(kind):
		var model: Node = MODEL.instantiate()
		var piece: MeshInstance3D = model.find_child(kind)
		_weapons[kind] = piece.mesh
		if kind == GUARDS:
			_guards_skin = piece.skin
		model.free()
	return _weapons[kind]


func _paint(piece: MeshInstance3D) -> void:
	piece.material_override = Ink.material("ink")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func play(clip: String, blend: float = 0.12, speed: float = 1.0, from: float = 0.0) -> void:
	player.speed_scale = 1.0
	player.play(clip, blend, speed)
	if from > 0.0 or not LOOPS.has(clip) and not EASY.has(clip):
		player.seek(from, false)


func tick(delta: float) -> void:
	fade_flash(delta)
	if _late != 0.0:
		_late = move_toward(_late * exp(-delta * 8.0), 0.0, delta * 0.2)
		skeleton.rotation.y = _late
	_waiting += delta
	if _waiting >= step:
		player.advance(_waiting)
		_waiting = 0.0
		if _carried != null:
			_hold_up()


## Lays a colour over the whole body, such as frost.
func glaze(strength: float) -> void:
	if absf(strength - _glazed) > 0.01:
		_glazed = strength
		body.set_instance_shader_parameter("glaze", strength)


func fade_flash(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(flash - delta * 9.0, 0.0)
		body.set_instance_shader_parameter("flash", minf(flash, 1.0))


func flash_white() -> void:
	flash = 1.35
	body.set_instance_shader_parameter("flash", 1.0)


## [tip, grip] of what a stroke follows, in world space, for the pose set by the last tick().
## `point` is "weapon", or "hand.R", "hand.L", "foot.R" or "foot.L" for an empty hand.
func line_of(point: String) -> PackedVector3Array:
	if point == "weapon":
		var place: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(_grip)
		return [place * Vector3(0, tip, 0), place.origin]
	var fist: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("DEF-" + point)).origin
	var joint: String = "DEF-shin" if point.begins_with("foot") else "DEF-forearm"
	var elbow: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(joint + point.right(2))).origin
	return [fist + (fist - elbow).normalized() * 0.12, elbow]


## Puts on another body from people.glb. The skeleton, and whatever it is doing, stays.
func wear(kind: String) -> void:
	var model: Node = MODEL.instantiate()
	var next: MeshInstance3D = model.find_child(kind)
	_loose = next.mesh
	body.skin = next.skin
	model.free()
	wield(_weapon, tip, other != null and other.visible)


## Puts on a hero of one's own, see Appearance and Outfit.
func dress(look: Dictionary, shown: Dictionary, sash: Color) -> void:
	_loose = Outfit.mesh(look, shown, sash)
	body.skin = Outfit.skin
	_shown = shown
	wield(_weapon, tip, other != null and other.visible)


## The names of all animations.
static func clips() -> PackedStringArray:
	if _clips.is_empty():
		var model: Node = MODEL.instantiate()
		_learn_poses(model.find_children("*", "AnimationPlayer")[0])
		_clips = (model.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).get_animation_list()
		model.free()
	return _clips


func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.0001:
		var way: float = atan2(direction.x, direction.z)
		if beast:  # four legs do not turn on the spot
			_late = clampf(wrapf(_late + rotation.y - way, -PI, PI), -2.4, 2.4)
			skeleton.rotation.y = _late
		rotation.y = way


func facing() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))
