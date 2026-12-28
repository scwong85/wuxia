class_name Person
extends Node3D
## A character's body: the shared skeleton, one mesh from people.glb and its clips.
## The owner moves its clock with tick(), so each body can later be slowed or stopped on its own.

const MODEL: PackedScene = preload("res://assets/characters/people.glb")
const GUARDS: String = "Guards"  ## 铁护手 and 铁护腿: a weapon that is worn on the arms and legs and not held
const ARM: Vector2 = Vector2(1.441, -0.066)  ## height and depth of the arms in the pose in which people.glb is made
const KEPT: int = 16  ## bodies with tied sleeves that are remembered
const LOOPS: PackedStringArray = ["idle", "sword_idle", "fist_idle", "cloud_idle", "sabre_idle", "spear_idle", "dagger_idle", "knife_idle", "wind_idle", "kick_idle", "staff_idle", "fan_idle", "needle_idle", "lamp_idle", "bow_idle", "run"]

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


## `kind` is a mesh in people.glb or beasts.glb.
func _init(kind: String, weapon: String = "") -> void:
	beast = Beast.is_one(kind)
	var model: Node = Beast.model(kind) if beast else MODEL.instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D")[0]
	player = model.find_children("*", "AnimationPlayer")[0]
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
	body.mesh = _tie(_loose) if on else _loose


## The same body with narrow sleeves from the elbows on.
static func _tie(loose: Mesh) -> Mesh:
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
	if from > 0.0 or not LOOPS.has(clip):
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
