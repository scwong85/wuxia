class_name Follower
extends Fighter
## Somebody of the world who walks with the hero, see the goal "lead" in Story. They do not fight: they keep behind the hero,
## and blows that reach them hurt. Each game of a party has its own.
## A companion (see World.company, "fights" in data/world.json) is somebody who can look after themselves: no enemy goes for them, and alone with
## the hero they strike at whoever attacks, now and then with a strong move, a little weaker than the hero would. When the hero is
## badly hurt they step in between: for a moment the enemies turn on them. Nothing can hurt them.

const NEAR: float = 1.7
const FAR: float = 2.8
const HEALS: float = 0.04  ## share of the health that comes back every second when nobody fights

const RESTS: Vector2 = Vector2(1.2, 2.2)  ## seconds between the attacks of a companion
const GENTLE: float = 0.5  ## how much weaker those are, unless "gentle" of the person says otherwise
const ROUND: PackedInt32Array = [1, 0, 2, 1]  ## how many light blows an attack has; 0 is a strong move instead
const HELPS_AT: float = 0.4  ## the share of the hero's health below which they step in
const STANDS_FOR: float = 4.0  ## seconds that they stand before the hero
const HELPS_AGAIN: float = 22.0

var id: String
var fights: bool = false
var _rest_left: float = 1.0
var guards: float = 0.0  ## seconds that the enemies go for them
var kneels: Vector3 = Vector3.INF  ## where they have something to do and do not go away from, see FerryFight
var post: Vector3 = Vector3.INF  ## which they hold instead of staying near the hero, see VillageWatch
var struck_by: int = 0  ## how often somebody has struck them there
var _helps_in: float = 0.0
var _blow: int = 0
var _round: int = 0  ## place in ROUND
var _side: float = 1.0
var _going: bool = false
var _stuck: float = 0.0
var _gap: float = INF


## `better`: by how much this one has become stronger through what the hero did for them.
func _init(person: String, life: float, better: float = 0.0) -> void:
	id = person
	var about: Dictionary = World.person(person)
	fights = about.has("fights")
	super(about["body"], [about.get("fights", "hanyue")], "", life, 6 if fights else 2)
	rises = false
	scale = Vector3.ONE * float(about.get("size", 1.0))
	if fights:
		faint = 0.45
		var weaker: Build = Build.new()
		weaker.extra["damage"] = -maxf(float(about.get("gentle", GENTLE)) - better, 0.0)
		learn(weaker, life)
		if about.has("look") or about.has("figure"):
			dress_up(Appearance.of_person(about), Appearance.worn_by(about))
	own_tint = Color(0.45, 0.45, 0.42)
	tint = own_tint


func stance() -> String:
	return "broken" if kneels != Vector3.INF else super() if fights else "idle"


## Comes between a hero who is badly hurt and the nearest enemy. True when they have just begun to.
func steps_in(hero: Fighter, enemy: Fighter, delta: float) -> bool:
	guards = maxf(guards - delta, 0.0) if hero.alive() and enemy != null else 0.0
	_helps_in -= delta
	if enemy == null or not hero.alive() or hero.health > hero.most_health * HELPS_AT or _helps_in > 0.0 or enemy.position.distance_to(hero.position) > 7.0 or state != Kind.FREE:
		return false
	_helps_in = HELPS_AGAIN
	guards = STANDS_FOR
	var way: Vector3 = (enemy.position - hero.position) * Vector3(1, 0, 1)
	show_art("gone", position, facing(), 0.6)
	position = land.footing(flat(hero.position + way.normalized() * minf(way.length() * 0.5, 1.2)), hero.position.y)
	show_art("enter", position, way, 1.0)
	begin(_strong(), way)
	_rest_left = 0.3
	return true


## One strong move beside the hero, for them to look at. False while there is something else to do.
func show_strong(hero: Fighter) -> bool:
	if not fights or state != Kind.FREE or position.distance_to(hero.position) > 5.0:
		return false
	begin(_strong(), hero.facing())
	return true


func _strong() -> String:
	return Kit.strong(style(), 0)[0]


## Goes for whoever attacks and stays near the hero. `enemy` is the nearest of them, or null.
func stand_by(hero: Fighter, enemy: Fighter, side: float, delta: float) -> void:
	_side = side
	_rest_left -= delta
	struck_by += int(health < most_health)
	health = most_health
	if kneels != Vector3.INF:
		wish = Vector3.ZERO
		look = Vector3.ZERO
		posture.value = 0.0
		if state == Kind.FREE:
			position = kneels
		return
	var middle: Vector3 = post if post != Vector3.INF else hero.position
	if enemy == null or enemy.position.distance_to(middle) > 9.0:
		if post == Vector3.INF:
			follow(hero, Vector3.INF, delta)
		elif alive() and state == Kind.FREE:
			var home: Vector3 = (post - position) * Vector3(1, 0, 1)
			wish = home.normalized() if home.length() > 1.0 else Vector3.ZERO
			look = Vector3.ZERO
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
		var blows: int = ROUND[_round % ROUND.size()]
		begin(moves[_blow % moves.size()] if blows > 0 else _strong(), way)
		_blow += 1
		if _blow >= blows:
			_blow = 0
			_round += 1
			_rest_left = randf_range(RESTS.x, RESTS.y) * (1.0 if post == Vector3.INF else 0.35)
	if post == Vector3.INF and position.distance_to(hero.position) > 14.0:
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
