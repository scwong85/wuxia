class_name Signature
## The small rule of its own that every style has, from "sign" in data/styles/*.json. The 内功 says what blows do, the signature
## how the hero wants to fight. One 内功 is 相合 with each style ("accord"): its numbers and its extra effect then join the rule.
## Like InnerArt it runs only in the game of its owner, and what it does to others travels as ordinary blows.

const FROM: int = 1  ## both arts have to have reached this tier before they are 相合
const BANNER_REACH: float = 4.5
const BANNER_GAIN: float = 1.15
const BANNER_HARM: float = 0.8

static var banners: Array[Dictionary] = []  ## every banner that stands, one's own and those of friends: {at, left}

var who: Fighter
var style: Dictionary
var _apart: Dictionary[Variant, float] = {}  ## waits of its own


static func of(fighter: Fighter, about: Dictionary) -> Signature:
	if not about.has("sign"):
		return null
	var made: Signature = Signatures.make(str(about["sign"]["rule"]))
	made.who = fighter
	made.style = about
	return made


static func accord(about: Dictionary) -> Dictionary:
	return about.get("accord", {})


## True while the active 内功 is the one that this style goes with best.
static func in_accord(about: Dictionary, build: Build) -> bool:
	return build.inner != "" and accord(about).get("inner") == build.inner and build.inner_tier >= FROM and build.tier_of(about["id"]) >= FROM


static func under_banner(at: Vector3) -> bool:
	return banners.any(func(one: Dictionary) -> bool: return (one["at"] as Vector3).distance_to(at) <= BANNER_REACH)


static func raise_banner(at: Vector3, seconds: float) -> void:
	banners.append({"at": at, "left": seconds})


static var deaf: bool = false  ## for the measuring tools: nothing is in accord


# --- For the rules

func chimes() -> bool:
	return in_accord(style, who.build) and not deaf


func num(key: String, otherwise: float = 0.0) -> float:
	var own: float = float(style["sign"].get(key, otherwise))
	return float(accord(style).get(key, own)) if chimes() else own


## How far the style has come makes its rule a little stronger.
func might() -> float:
	return 1.0 + 0.1 * who.build.tier_of(style["id"])


func held() -> bool:
	return who.style()["id"] == style["id"]


func part(id: String) -> String:
	return Kit.part(style, id)


func is_move(id: String, move: String) -> bool:
	return id == "%s.%s" % [style["id"], move]


## True once, and then not again for this many seconds.
func every(key: Variant, seconds: float) -> bool:
	if _apart.has(key):
		return false
	_apart[key] = seconds
	return true


func pass_time(delta: float) -> void:
	for key: Variant in _apart.keys():
		_apart[key] -= delta
		if _apart[key] <= 0.0:
			_apart.erase(key)
	tick(delta)


## What the next 突破 of a style without a teacher asks for, see "deed".
func did() -> void:
	Events.deed_done.emit(who, style["id"])


func near(at: Vector3, reach: float) -> Array[Fighter]:
	return who.way_art.near(at, reach)


## A blow of its own, in the measure of a move. `more` may hold chill, pull, bleed, hold and by.
func touch(foe: Fighter, way: Vector3, strength: float, more: Dictionary = {}, move: String = WayArt.TOUCH) -> void:
	var power: Power = who.build.power(style["id"])
	who.way_art.touch(foe, way, strength * power.damage, power.inner, more, move)


func around(at: Vector3, reach: float, strength: float, more: Dictionary = {}, move: String = WayArt.TOUCH, except: Fighter = null) -> void:
	for foe: Fighter in near(at, reach):
		if foe != except:
			touch(foe, foe.position - at, strength, more, move)


## Everybody within this distance of the way between two places.
func between(from: Vector3, to: Vector3, reach: float) -> Array[Fighter]:
	return who.foes.filter(func(foe: Fighter) -> bool:
		if not foe.alive():
			return false
		var there: Vector2 = Geometry2D.get_closest_point_to_segment(Fighter.flat(foe.position), Fighter.flat(from), Fighter.flat(to))
		return there.distance_to(Fighter.flat(foe.position)) <= reach + Fighter.RADIUS)


## Something that stands on the ground for a while, to be seen by all. `what` is a weapon of people.glb.
func plant(what: String, at: Vector3, seconds: float) -> void:
	who.show_art("plant:" + what, at, who.facing(), minf(seconds / 4.0, 4.0))


## A straight line of ink that all see: "rope", "thread", "line", "chalk" or "beam". An end at somebody's place goes along with them.
func line(what: String, from: Vector3, to: Vector3) -> void:
	who.show_art("line:" + what, from, (to - from).normalized() if from.distance_to(to) > 0.05 else who.facing(), from.distance_to(to))


func lift(what: String, at: Vector3) -> void:
	who.show_art("lift:" + what, at, who.facing(), 1.0)


# --- What a rule may say

func tick(_delta: float) -> void:
	pass


## The move as it is now: longer, wider, further. It is asked more than once, so it must not change anything.
func shaped(move: Dictionary, _id: String) -> Dictionary:
	return move


func chain(moves: Array) -> Array:
	return moves


func strong(moves: Array, _when: String) -> Array:
	return moves


func form_started(_form: FormClock) -> void:
	pass


func hit_landing(_target: Fighter, _move: Dictionary, _power: Power, _id: String) -> void:
	pass


func hit_landed(_hit: Dictionary, _id: String) -> void:
	pass


func killed(_target: Fighter) -> void:
	pass


func dashed(_from: Vector3) -> void:
	pass


## `at_beat` is false for a button that is only held down.
func pressed(_action: String, _by_hand: bool) -> void:
	pass


## A missile of this style came back to the hand.
func caught() -> void:
	pass


## True when this blow slips past by itself.
func slips(_from: Fighter, _move: Dictionary) -> bool:
	return false


func turns() -> bool:
	return false


func hit_taken(_lost: float, _from: Fighter) -> void:
	pass


## What is left of harm.
func harm() -> float:
	return 1.0


func pace() -> float:
	return 1.0


func steady() -> bool:
	return false


## What the gauge at the strong button shows: this many dots of so many, and a ring from 0 to 1.
func marks() -> int:
	return 0


func most() -> int:
	return 0


func stored() -> float:
	return 0.0


## A new room, or a new start.
func clear() -> void:
	_apart.clear()
