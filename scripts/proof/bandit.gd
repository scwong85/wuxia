class_name Bandit
extends Person
## A stand-in enemy for the performance proof. It keeps running to its place around the hero, takes hits and
## comes back after it falls. Real enemies arrive in milestone 5.

const RADIUS: float = 0.4
const SPEED: float = 3.4
const HEALTH: int = 3
const FALL_TIME: float = 2.6

var slot: float = 0.0  ## angle of its place in the ring
var ring: float = 3.0
var health: int = HEALTH
var push: Vector3 = Vector3.ZERO
var _stunned: float = 0.0
var _fallen: float = 0.0


func _init() -> void:
	super("Bandit")


func alive() -> bool:
	return health > 0


func appear(hero: Vector3) -> void:
	health = HEALTH
	push = Vector3.ZERO
	_stunned = 0.0
	_fallen = 0.0
	position = hero + _spot() * 3.2
	play("run", 0.0, 1.0, randf())


func _spot() -> Vector3:
	return Vector3(sin(slot), 0, cos(slot)) * ring


func think(delta: float, hero: Vector3) -> void:
	push = push.move_toward(Vector3.ZERO, delta * 22.0)
	position += push * delta
	if not alive():
		_fallen += delta
		position.y = -maxf(_fallen - FALL_TIME + 0.7, 0.0) * 0.6
		if _fallen > FALL_TIME:
			appear(hero)
		return
	_stunned -= delta
	if _stunned > 0.0:
		return
	slot += delta * 0.16
	var way: Vector3 = hero + _spot() - position
	way.y = 0.0
	if way.length() > 0.35 or (player.current_animation == "run" and way.length() > 0.12):
		position += way.limit_length(SPEED * delta)
		face(way)
		if player.current_animation != "run":
			play("run", 0.18)
	else:
		face(hero - position)
		if player.current_animation != "sword_idle":
			play("sword_idle", 0.2)


func take_hit(direction: Vector3, knockback: float) -> void:
	health -= 1
	flash_white()
	push = direction * knockback * 6.6
	face(-direction)
	_stunned = 0.38
	if alive():
		play("hit", 0.03)
	else:
		play("death", 0.05, 1.3)
