class_name Stalks
extends RefCounted
## The rule of the Bamboo Sea: a stalk falls the way it is struck. It opens a path, comes down on whoever stands there, and an old
## one that is struck towards a gully lies across it as a bridge. The thickets are in Terrain.canes, the stalks in Breakables.
## Every game cuts the same by itself. The tide of the place says which bridges lie, in case one game saw it otherwise, see SetPiece.

const FIRST: int = 400000
const STRAIGHT: float = 1.15  ## radians off the straight way over a gully that are still good enough
const DECK: float = 0.3  ## height of the fallen stalks
const WIDE: float = 1.7
const BEYOND: float = 1.4  ## metres that they reach over the far edge
const GROWS: float = 20.0  ## seconds until new ones stand where all were cut for nothing
const LIES: float = 5.0
const HITS: float = 0.9  ## metres to either side of a falling stalk
const LIGHT: float = 0.14  ## of the health of an ordinary enemy; an elite feels half of it, a boss a fifth
const HEAVY: float = 0.5
const AGAIN: float = 0.45  ## seconds until the next stalk hurts the same one
const SEEN: float = 30.0

var felled: int = 0  ## enemies that bamboo has struck
var _game: Journey
var _things: Breakables
var _crossings: Array = []
var _bridges: Dictionary[int, bool] = {}  ## crossing * 6 + stalk
var _bare: Dictionary[int, float] = {}  ## seconds since the last stalk of a crossing was cut for nothing
var _struck: Dictionary[Fighter, float] = {}
var _falls: Dictionary[int, int] = {}  ## the thing that is falling across -> its bridge
var _kept: Array  ## the bridges of this hero, as long as the game runs
var _seen_tide: int = 0
var _quiet: float = 0.0
var _time: float = 0.0


func _init(game: Journey, crossings: Array, my: Dictionary) -> void:
	_game = game
	_things = game.things()
	_things.guide = _guide
	_things.landed = _come_down
	_crossings = crossings.duplicate(true)
	_kept = my.get_or_add("canes", [])
	for number: int in _kept:
		_lay(number)


func tick(delta: float) -> void:
	_time += delta
	_quiet = maxf(_quiet - delta, 0.0)
	if _game.tide != _seen_tide:
		_seen_tide = _game.tide
		if _seen_tide >= FIRST and _seen_tide < FIRST + _crossings.size() * 6:
			_lay(_seen_tide - FIRST)
	for i: int in _crossings.size():
		if crossed(i):
			continue
		if _standing(i).is_empty():
			_bare[i] = _bare.get(i, 0.0) + delta
			if _bare[i] > GROWS:
				_bare.erase(i)
				for one: Dictionary in _crossings[i]["stalks"]:
					var thing: int = _thing(one)
					if thing >= 0:
						_things.grow(thing)


## Whether a stalk lies here already.
func crossed(i: int) -> bool:
	return range(6).any(func(k: int) -> bool: return _bridges.has(i * 6 + k))


func _thing(one: Dictionary) -> int:
	if not one.has("thing"):
		var found: PackedInt32Array = _things.near("OldCane", Vector3(one["at"].x, 0, one["at"].y), 0.4)
		one["thing"] = found[0] if not found.is_empty() else -1
	return one["thing"]


func _standing(i: int) -> Array:
	return _crossings[i]["stalks"].filter(func(one: Dictionary) -> bool: return _thing(one) >= 0 and _things.stands(_thing(one)))


## Which stalk of which crossing this is, or -1.
func _number(at: Vector3) -> int:
	for i: int in _crossings.size():
		for k: int in 6:
			if (_crossings[i]["stalks"][k]["at"] as Vector2).distance_to(Fighter.flat(at)) < 0.3:
				return i * 6 + k
	return -1


## Where a stalk falls and how long it lies.
func _guide(thing: Dictionary, way: Vector3, _from: Variant) -> Dictionary:
	if Fighter.land.picture != null and thing["kind"] == "Cane":
		ZonePaint.cane(Fighter.land.picture, Terrain.cane_cell(Fighter.flat(thing["at"])), Fighter.land.half, ZonePaint.MEADOW)
	if thing["kind"] != "OldCane":
		return {"life": LIES}
	var number: int = _number(thing["at"])
	if number >= 0 and not crossed(number / 6):
		var over: Vector2 = _crossings[number / 6]["stalks"][number % 6]["over"]
		if absf(Fighter.flat(way).angle_to(over)) < STRAIGHT:
			_falls[_key(thing["at"])] = number
			return {"way": Vector3(over.x, 0, over.y), "life": 30.0}
	return {"life": LIES * 2.0}


static func _key(at: Vector3) -> int:
	return hash(Vector2i((Fighter.flat(at) * 10.0).round()))


