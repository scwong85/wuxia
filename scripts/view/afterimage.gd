class_name Afterimage
extends Person
## A double made of mist, in the clothes and with the weapon of a fighter. It steps out beside them, repeats their last
## stroke at the same enemy, and thins out into brush hairs.

const LIFE: float = 0.5
const ASIDE: float = 0.95  ## metres to the side, so that it is seen beside a fighter who stands still
const LEAD: float = 0.09  ## seconds of the stroke before its blow

static var _last_side: float = 1.0

var of: Fighter
var age: float = LIFE
var life: float = LIFE
var _from: Vector3
var _to: Vector3


func _init() -> void:
	super("Hero")
	top_level = true
	visible = false


func _paint(piece: MeshInstance3D) -> void:
	piece.material_override = Ink.material("afterimage")
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `stroke` is {clip, at, speed} of the blow to repeat.
func step_out(who: Fighter, target: Vector3, stroke: Dictionary) -> void:
	_put_on(who)
	age = 0.0
	life = LIFE
	_last_side = -_last_side
	var way: Vector3 = target - who.position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else who.facing()
	_from = who.position
	_to = who.position + way.cross(Vector3.UP) * ASIDE * _last_side + way * 0.25
	position = _from
	face(target - _to)
	play(stroke["clip"], 0.0, maxf(stroke["speed"], 0.6), maxf(float(stroke["at"]) - LEAD, 0.0))
	_thin(0.0)
	visible = true


## The image that a dash leaves behind. It stays on guard where the fighter stood.
func stand_in(who: Fighter, at: Vector3, seconds: float) -> void:
	_put_on(who)
	age = 0.0
	life = seconds
	_from = at
	_to = at
	position = at
	face(who.facing())
	play(who.stance(), 0.0)
	_thin(0.0)
	visible = true


func tick(delta: float) -> void:
	if not visible or not is_instance_valid(of):
		return
	age += delta
	if age >= life:
		visible = false
		return
	super(delta)
	position = _from.lerp(_to, 1.0 - pow(1.0 - minf(age / 0.16, 1.0), 3.0))
	_thin(smoothstep(0.45, 1.0, age / life))


## Drawn once behind the loading screen, so that the browser has its shader.
func rehearse(who: Fighter) -> void:
	_put_on(who)
	_thin(0.3)
	position = who.position + Vector3(1, 0, 0)
	visible = true


func _put_on(who: Fighter) -> void:
	of = who
	body.mesh = who.body.mesh
	body.skin = who.body.skin
	_strap_on(who.iron != null and who.iron.visible)
	body.mesh = who.body.mesh
	held.visible = who.held.visible
	held.mesh = who.held.mesh
	for piece: MeshInstance3D in _pieces():
		piece.set_instance_shader_parameter("mist", who.tint)


func _thin(gone: float) -> void:
	for piece: MeshInstance3D in _pieces():
		piece.set_instance_shader_parameter("gone", gone)


func _pieces() -> Array[MeshInstance3D]:
	return [body, held] if iron == null else [body, held, iron]
