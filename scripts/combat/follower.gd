class_name Follower
extends Fighter
## Somebody of the world who walks with the hero, see the goal "lead" in Story. They do not fight: they keep behind the hero,
## and blows that reach them hurt. Each game of a party has its own.
## A companion (see World.company, "fights" in data/world.json) is somebody who can look after themselves: no enemy goes for them, and alone with
## the hero they strike at whoever attacks, lightly, so that the fight stays the hero's.

const NEAR: float = 1.7
const FAR: float = 2.8
const HEALS: float = 0.04  ## share of the health that comes back every second when nobody fights

const RESTS: Vector2 = Vector2(1.5, 2.6)  ## seconds between the blows of a companion
const GENTLE: float = 0.55  ## how much weaker those are

var id: String
var fights: bool = false
var _rest_left: float = 1.0
var _blow: int = 0
var _side: float = 1.0
var _going: bool = false
var _stuck: float = 0.0
var _gap: float = INF


func _init(person: String, life: float) -> void:
	id = person
	var about: Dictionary = World.person(person)
	fights = about.has("fights")
	super(about["body"], [about.get("fights", "hanyue")], "", life, 6 if fights else 2)
	rises = false
	scale = Vector3.ONE * float(about.get("size", 1.0))
	if fights:
		faint = 0.45
		var weaker: Build = Build.new()
		weaker.extra["damage"] = -GENTLE
		learn(weaker, life)
		if about.has("look"):
			dress_up(Appearance.stranger(int(about["look"])), {})
	own_tint = Color(0.45, 0.45, 0.42)
	tint = own_tint


func stance() -> String:
	return super() if fights else "idle"


## Goes for whoever attacks and stays near the hero. `enemy` is the nearest of them, or null.
func stand_by(hero: Fighter, enemy: Fighter, side: float, delta: float) -> void:
	_side = side
	_rest_left -= delta
	if enemy == null or enemy.position.distance_to(hero.position) > 9.0:
		follow(hero, Vector3.INF, delta)
		return
	if not alive() or state != Kind.FREE:
		return
	var way: Vector3 = (enemy.position - position) * Vector3(1, 0, 1)
	look = way
	wish = Vector3.ZERO
	if way.length() > (3.2 if _rest_left > 0.0 else 1.7):
		wish = way.normalized() * 0.8
	elif _rest_left <= 0.0:
		var moves: Array = Kit.chain(style(), 0)
		_rest_left = randf_range(RESTS.x, RESTS.y)
		begin(moves[_blow % moves.size()], way)
		_blow += 1
	if position.distance_to(hero.position) > 14.0:
		_catch_up(hero)


## `danger` is where the nearest enemy that fights stands, or INF.
func follow(hero: Fighter, danger: Vector3, delta: float) -> void:
	wish = Vector3.ZERO
	if not alive() or state != Kind.FREE:
		return
	var goal: Vector3 = hero.position
	if fights:  # beside the hero, not on their heels
		goal += hero.facing().rotated(Vector3.UP, _side * 1.9) * 1.6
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
