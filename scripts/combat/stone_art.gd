class_name StoneArt
## What the stones in robe, shoes and pendant do in a fight, see "supplies" in data/craft.json. Those in a weapon change its blows
## and are written like an epiphany. Like FeatArt it runs only in the game of its owner; its blows travel as air.touch and air.shove.

const PASS_EVERY: float = 0.07
const AFTER: float = 0.3  ## seconds from a cause to what follows it, so that both can be seen

var who: Fighter
var _waits: Dictionary[String, float] = {}
var _coming: Array[Dictionary] = []  ## {in, do}
var _fields: Array[Dictionary] = []  ## frost on the ground
var _taken: int = 0
var _landed: float = 0.0  ## seconds in which a blow still counts as the first after a landing
var _first: FormClock  ## that blow
var _over: Array[Fighter] = []  ## those this leap has struck
var _pass_in: float = 0.0
var _since_dash: float = INF
var _second: bool = false  ## this dash came right after another
var _quick: float = 0.0
var _hits: int = 0


func _init(fighter: Fighter) -> void:
	who = fighter


func wears(stone: String, slot: String) -> bool:
	return Craft.plain(who.build.stones.get(slot, "")) == stone


func _num(slot: String, key: String) -> float:
	return Craft.amount(who.build.stones.get(slot, ""), slot, key)


## True when it has rested; then it rests again.
func _rested(slot: String) -> bool:
	if _waits.get(slot, 0.0) > 0.0:
		return false
	_waits[slot] = _num(slot, "apart")
	return true


func _soon(what: Callable, seconds: float = AFTER) -> void:
	_coming.append({"in": seconds, "do": what})


## A blow on everybody around this place, in the measure of a move.
func _around(at: Vector3, reach: float, strength: float, more: Dictionary = {}, move: String = WayArt.TOUCH, except: Fighter = null) -> void:
	var power: Power = who.build.power(who.style()["id"])
	for foe: Fighter in who.way_art.near(at, reach):
		if foe != except:
			who.way_art.touch(foe, foe.position - at, strength * power.damage, power.inner, more, move)


## Draws this one closer, but not past the hero.
func _drag(foe: Fighter, metres: float, strength: float) -> void:
	if is_instance_valid(foe) and foe.alive():
		var pull: float = minf(metres, foe.position.distance_to(who.position) - 1.2)
		if pull > 0.1:
			who.show_art("pull", foe.position, who.position - foe.position, 1.0)
			who.way_art.touch(foe, foe.position - who.position, strength * who.build.power(who.style()["id"]).damage, 0.0, {"pull": pull})


# --- The robe: the hero is struck

func hit_taken(lost: float, from: Fighter) -> void:
	if from == null or from == who:
		return
	match Craft.plain(who.build.stones.get("robe", "")):
		"frost":
			_soon(func() -> void: _answer(from, "frost", {"chill": _num("robe", "chill")}), 0.0)
		"thunder":
			_taken += 1
			if _taken >= int(_num("robe", "every")):
				_taken = 0
				_soon(func() -> void: _answer(from, "back", {}), 0.0)
		"wind":
			if _rested("robe"):
				_soon(func() -> void:
					who.show_art("wave", who.position, who.facing(), _num("robe", "radius"))
					_around(who.position, _num("robe", "radius"), _num("robe", "share"), {"knock": 1.0}, FeatArt.SHOVE), 0.0)
		"echo":
			var strength: float = minf(lost / who.most_health * 10.0 * _num("robe", "share"), 1.5)
			if strength > 0.02:
				_soon(func() -> void:
					who.show_art("sweep", who.position, who.facing(), _num("robe", "radius"))
					_around(who.position, _num("robe", "radius"), strength), 0.0)
		"fall":
			if who.alive() and who.health < who.most_health * _num("robe", "below") and _rested("robe"):
				who.show_art("charge", who.position, who.facing(), 1.6)
				_soon(func() -> void:
					who.show_art("quake", who.position, who.facing(), _num("robe", "radius"))
					_around(who.position, _num("robe", "radius"), _num("robe", "share"), {"knock": 1.0}, FeatArt.SHOVE))


func _answer(from: Fighter, look: String, more: Dictionary) -> void:
	if is_instance_valid(from) and from.alive():
		who.show_art(look, from.position, from.position - who.position, 1.0)
		who.way_art.touch(from, from.position - who.position, _num("robe", "share") * who.build.power(who.style()["id"]).damage, 1.0, more)


## What is left of the posture that a blow takes.
func steadies() -> float:
	return 1.0 - _num("robe", "steady") if wears("lode", "robe") and who.way_art.near(who.position, _num("robe", "radius")).size() >= int(_num("robe", "crowd")) else 1.0


# --- The shoes: the hero moves

func took_off() -> void:
	_over.clear()


func landed(leap: Leap) -> void:
	_landed = 3.0
	_first = null
	if wears("frost", "shoes"):
		_fields.append({"at": who.position, "left": _num("shoes", "seconds"), "in": 0.0})
	elif wears("fall", "shoes"):
		var high: float = leap.high + maxf(leap.from.y - leap.to.y, 0.0)
		who.show_art("quake", who.position, who.facing(), _num("shoes", "radius"))
		_around(who.position, _num("shoes", "radius"), minf(high * _num("shoes", "share"), _num("shoes", "most")), {"knock": 1.0}, FeatArt.SHOVE)


