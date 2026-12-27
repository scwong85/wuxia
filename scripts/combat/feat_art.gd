class_name FeatArt
## What the milestones of the attributes do in a fight, see "feats" in data/attributes.json. Like WayArt it runs only in the
## game of its owner. Blows travel as air.touch and the heavy air.shove; the image and the slow time are told to the others as
## something to be seen, and Stage applies them to the enemies in every game.

const ALL: PackedStringArray = ["quake", "tumble", "shockwave", "landing", "decoy", "still", "mend", "firm", "cling", "full", "release", "twice",
	"ready", "flow", "both"]
const SHOVE: String = "air.shove"
const NEAR: float = 3.4
const FLIGHT: float = 0.45  ## seconds that a thrown enemy can knock over others
const LANDING: float = 1.2  ## seconds after a leap
const IMAGE_TIME: float = 1.4  ## how long enemies believe in the image
const IMAGE_APART: float = 4.0
const FIRM_APART: float = 8.0
const RELEASE_APART: float = 5.0
const STILL_REACH: float = 5.0
const STILL_TIME: float = 1.2
const FULL: float = 0.1
const MEND: float = 0.1

var who: Fighter
var _waits: Dictionary[String, float] = {}
var _clung: bool = false
var _landing: bool = false
var _flying: Array[Dictionary] = []


func _init(fighter: Fighter) -> void:
	who = fighter


func has(id: String) -> bool:
	return who.build.feats.has(id)


## True when it is there and has rested; then it rests again.
func _takes(id: String, apart: float) -> bool:
	if not has(id) or _waits.get(id, 0.0) > 0.0:
		return false
	_waits[id] = apart
	return true


# --- The hero strikes

func season(power: Power) -> void:
	if has("full") and who.qi > who.most_qi * 0.5:
		power.add_inner(1.0 + FULL * power.inner)


func hit_landed(hit: Dictionary, id: String) -> void:
	var target: Fighter = hit["target"]
	var way: Vector3 = hit["direction"]
	var power: Power = hit["power"]
	if _landing and has("landing") and (who.leap == null or id == "air.plunge"):
		_landing = false
		who.show_art("shove", target.position, way, 1.2)
		who.way_art.touch(target, way, 0.4, power.inner, {}, SHOVE)
	if hit["move"].get("finisher", false):
		_finished(target, power)
	if hit["result"] == "break":
		broke(target)
	if hit["heavy"] and has("tumble") and target.alive():
		_flying.append({"target": target, "left": FLIGHT, "met": [target], "power": power})
	if hit["last"] and has("twice") and who.art != null and who.part_of(id) == "ultimate" and _takes("twice", 2.0):
		who.show_art("charge", target.position, way, 1.6)
		who.art.release(target.position, way, 2.0)
	if has("full") and hit["heavy"] and who.qi > who.most_qi * 0.5:
		who.show_art("brim", target.position, way, 0.8)


func _finished(target: Fighter, power: Power) -> void:
	if has("quake"):
		who.show_art("quake", target.position, who.facing(), NEAR)
		_strike_all(target, 0.8, power.inner)
	if has("mend") and who.alive():
		who.health = minf(who.health + who.most_health * MEND, who.most_health)
		who.show_art("mend", who.position, Vector3.UP, 1.2)
	if has("ready"):
		who.kit.ready(who.style())
		who.show_art("ready", who.position, who.facing(), 1.0)


## A posture has given way, here or in the game that keeps the enemies.
func broke(target: Fighter) -> void:
	if has("shockwave"):
		who.show_art("quake", target.position, who.facing(), NEAR + 0.6)
		_strike_all(target, 0.5, 0.0)


func _strike_all(middle: Fighter, strength: float, inner: float) -> void:
	for foe: Fighter in who.way_art.near(middle.position, NEAR):
		if foe != middle:
			who.way_art.touch(foe, foe.position - middle.position, strength, inner, {}, SHOVE)


# --- The hero moves

func dashed() -> void:
	if _takes("decoy", IMAGE_APART):
		who.show_art("decoy", who.position, who.facing(), 1.0)


func dashed_perfectly() -> void:
	if has("still"):
		who.show_art("still", who.position, who.facing(), 1.0)
	if has("both"):
		for style: Dictionary in who.styles:
			who.kit.ready(style)
		who.show_art("ready", who.position, who.facing(), 1.0)


func swapped() -> void:
	if who.art != null and _takes("release", RELEASE_APART):
		who.art.release(who.position, who.facing(), 1.0)


# --- The hero is struck

func stands_firm() -> bool:
	if not _takes("firm", FIRM_APART):
		return false
	who.show_art("firm", who.position, who.facing(), 1.0)
	return true


func clings() -> bool:
	if _clung or not has("cling"):
		return false
	_clung = true
	who.show_art("cling", who.position, Vector3.UP, 1.6)
	return true


# --- Time

func tick(delta: float) -> void:
	for id: String in _waits:
		_waits[id] = maxf(_waits[id] - delta, 0.0)
	if who.leap != null:
		_landing = true
	elif who.since_leap > LANDING:
		_landing = false
	for one: Dictionary in _flying.duplicate():
		one["left"] -= delta
		if one["left"] <= 0.0 or not is_instance_valid(one["target"]):
			_flying.erase(one)
			continue
		var target: Fighter = one["target"]
		if target.push.length() < 1.5:
			continue
		for foe: Fighter in who.way_art.near(target.position, 0.7):
			if not one["met"].has(foe):
				one["met"].append(foe)
				who.show_art("shove", foe.position, target.push.normalized(), 1.0)
				who.way_art.touch(foe, target.push, 0.45, 0.0, {}, SHOVE)


## Another room.
func clear() -> void:
	_waits.clear()
	_flying.clear()
	_clung = false
