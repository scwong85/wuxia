class_name Person
extends Node3D
## A character's body: the shared skeleton, one mesh from people.glb and its clips.
## The owner moves its clock with tick(), so each body can later be slowed or stopped on its own.

const MODEL: PackedScene = preload("res://assets/characters/people.glb")
const LOOPS: PackedStringArray = ["idle", "sword_idle", "fist_idle", "cloud_idle", "run"]
const TIP: float = 0.98  ## metres from the grip

static var _clips: PackedStringArray = []

var body: MeshInstance3D
var held: MeshInstance3D  ## the weapon in the hand, if it is not part of the body
var skeleton: Skeleton3D
var player: AnimationPlayer
var step: float = 0.0  ## seconds between animation updates; 0 updates every frame
var flash: float = 0.0
var _glazed: float = 0.0
var _waiting: float = 0.0
var _grip: int


## `kind` is a mesh in people.glb. `weapon` is another one to hold, or "" when it is part of the body.
func _init(kind: String, weapon: String = "") -> void:
	var model: Node = MODEL.instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D")[0]
	player = model.find_children("*", "AnimationPlayer")[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip: String in LOOPS:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_grip = skeleton.find_bone("weapon.R")
	for found: Node in model.find_children("*", "MeshInstance3D"):
		var piece: MeshInstance3D = found
		if piece.name == kind:
			body = piece
			_paint(piece)
		elif piece.name == weapon:
			var hand: BoneAttachment3D = BoneAttachment3D.new()
			skeleton.add_child(hand)
			hand.bone_idx = _grip
			piece.owner = null
			piece.reparent(hand, false)
			piece.transform = Transform3D.IDENTITY
			_paint(piece)
			held = piece
		else:
			piece.free()


func _paint(piece: MeshInstance3D) -> void:
	piece.material_override = Ink.material("ink")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func play(clip: String, blend: float = 0.12, speed: float = 1.0, from: float = 0.0) -> void:
	player.play(clip, blend, speed)
	if from > 0.0 or not LOOPS.has(clip):
		player.seek(from, false)


func tick(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(flash - delta * 9.0, 0.0)
		body.set_instance_shader_parameter("flash", minf(flash, 1.0))
	_waiting += delta
	if _waiting >= step:
		player.advance(_waiting)
		_waiting = 0.0


## Lays a colour over the whole body, such as frost.
func glaze(strength: float) -> void:
	if absf(strength - _glazed) > 0.01:
		_glazed = strength
		body.set_instance_shader_parameter("glaze", strength)


func flash_white() -> void:
	flash = 1.35
	body.set_instance_shader_parameter("flash", 1.0)


## [tip, grip] of what a stroke follows, in world space, for the pose set by the last tick().
## `point` is "weapon", or "hand.R" or "hand.L" for a fist.
func line_of(point: String) -> PackedVector3Array:
	if point == "weapon":
		var place: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(_grip)
		return [place * Vector3(0, TIP, 0), place.origin]
	var fist: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("DEF-" + point)).origin
	var elbow: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("DEF-forearm" + point.right(2))).origin
	return [fist + (fist - elbow).normalized() * 0.12, elbow]


## Puts on another body from people.glb. The skeleton, and whatever it is doing, stays.
func wear(kind: String) -> void:
	var model: Node = MODEL.instantiate()
	var other: MeshInstance3D = model.find_child(kind)
	body.mesh = other.mesh
	body.skin = other.skin
	model.free()


## The names of all animations.
static func clips() -> PackedStringArray:
	if _clips.is_empty():
		var model: Node = MODEL.instantiate()
		_clips = (model.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).get_animation_list()
		model.free()
	return _clips


func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.0001:
		rotation.y = atan2(direction.x, direction.z)


func facing() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))
