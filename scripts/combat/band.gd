class_name Band
extends RefCounted
## A group of enemies that is at home somewhere in the world, from "bands" of an area in data/world.json. It strolls around its
## place, goes for a hero whom it notices, gives up when the hero is far away, and once beaten stays away until the game is started again.
## In a zone its members only exist while a hero is anywhere near: gather() makes them and scatter() takes them away again.
## Every game of a party builds the same bands and follows their mood; only the keeper moves them.

enum Mood { AWAY, CALM, FIGHT, BACK }

const SIGHT: float = 7.5
const BEHIND: float = 0.45  ## how much of its sight it has at its back
const FOLLOWS: float = 9.0  ## metres that it goes beyond its own ground
const DUEL: float = 30.0  ## a band with more sight than this was called by the story: it knows where you are and never gives up
const STROLL: float = 0.4
const APART: float = 1.7  ## metres between those who stand in rows
const PATROL: float = 0.46
const FLIGHT: float = 0.84  ## how fast a thief runs, as a share of a hero's pace

var about: Dictionary
var spot: Vector3
var roam: float
var tier: int
var foes: Array[Foe] = []
var first: int = 0  ## the number of its first member, the same in every game
var here: bool = false  ## its members exist
var kinds: PackedStringArray = []
var fallen: Dictionary[int, bool] = {}  ## which of its members will not come back, by their place in "kinds"
var _players: int = 1
var mood: Mood = Mood.AWAY
var since: float = INF  ## seconds in this mood
var gone: bool = false  ## beaten since the game was started, or kept away by the story
var sprung: bool = false  ## one that lies in wait ("hidden") has shown itself
var escaped: bool = false  ## a thief ("flees") got away
var holds: bool = false  ## it has something to say first: nobody attacks who is not attacked
var alarm: float = 0.0  ## seconds in which it knows where the heroes are, because somebody has struck the gong, see Watch
var absent: bool = false  ## it has left its place for something that the story needs, see LuoFight
var paid: bool = false  ## its defeat has been counted in this game
var _fight: Encounter = Encounter.new()
var _next: int = 0  ## member to be made
var _lost: float = 0.0
var _at_point: int = 0  ## of its round
var _goals: Dictionary[Foe, Vector3] = {}
var _pause: Dictionary[Foe, float] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## With `sleeps` nobody is there yet.
static func make(data: Dictionary, players: int, sleeps: bool = false, number: int = 0) -> Band:
	var made: Band = Band.new()
	made.about = data
	made.first = number
	made.spot = Fighter.land.footing(Terrain.pair(data["at"]), 20.0 if data.get("high", false) else Fighter.land.low)
	made.roam = float(data.get("roam", 3.0))
	made.tier = clampi(int(data.get("tier", 1)), 1, 5)
	made._players = players
	made._fight.players = players
	made._fight.tier = made.tier
	made._fight.bolder = int(data.get("sterner", 0)) / 4
	for kind: String in data["foes"]:
		var count: int = int(data["foes"][kind])
		if StyleData.enemies()[kind]["rank"] == "fodder":
			count = roundi(count * (1.0 + 0.5 * (players - 1)))
		for i: int in count:
			made.kinds.append(kind)
	if not sleeps:
		while not made.here:
			made.gather()
	return made


## Makes its next member and returns it, or null for one that has fallen. After the last one the band is here.
func gather() -> Foe:
	var i: int = _next
	_next += 1
	here = _next >= kinds.size()
	if fallen.has(i):
		return null
	var foe: Foe = Foe.make(kinds[i], _players, Encounter.LEVELS[tier - 1] + int(about.get("sterner", 0)))
	if i == 0 and about.has("trait"):
		foe.stand_out(about["trait"])
	if about.get("yields", false):
		foe.about = foe.about.duplicate()
		foe.about["yields"] = true
	if about.has("tough"):
		foe.most_health *= float(about["tough"])
		foe.health = foe.most_health
	foe.number = first + i
	foe.home = Fighter.land.footing(Fighter.flat(spot + place_of(i)), spot.y + 0.6)
	if about.has("stage") and foe.about.get("leads", false):  # who leads stands there for all to see, and stays there
		foe.home = Fighter.land.footing(Terrain.pair(about["stage"]["at"]), 0.6)
		foe.ground = Rect2(Terrain.pair(about["stage"]["from"]), Terrain.pair(about["stage"]["to"]) - Terrain.pair(about["stage"]["from"]))
	foe.position = foe.home
	foe.wait()
	foes.append(foe)
	_fight.foes = foes
	foe.friends = foes
	return foe