func dashed() -> void:
	_second = _since_dash < 1.1 and not _second
	_since_dash = 0.0
	if wears("lode", "shoes"):
		var best: Fighter
		for foe: Fighter in who.way_art.near(who.position, _num("shoes", "radius")):
			if best == null or foe.position.distance_to(who.position) < best.position.distance_to(who.position):
				best = foe
		if best != null:
			_soon(func() -> void: _drag(best, _num("shoes", "pull"), _num("shoes", "share")))
	elif wears("echo", "shoes") and _second:
		_soon(func() -> void:
			who.show_art("sweep", who.position, who.facing(), _num("shoes", "radius"))
			_around(who.position, _num("shoes", "radius"), _num("shoes", "share")))


# --- The pendant: what the hero has learned

func dashed_perfectly() -> void:
	if wears("frost", "jade"):
		who.show_art("frost", who.position, who.facing(), _num("jade", "radius") * 0.6)
		_around(who.position, _num("jade", "radius"), _num("jade", "share"), {"chill": _num("jade", "chill")})


func form_started(form: FormClock) -> void:
	if _landed > 0.0 and not form.id.begins_with("air."):
		_landed = 0.0
		_first = form
	if wears("lode", "jade") and who.part_of(form.id) == "ultimate":
		for foe: Fighter in who.way_art.near(who.position, _num("jade", "radius")):
			_drag(foe, _num("jade", "pull"), _num("jade", "share"))


func swapped() -> void:
	if wears("wind", "jade"):
		_quick = _num("jade", "seconds")
		who.show_art("slip", who.position, who.facing(), 1.0)


## What it adds to the pace of the attacks.
func pace() -> float:
	return _num("jade", "speed") if _quick > 0.0 else 0.0


func killed(target: Fighter) -> void:
	if wears("fall", "jade") and target is Foe and (target as Foe).rank() != "fodder" and _rested("jade"):
		for style: Dictionary in who.styles:
			who.kit.ready(style, "ultimate")
		who.show_art("ready", who.position, who.facing(), 1.4)


func hit_landed(hit: Dictionary, id: String) -> void:
	if wears("thunder", "shoes") and _first != null and who.form == _first and hit["last"]:
		who.way_art.again(hit, _num("shoes", "share"))
	if wears("thunder", "jade") and hit["last"] and Ways.part(who.style(), id) == "answer":
		who.way_art.again(hit, _num("jade", "share"))
	elif wears("echo", "jade") and who.art != null:
		_hits += 1
		if _hits >= int(_num("jade", "every")) and _rested("jade"):
			_hits = 0
			var at: Vector3 = hit["target"].position
			var way: Vector3 = hit["direction"]
			who.show_art("charge", at, way, 1.2)
			_soon(func() -> void:
				if who.art != null:
					who.art.release(at, way, _num("jade", "share")))


# --- Time

func tick(delta: float) -> void:
	for slot: String in _waits:
		_waits[slot] = maxf(_waits[slot] - delta, 0.0)
	_landed = maxf(_landed - delta, 0.0)
	_quick = maxf(_quick - delta, 0.0)
	_since_dash += delta
	if who.leap != null and who.leap.high > 0.0 and wears("wind", "shoes"):
		_fly_over(delta)
	for one: Dictionary in _coming.duplicate():
		one["in"] -= delta
		if one["in"] <= 0.0:
			_coming.erase(one)
			if who.alive():
				(one["do"] as Callable).call()
	for field: Dictionary in _fields.duplicate():
		field["in"] -= delta
		field["left"] -= delta
		if field["left"] <= 0.0 or not wears("frost", "shoes"):
			_fields.erase(field)
		elif field["in"] <= 0.0:
			field["in"] = 0.5
			who.show_art("frost", field["at"], Vector3.UP, _num("shoes", "radius") * 0.6)
			_around(field["at"], _num("shoes", "radius"), _num("shoes", "share"), {"chill": _num("shoes", "chill")})


func _fly_over(delta: float) -> void:
	_pass_in -= delta
	if _pass_in > 0.0:
		return
	_pass_in = PASS_EVERY
	var below: Vector3 = who.position
	for foe: Fighter in who.foes:
		if is_instance_valid(foe) and foe.alive() and not _over.has(foe) and Fighter.flat(foe.position).distance_to(Fighter.flat(below)) < _num("shoes", "radius") and absf(foe.position.y - below.y) < 5.0:
			_over.append(foe)
			var power: Power = who.build.power(who.style()["id"])
			who.show_art("pass", below, Vector3.DOWN, 1.4)
			who.way_art.touch(foe, foe.position - below, _num("shoes", "share") * power.damage, power.inner)


## Whether something of it still goes on.
func going() -> bool:
	return not _coming.is_empty() or not _fields.is_empty()


## Another room.
func clear() -> void:
	_waits.clear()
	_coming.clear()
	_fields.clear()
	_over.clear()
	_taken = 0
	_hits = 0
	_landed = 0.0
	_first = null
	_quick = 0.0
	_since_dash = INF
	_second = false
