class_name Mind
extends RefCounted
## Decides what an enemy does, in the game that keeps the enemies: where it stands, when it wants to attack and with
## what. Encounter hands out the turns, so only a few strike at once.

var foe: Foe
var target: Fighter
var rest: float = 0.8  ## seconds until it wants to attack again
var plan: Array = []  ## moves still to come in the running combination
var choice: Dictionary = {}  ## the attack it walks up for
var granted: bool = false
var haste: float = 1.0  ## less makes its pauses shorter
var _apart: bool = false  ## it cannot simply walk to the hero
var _look_in: float = 0.0
var _lost: float = 0.0  ## seconds apart
var _side: float = 1.0
var _turn_in: float = 1.0
var _patience: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(who: Foe) -> void:
	foe = who
	_rng.randomize()
	rest = _rng.randf_range(0.5, 1.4)
	_side = 1.0 if _rng.randf() < 0.5 else -1.0


## Turns that its attack takes from the others.
func cost() -> int:
	return 1 if foe.rank() == "fodder" else 2


func wants_turn() -> bool:
	return rest <= 0.0 and foe.state == Fighter.Kind.FREE and not foe.about.get("chorus", false)


func busy() -> bool:
	return not plan.is_empty() or foe.state == Fighter.Kind.ATTACK


func forget() -> void:
	plan.clear()
	choice = {}
	granted = false
	rest = maxf(rest, 0.5)


func think(delta: float, hero: Fighter) -> void:
	target = hero
	foe.wish = Vector3.ZERO
	foe.look = Vector3.ZERO
	if hero == null or not foe.alive():
		return
	_look(delta, hero)
	rest -= delta * (1.0 if foe.state == Fighter.Kind.FREE else 0.0)
	var way: Vector3 = foe.sees(hero) - foe.position
	way.y = 0.0
	var far: float = way.length()
	if not plan.is_empty():
		_go_on(way)
		return
	if foe.state != Fighter.Kind.FREE:
		return
	foe.look = way
	if not hero.alive():
		foe.wish = -way.normalized() * 0.3 if far < 3.0 else Vector3.ZERO
		return
	if _apart and _follow(delta, hero):
		return
	if granted and rest <= 0.0:
		if choice.is_empty():
			choice = _choose(far)
			if choice.is_empty():  # nothing reaches the hero up there
				granted = false
				rest = 0.6
				return
			_patience = 2.5
		_patience -= delta
		var reach: Array = choice["reach"]
		if far >= float(reach[0]) and far <= float(reach[1]):
			plan = (choice["moves"] as Array).duplicate()
			_go_on(way)
			return
		if _patience <= 0.0:
			choice = {}  # the hero keeps away; think of something else
			return
		foe.wish = around(way.normalized() * (1.0 if far > float(reach[1]) else -1.0)) * _pace() * 1.25
		return
	_hover(delta, way, far)


## What it would do to somebody who stands there, or {}.
func fitting(hero: Fighter) -> Dictionary:
	return _choose(((foe.sees(hero) - foe.position) * Vector3(1, 0, 1)).length())


## One of a chorus strikes when all the others do.
func join_in(attack: Dictionary, hero: Fighter) -> void:
	target = hero
	choice = attack
	plan = (attack["moves"] as Array).duplicate()
	_go_on((foe.sees(hero) - foe.position) * Vector3(1, 0, 1))


## Starts the next move of the combination as soon as the last one allows it.
func _go_on(way: Vector3) -> void:
	if foe.busy() or foe.state != Fighter.Kind.FREE and foe.state != Fighter.Kind.ATTACK:
		return
	foe.face(way)
	foe.begin(plan.pop_front(), way)
	if plan.is_empty():
		var pause: Array = choice.get("rest", [1.0, 2.0])
		rest = _rng.randf_range(pause[0], pause[1]) * _calmness() * haste * (0.65 if foe.heartened > 0.0 else 1.0)
		if foe.about.get("pack", false):
			_pass_on()
		choice = {}
		granted = false


## In a pack the next one comes as soon as the last has bitten.
func _pass_on() -> void:
	for friend: Foe in foe.friends:
		if friend != foe and friend.alive() and friend.about.get("pack", false) and friend.mind.rest > 0.3 and not friend.mind.busy():
			friend.mind.rest = 0.3
			return


## An animal walks round its prey with its side towards it, so it can be surprised. A wolf wants to get behind the hero.
func _prowl(delta: float, way: Vector3, far: float) -> void:
	_turn_in -= delta
	if _turn_in <= 0.0:
		_turn_in = _rng.randf_range(2.5, 5.0)
		_side = 1.0 if _rng.randf() < 0.5 else -1.0
	var to: Vector3 = way.normalized()
	var keep: Array = foe.about["keep"]
	var round_it: Vector3 = to.cross(Vector3.UP)
	var strength: float = 0.75
	if foe.about.get("flanks", false):
		var back: Vector3 = -target.facing()
		if -to.dot(back) > 0.8:
			strength = 0.0
		else:
			_side = 1.0 if round_it.dot(back) > 0.0 else -1.0
	var gap: float = clampf((far - (float(keep[0]) + float(keep[1])) * 0.5) / 1.5, -1.0, 1.0)
	var wish: Vector3 = round_it * _side * strength + to * (gap if absf(gap) > 0.3 else 0.0)
	if wish.length() > 0.3:
		foe.look = Vector3.ZERO  # it looks where it goes
	foe.wish = around(wish.limit_length(1.0)) * _pace()