## Where its i-th member belongs, seen from the spot of the band.
func place_of(i: int) -> Vector3:
	if about.has("places"):  # each has their own
		var own: Array = about["places"][i % about["places"].size()]
		return Vector3(float(own[0]), 0, float(own[1])) + Vector3(floori(float(i) / about["places"].size()) * APART, 0, 0)
	if about.has("head") and i == 0:  # one stands before the others
		return Vector3(float(about["head"][0]), 0, float(about["head"][1]))
	if about.has("rows"):  # they stand in line, that many side by side
		var wide: int = int(about["rows"])
		var place: int = i - int(about.has("head"))
		return Vector3((place % wide - (wide - 1) * 0.5) * APART, 0, (floori(float(place) / wide) - 1) * APART)
	if kinds.size() == 1:
		return Vector3.ZERO
	return Vector3(float(about.get("ring", minf(roam, 1.6))), 0, 0).rotated(Vector3.UP, TAU * i / kinds.size())


## Forgets its members. Whoever is hurt will be well again when they come back.
func scatter() -> Array[Foe]:
	var gone_now: Array[Foe] = foes.duplicate()
	foes.clear()
	here = false
	_next = 0
	mood = Mood.AWAY
	since = INF
	_goals.clear()
	_pause.clear()
	return gone_now


## Some member of it, by number, is dead. True when that was the last one.
func lose(number: int) -> bool:
	var i: int = number - first
	if i < 0 or i >= kinds.size() or fallen.has(i):
		return false
	fallen[i] = true
	return fallen.size() == kinds.size()


func up() -> bool:
	return foes.any(func(foe: Foe) -> bool: return foe.alive() or foe.sung)


## All of them are there again, as before the fight.
func restore() -> void:
	fallen.clear()
	for foe: Foe in foes:
		if not foe.alive():
			foe.rise()


## `heroes` are all who may be noticed. Only with `leads` does it move anybody.
func tick(delta: float, heroes: Array[Fighter], leads: bool, nearest: Callable) -> void:
	since += delta
	alarm = maxf(alarm - delta, 0.0)
	if not up():
		if mood != Mood.AWAY:
			_be(Mood.AWAY)
			gone = true
		elif leads and not gone:
			_come()
		return
	match mood:
		Mood.AWAY:
			paid = false
			_be(Mood.CALM)
		Mood.CALM:
			if _notices(heroes):
				_be(Mood.FIGHT)
			elif leads and about.has("round"):
				_go_round()
			elif leads and about.has("look"):
				_stand_guard()
			elif about.has("round"):
				spot = foes[0].position
			elif leads and not about.has("rows"):
				_stroll(delta)
		Mood.FIGHT:
			_lost = 0.0 if _near(heroes, spot, _reach()) else _lost + delta
			if about.has("flees"):
				if leads:
					_flee(delta, heroes)
					escaped = since > float(about["flees"])
			elif _lost > 1.5:
				_be(Mood.BACK)
			elif leads:
				_fight.think(delta, nearest)
		Mood.BACK:
			if since > 1.0 and _near(heroes, spot, _reach() - 3.0) and _notices(heroes):
				_be(Mood.FIGHT)
			elif _is_home(leads, heroes):
				_be(Mood.CALM)


func _be(next: Mood) -> void:
	mood = next
	since = 0.0
	_lost = 0.0
	_goals.clear()
	for foe: Foe in foes:
		if next in [Mood.CALM, Mood.BACK]:
			foe.mind.forget()
			foe.look = Vector3.ZERO
			foe.wish = Vector3.ZERO


func _come() -> void:
	for foe: Foe in foes:
		foe.enter()


## Runs from the heroes for as long as "flees" says: to where most room is, a little slower than they run.
func _flee(delta: float, heroes: Array[Fighter]) -> void:
	for foe: Foe in foes:
		foe.look = Vector3.ZERO
		_pause[foe] = _pause.get(foe, 0.0) - delta
		if _pause[foe] <= 0.0 or not _goals.has(foe):
			_pause[foe] = 0.45
			var from: Vector2 = Fighter.flat(foe.position)
			var most: float = -INF
			_goals.erase(foe)
			for i: int in 14:
				var there: Vector2 = from + Vector2.RIGHT.rotated(TAU * i / 14.0) * 6.0
				if absf(there.x) > Fighter.land.half.x - 7.0 or absf(there.y) > Fighter.land.half.y - 7.0 or not Fighter.land.clear(from, there, foe.position.y) or Fighter.land.wet(there, foe.position.y):
					continue
				var worth: float = Fighter.flat(foe.facing()).dot((there - from).normalized()) * 1.5
				for hero: Fighter in heroes:
					if hero.alive() and hero.position.distance_to(foe.position) < 16.0:
						worth += there.distance_to(Fighter.flat(hero.position)) - from.distance_to(Fighter.flat(hero.position))
				if worth > most:
					most = worth
					_goals[foe] = Vector3(there.x, foe.position.y, there.y)
		foe.wish = foe.mind.around(((_goals.get(foe, foe.home) as Vector3) - foe.position).normalized()) * FLIGHT


func _reach() -> float:
	return INF if float(about.get("sight", SIGHT)) > DUEL or alarm > 0.0 else roam + FOLLOWS