func _come_down(thing: Dictionary, way: Vector3, piece: Debris.Piece, from: Variant) -> void:
	var at: Vector3 = thing["at"]
	var far: float = at.distance_to(_game.hero.position)
	var old: bool = thing["kind"] == "OldCane"
	if _quiet <= 0.0 and far < SEEN or old:
		_quiet = 0.07
		_game.impact.sound.play("contact_pole", (3.0 if old else -3.0) - far * 0.3, 0.45 if old else randf_range(0.7, 0.95))
		if far < 14.0:
			_game.camera.kick(Vector3.DOWN, 0.55 if old else 0.16)
	_strike(at, way, piece.long, old)
	for one: SetPiece in _game.zone.plays:
		one.stalk_fell(at, way, piece.long)
	if from == _game.hero:
		_game.zone._remark("cut", "", "It went over the way you'd hit it. There was a long tearing whoosh, and all at once you had some sky.")
	var number: int = _falls.get(_key(at), -1)
	if number >= 0:
		_falls.erase(_key(at))
		piece.life = 0.01
		_lay(number)
		_game.set_tide(FIRST + number)
		_seen_tide = _game.tide
		_game.zone._remark("across", "", "You could've jumped for a week and never made it. But a big old stalk was just about long enough.")
		return
	# What lies more over the gorge than on the ground slides in.
	var middle: Vector2 = Fighter.flat(at + way * piece.long * 0.6)
	if Fighter.land.swift(middle, 0.0):
		piece.sinks = true
		piece.long = 0.0
		piece.spin = 0.5
		piece.speed = way * 1.5
		piece.moving = true
		piece.life = 1.9


## Whoever stands along the stalk.
func _strike(at: Vector3, way: Vector3, long: float, old: bool) -> void:
	var from: Vector2 = Fighter.flat(at)
	var to: Vector2 = from + Fighter.flat(way) * long
	for who: Fighter in _game.everyone.duplicate():
		if not who is Foe or not who.alive() or who.leap != null or who.position.y > 1.5 or _time - _struck.get(who, -9.0) < AGAIN:
			continue
		var here: Vector2 = Fighter.flat(who.position)
		if Geometry2D.get_closest_point_to_segment(here, from, to).distance_to(here) > HITS + who.girth * 0.5:
			continue
		_struck[who] = _time
		felled += 1
		var foe: Foe = who
		_game.impact.sound.play("body_heavy" if old else "body", 0.0, 0.8)
		foe.flash_white()
		_game.zone._remark("under", "", "He'd been watching your hands. He should have been watching the bamboo.")
		if not _game.shared.keeps() or foe.waiting or foe.spared:
			continue
		var share: float = (HEAVY if old else LIGHT) * {"elite": 0.5, "boss": 0.2}.get(foe.rank(), 1.0)
		if foe.health > foe.most_health * share:
			foe.health -= foe.most_health * share
			if foe.state != Fighter.Kind.BROKEN:
				if old and foe.rank() != "boss":
					foe.break_open()
				elif foe.rank() != "boss":
					foe.stagger(true, -way)
		elif foe.rank() == "boss":
			foe.health = maxf(foe.health, 1.0)
		else:
			foe.health = 0.0
			foe.fall()
			Events.felled.emit(foe)


## From here on one can walk over.
func _lay(number: int) -> void:
	if _bridges.has(number) or not _game.scenery is Place:
		return
	_bridges[number] = true
	if not number in _kept:
		_kept.append(number)
	var crossing: Dictionary = _crossings[number / 6]
	var stalk: Dictionary = crossing["stalks"][number % 6]
	(_game.scenery as Place).add_solid(floor_of(crossing, stalk))
	Fighter.land.sort_again()
	var thing: int = _thing(stalk)
	if thing >= 0 and _things.stands(thing):
		_things.clear_away(thing)


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i: int in _crossings.size():
		if crossed(i):
			continue
		for side: int in 2:
			var one: Dictionary = _crossings[i]["stalks"][side * 3 + 1]
			var at: Vector3 = Vector3(one["at"].x, 0, one["at"].y)
			if at.distance_to(_game.hero.position) < 13.0:
				made.append({"at": at + Vector3(0, 2.9, 0), "seal": "竹", "ink": PaperTheme.INK, "text": "Old stalks"})
	return made


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i: int in _crossings.size():
		made.append({"at": Vector3(_crossings[i]["at"].x, 0, _crossings[i]["at"].y), "kind": "gate"})
	return made


func leave() -> void:
	if is_instance_valid(_things):
		_things.guide = Callable()
		_things.landed = Callable()
	_struck.clear()


## What one walks on where this old stalk lies across.
static func floor_of(crossing: Dictionary, stalk: Dictionary) -> Dictionary:
	var over: Vector2 = stalk["over"]
	var long: float = float(crossing["wide"]) + Zone.OLD_FROM_RIM + BEYOND
	var at: Vector2 = (stalk["at"] as Vector2) + over * long * 0.5
	return {"kind": "canebridge", "at": [at.x, at.y], "size": [WIDE, long], "turn": rad_to_deg(atan2(over.x, over.y)), "top": DECK, "base": 0.0}
