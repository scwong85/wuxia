class_name FightCamera
extends Camera3D
## The fixed-angle camera. It follows softly and can be kicked by a hit.

const PITCH: float = 47.0
const KICK_LIMIT: float = 0.34  ## metres, however many enemies are hit at once
const SPRING: float = 420.0
const DAMP: float = 26.0

var distance: float = 13.5
var back: float = 0.0  ## metres it steps back to show more
var _back: float = 0.0
var _focus: Vector3 = Vector3.ZERO
var _offset: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO


func _init() -> void:
	fov = 34.0
	near = 0.5
	far = 60.0
	rotation_degrees.x = -PITCH


func jump_to(place: Vector3) -> void:
	_focus = place
	follow(place, 0.0)


func follow(place: Vector3, delta: float) -> void:
	_back = lerpf(_back, back, 1.0 - exp(-delta * 3.5))
	_focus = _focus.lerp(place, 1.0 - exp(-delta * 7.0))
	# Small steps keep the spring steady when a frame takes long.
	var left: float = delta
	while left > 0.0:
		var step: float = minf(left, 0.008)
		left -= step
		_speed += (-_offset * SPRING - _speed * DAMP) * step
		_offset += _speed * step
	position = _focus + Vector3(0, 0.8, 0) + basis.z * (distance + _back) + _offset


## `strength` 1 is a heavy hit. Kicks in the same moment do not add up.
func kick(direction: Vector3, strength: float) -> void:
	var wanted: Vector3 = direction.normalized() * strength * KICK_LIMIT * 34.0
	if wanted.length() > _speed.length():
		_speed = wanted.limit_length(KICK_LIMIT * 34.0)
