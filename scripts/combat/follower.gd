class_name Follower
extends Fighter
## Somebody of the world who walks with the hero, see the goal "lead" in Story. They do not fight: they keep behind the hero,
## and blows that reach them hurt. Each game of a party has its own.

const NEAR: float = 1.7
const FAR: float = 2.8
const HEALS: float = 0.04  ## share of the health that comes back every second when nobody fights

var id: String
var _going: bool = false
var _stuck: float = 0.0
var _gap: float = INF


func _init(person: String, life: float) -> void:
	id = person
	super(World.person(person)["body"], ["hanyue"], "", life, 2)
	rises = false
	own_tint = Color(0.45, 0.45, 0.42)
	tint = own_tint


func stance() -> String:
	return "idle"


## `danger` is where the nearest enemy that fights stands, or INF.
func follow(hero: Fighter, danger: Vector3, delta: float) -> void:
	wish = Vector3.ZERO
	if not alive() or state != Kind.FREE:
		return
	var goal: Vector3 = hero.position
	if danger != Vector3.INF:
		goal += ((hero.position - danger) * Vector3(1, 0, 1)).normalized() * 3.0
	else:
		health = minf(health + most_health * HEALS * delta, most_health)
	var way: Vector3 = (goal - position) * Vector3(1, 0, 1)
	_going = way.length() > (NEAR if _going else FAR) or danger != Vector3.INF and way.length() > 0.8
	if not _going:
		look = way if danger == Vector3.INF else danger - position
		_stuck = 0.0
		return
	look = Vector3.ZERO
	wish = way.normalized()
	_gap = minf(_gap, way.length())
	_stuck = _stuck + delta if way.length() > _gap + 0.05 or absf(hero.position.y - position.y) > 1.0 else maxf(_stuck - delta, 0.0)
	_gap += delta * 1.5  # it should come closer by this much each second
	if hero.leap == null and leap == null and (_stuck > 2.0 or way.length() > 14.0):
		_catch_up(hero)


## A way around is not looked for: whoever is left behind is suddenly there, as in many old tales.
func _catch_up(hero: Fighter) -> void:
	_stuck = 0.0
	_gap = INF
	var spot: Vector3 = land.footing(flat(hero.position - hero.facing() * NEAR), hero.position.y)
	show_art("gone", position, facing(), 0.6)
	position = spot
	show_art("enter", position, facing(), 0.6)