## Circles at its favourite distance.
func _hover(delta: float, way: Vector3, far: float) -> void:
	if foe.about.get("prowls", false):
		_prowl(delta, way, far)
		return
	_turn_in -= delta
	if _turn_in <= 0.0:
		_turn_in = _rng.randf_range(1.2, 3.0)
		_side = [-1.0, 0.0, 1.0][_rng.randi() % 3]
	var keep: Array = foe.about["keep"]
	var to: Vector3 = way.normalized()
	var wish: Vector3 = to.cross(Vector3.UP) * _side * 0.5
	if far > float(keep[1]):
		wish += to
	elif far < float(keep[0]):
		wish -= to * 0.8
	foe.wish = around(wish.limit_length(1.0)) * _pace()


## Notices now and then whether a wall, a height or water lies between them.
func _look(delta: float, hero: Fighter) -> void:
	_look_in -= delta
	if _look_in <= 0.0 and hero.leap == null:
		_look_in = _rng.randf_range(0.2, 0.35)
		_apart = Fighter.land.solids.size() + Fighter.land.waters.size() > 0 and (absf(hero.position.y - foe.position.y) > 1.0
				or not Fighter.land.clear(Fighter.flat(foe.position), Fighter.flat(hero.position), foe.position.y))
		if not choice.is_empty() and _apart != (choice.has("far")) and _apart:
			choice = {}
	_lost = _lost + delta if _apart else 0.0


## Leaps after the hero if it can. The others throw what they have at one above them, see "far" in their attacks. But
## nobody stays where the hero cannot reach them: they come down, archers last. True when it leaps.
func _follow(_delta: float, hero: Fighter) -> bool:
	if foe.leap != null or _lost < _patience_apart(hero):
		return false
	var perches: bool = foe.about.get("perches", false)
	_lost = -_rng.randf_range(0.6, 1.6)
	var back: Vector3 = (foe.position - hero.position) * Vector3(1, 0, 1)
	var goal: Vector3 = Fighter.land.landing(foe.position, hero.position + back.normalized() * (5.0 if perches else 1.5))
	if perches and (goal == Vector3.INF or goal.y > hero.position.y + 1.0):
		goal = Fighter.land.landing(foe.position, hero.position + back.normalized() * 1.5)
	if goal == Vector3.INF or Fighter.land.wet(Fighter.flat(goal), goal.y):
		_lost = _patience_apart(hero) - 0.7  # soon again, from where it stands then
		return false
	foe.leap_to(goal)
	return true


## Seconds that it stays apart from the hero.
func _patience_apart(hero: Fighter) -> float:
	if foe.about.get("leaps", false):
		return 1.0
	if hero.position.y > foe.position.y + 1.0:
		return INF  # it throws things instead
	if foe.about.get("perches", false):
		return 6.0
	return 1.0 if foe.position.y > hero.position.y + 1.0 else 6.0


## Turns the way aside where a wall, an edge or water would stop it.
func around(wish: Vector3) -> Vector3:
	if wish.length() < 0.1 or Fighter.land.solids.is_empty() and Fighter.land.waters.is_empty() and not Fighter.land.abyss:
		return wish
	var at: Vector2 = Fighter.flat(foe.position)
	var step: Vector2 = Fighter.flat(wish).normalized() * 0.7
	for turn: float in [0.0, 0.6, 1.1, 1.6, 2.2]:
		for side: float in ([_side if _side != 0.0 else 1.0, -(_side if _side != 0.0 else 1.0)] if turn > 0.0 else [1.0]):
			if Fighter.land.open(at, step.rotated(turn * side), foe.position.y):
				return wish.rotated(Vector3.UP, -turn * side)
	return Vector3.ZERO


func _pace() -> float:
	return float(foe.about["speed"])


func _calmness() -> float:
	return float(foe.about["phases"][foe.phase - 2].get("rest", 1.0)) if foe.phase > 1 else 1.0


## "when" keeps an attack for the time that a friend is "hurt", or that there are "friends" to give heart.
## "far" says that an attack reaches over walls and up to roofs: "also", or "only" when nothing else would.
func _fits(one: Dictionary) -> bool:
	if one.get("when", "") == "hurt" and foe.worst_hurt() == null or one.get("when", "") == "friends" and foe.friends.all(func(other: Foe) -> bool: return other == foe or not other.alive() or other.heartened > 0.0):
		return false
	return one.has("far") if _apart else str(one.get("far", "")) != "only"


## Weighs the attacks. Those that reach from here count double.
func _choose(far: float) -> Dictionary:
	var sum: float = 0.0
	var weights: PackedFloat32Array = []
	var attacks: Array = foe.about["attacks"]
	for one: Dictionary in attacks:
		var weight: float = float(one["weight"]) if foe.phase >= int(one.get("phase", 1)) and _fits(one) else 0.0
		if far >= float(one["reach"][0]) and far <= float(one["reach"][1]):
			weight *= 3.0
		weights.append(weight)
		sum += weight
	if sum <= 0.0:
		return {}
	var pick: float = _rng.randf() * sum
	for i: int in attacks.size():
		pick -= weights[i]
		if pick <= 0.0 and weights[i] > 0.0:
			return attacks[i]
	return attacks[0]
