class_name LeadMark
extends Node3D
## The mark of a fight with a trick, and used for nothing else: whoever matters has a tall golden band over them, a ring on the
## ground and a bright outline, and wears full colours while all others are pale. Gold, because red says that a blow is coming.
## With `beats` a second ring closes around them as their blow comes down: dash when the two meet.

const HIGH: float = 6.5
const WIDE: float = 4.4  ## metres from the middle to where the closing ring begins

static var _line: ShaderMaterial = null

var who: Fighter
var beats: bool = false
var marks: bool = true
var _pale: float = 0.0
var _band: MeshInstance3D = MeshInstance3D.new()
var _ring: MeshInstance3D = MeshInstance3D.new()


static func over(parent: Node, whom: Fighter) -> LeadMark:
	var made: LeadMark = LeadMark.new()
	made.who = whom
	parent.add_child(made)
	return made


## The same gold for a place where nobody is to be seen.
static func spot(parent: Node, at: Vector3) -> Node3D:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2.ONE * WIDE * 1.5
	ring.mesh = flat
	ring.material_override = Ink.material("lead_ring")
	parent.add_child(ring)
	ring.position = at + Vector3(0, 0.35, 0)
	ring.set_instance_shader_parameter("inner", 0.34)
	ring.set_instance_shader_parameter("marks", 1.0)
	ring.set_instance_shader_parameter("closing", 1.0)
	return ring


## What stands on the screen over them, with an arrow at the edge when they are out of sight.
static func sign_over(at: Vector3, seal: String = "领", text: String = "This one") -> Dictionary:
	return {"at": at, "seal": seal, "ink": SignGauge.GOLD, "text": text, "always": true}


func _ready() -> void:
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 0.62
	tube.bottom_radius = 0.40
	tube.height = HIGH
	tube.radial_segments = 14
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_band.mesh = tube
	_band.material_override = Ink.material("lead_band")
	(_band.material_override as ShaderMaterial).render_priority = 60
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2.ONE * WIDE * 2.2
	_ring.mesh = flat
	_ring.material_override = Ink.material("lead_ring")
	(_ring.material_override as ShaderMaterial).render_priority = 40
	add_child(_ring)
	_pale = who.pale
	_dress(marks)
	_process(0.0)


func _dress(on: bool) -> void:
	if not is_instance_valid(who):
		return
	if _line == null:
		_line = Ink.material("outline").duplicate() as ShaderMaterial
		_line.set_shader_parameter("width", 0.0055)
		_line.set_shader_parameter("ink_colour", Color(0.98, 0.70, 0.12))
	who.pale = 0.0 if on else _pale
	who.body.material_overlay = _line if on else null


func _process(_delta: float) -> void:
	visible = is_instance_valid(who) and who.alive()
	if not visible:
		return
	position = who.position
	_band.visible = marks
	_band.position.y = 1.95 * who.scale.y + HIGH * 0.5
	_ring.position.y = 0.07
	_ring.set_instance_shader_parameter("inner", 1.05 * who.scale.x / (WIDE * 1.1))
	_ring.set_instance_shader_parameter("marks", 1.0 if marks else 0.0)
	var foe: Foe = who as Foe
	var shuts: float = 1.0
	if beats and foe != null and foe.winding_up():
		var inner: float = 1.05 * who.scale.x / (WIDE * 1.1)
		shuts = lerpf(0.97, inner, clampf(foe.form.ms / float(foe.form.windows[0]["from"]), 0.0, 1.0))
	_ring.set_instance_shader_parameter("closing", shuts)


## Without marks only the ring that closes is left.
func show_marks(on: bool) -> void:
	if on != marks:
		marks = on
		_dress(on)


func away() -> void:
	_dress(false)
	queue_free()