func _notices(heroes: Array[Fighter]) -> bool:
	var sight: float = float(about.get("sight", SIGHT))
	if sight > DUEL and not holds:
		return _near(heroes, spot, INF)
	for foe: Foe in foes:
		if not foe.alive():
			continue
		if foe.muted > 0.0:
			continue
		if foe.health < foe.most_health or foe.state in [Fighter.Kind.HURT, Fighter.Kind.BROKEN, Fighter.Kind.HELD]:
			return true
		if holds:
			continue
		if alarm > 0.0:
			return true
		if about.has("eyes"):  # Watch says whom it sees
			continue
		for hero: Fighter in heroes:
			var way: Vector3 = hero.position - foe.position
			var far: float = sight * (1.0 if way.dot(foe.facing()) > 0.0 else BEHIND) * (Reeds.SIGHT if hero.covered else 1.0)
			if hero.alive() and way.length() < far and Fighter.land.clear(Fighter.flat(foe.position), Fighter.flat(hero.position), foe.position.y):
				return true
	return false


static func _near(heroes: Array[Fighter], there: Vector3, reach: float) -> bool:
	return heroes.any(func(hero: Fighter) -> bool: return hero.alive() and hero.position.distance_to(there) < reach)


## Everybody has their post and looks one way, a little to the left and a little to the right.
func _stand_guard() -> void:
	for i: int in foes.size():
		var foe: Foe = foes[i]
		if foe.alive() and foe.state == Fighter.Kind.FREE and _walk(foe, foe.home, STROLL):
			var place: int = foe.number - first
			var turn: float = deg_to_rad(float(about["look"][place % about["look"].size()]) + sin(since * 0.55 + place * 2.1) * float(about.get("sways", 26.0)))
			foe.look = Vector3(sin(turn), 0, cos(turn))


## A patrol walks its round, one after the other. Wherever it is, there it is at home.
func _go_round() -> void:
	var points: Array = about["round"]
	var ahead: Foe = null
	for foe: Foe in foes:
		if not foe.alive() or foe.state != Fighter.Kind.FREE:
			continue
		foe.home = foe.position
		if ahead != null:
			var way: Vector3 = ahead.position - foe.position
			way.y = 0.0
			foe.look = Vector3.ZERO
			foe.wish = foe.mind.around(way.normalized()) * (PATROL * 1.25 if way.length() > APART * 1.3 else PATROL * 0.8) if way.length() > APART else Vector3.ZERO
			ahead = foe
			continue
		ahead = foe
		spot = foe.position
		var goal: Vector2 = Terrain.pair(points[_at_point % points.size()])
		if _walk(foe, Vector3(goal.x, foe.position.y, goal.y), PATROL) or Fighter.flat(foe.position).distance_to(goal) < 1.0:
			_at_point += 1


## Somebody calls them off, and they go back.
func call_off() -> void:
	alarm = 0.0
	if mood == Mood.FIGHT:
		_be(Mood.BACK)


## They have seen a hero.
func notice() -> void:
	if up() and mood in [Mood.CALM, Mood.BACK]:
		_be(Mood.FIGHT)


## Each walks to some place on its ground, stands there for a while, and goes on.
func _stroll(delta: float) -> void:
	for foe: Foe in foes:
		if not foe.alive() or foe.state != Fighter.Kind.FREE:
			continue
		_pause[foe] = _pause.get(foe, _rng.randf_range(0.0, 3.0)) - delta
		foe.wish = Vector3.ZERO
		if _pause[foe] > 0.0:
			continue
		if not _goals.has(foe):
			_goals[foe] = Fighter.land.footing(Fighter.flat(spot + Vector3(_rng.randf() * roam, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)), spot.y + 0.6)
		if _walk(foe, _goals[foe], STROLL) or _pause[foe] < -5.0:
			_goals.erase(foe)
			_pause[foe] = _rng.randf_range(1.5, 4.5)


## True when it is there.
func _walk(foe: Foe, goal: Vector3, pace: float) -> bool:
	var way: Vector3 = goal - foe.position
	way.y = 0.0
	foe.look = Vector3.ZERO
	foe.wish = foe.mind.around(way.normalized()) * pace if way.length() > 0.4 else Vector3.ZERO
	return way.length() <= 0.4


## Back on its own ground it recovers. Who finds no way is there once nobody looks.
func _is_home(leads: bool, heroes: Array[Fighter]) -> bool:
	if not leads:
		return since > 8.0
	var there: bool = true
	for foe: Foe in foes:
		if foe.alive() and foe.state == Fighter.Kind.FREE and not _walk(foe, foe.home, 0.8):
			if since > 10.0 and not _near(heroes, foe.position, 13.0):
				foe.position = foe.home
			there = false
	if there:
		for foe: Foe in foes:
			if foe.alive():
				foe.health = foe.most_health
				foe.posture.value = 0.0
	return there
