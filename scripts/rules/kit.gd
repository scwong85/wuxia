class_name Kit
## The six buttons of a hero: a basic attack, a strong one and an ultimate for each weapon, with waiting times, a dash
## that turns a blow away when it comes at the right moment, 轻功 and the swap. 真气 is only for 轻功.
##
## A style says in "arts" which of its moves these are, and from which tier on:
##   "chain": [{tier, moves}], "strong": {seconds, moves: [{when, tier, moves}]}, "ultimate": {seconds, moves: [{tier, move}]}
## `when` is plain, dash (right after a dash) or counter (after a perfect dash). The moves of a strong attack follow each
## other by themselves.

const PERFECT_MS: float = 180.0  ## a blow that lands this soon after the press is turned away
const OPENING: float = 1.3  ## seconds in which the strong attack is a counter
const AFTER_DASH: float = 0.3
const DASH_APART: float = 0.55  ## seconds between two dashes, unless the first was perfect
const SOON: float = 0.15  ## a press this early waits
const HIT_BACK: Dictionary[String, float] = {"strong": 0.35, "ultimate": 0.6}  ## seconds that a hit takes off
const HIT_APART: float = 0.1  ## a crowd hit at once counts as one
const PERFECT_BACK: float = 4.0  ## and what a perfect dash takes off the ultimate
const WHENS: PackedStringArray = ["plain", "dash", "counter"]

var free: bool = false  ## no waiting at all, for practice
var pace: float = 1.0  ## equipment shortens the waits
var dash_wait: float = 0.0
var opening: float = 0.0
var since_dash: float = INF
var _waits: Dictionary[String, float] = {}
var _since_hit: float = INF


# --- What a style does with the buttons

static func chain(style: Dictionary, tier: int) -> Array:
	return _last(style["arts"]["chain"], tier).get("moves", [])


## The moves of a strong attack at this moment, one after another; empty when the style has none for it yet.
static func strong(style: Dictionary, tier: int, when: String = "plain") -> Array:
	return _last(style["arts"]["strong"]["moves"].filter(func(one: Dictionary) -> bool: return one["when"] == when), tier).get("moves", [])


static func ultimate(style: Dictionary, tier: int) -> String:
	return _last(style["arts"]["ultimate"]["moves"], tier)["move"]


static func _last(entries: Array, tier: int) -> Dictionary:
	var found: Dictionary = {}
	for one: Dictionary in entries:
		if tier >= int(one["tier"]):
			found = one
	return found


## Which button a move belongs to: "basic", "strong", "ultimate" or "".
static func part(style: Dictionary, id: String) -> String:
	if not style.has("arts"):
		return ""
	for button: String in style["arts"].get("more", {}):  # moves that only the signature of the style brings
		if id in style["arts"]["more"][button]:
			return button
	for one: Dictionary in style["arts"]["chain"]:
		if id in one["moves"]:
			return "basic"
	for one: Dictionary in style["arts"]["strong"]["moves"]:
		if id in one["moves"]:
			return "strong"
	for one: Dictionary in style["arts"]["ultimate"]["moves"]:
		if id == one["move"]:
			return "ultimate"
	return ""


## What this tier of a style brings, in words.
static func news(style: Dictionary, tier: int) -> PackedStringArray:
	var moves: Dictionary = style["moves"]
	var found: PackedStringArray = []
	var titles: Callable = func(ids: Array) -> String: return " → ".join(PackedStringArray(ids.map(func(id: String) -> String: return moves[id]["name"])))
	var starts: Callable = func(one: Dictionary) -> bool: return int(one["tier"]) == tier
	for one: Dictionary in style["arts"]["chain"].filter(starts):
		found.append(Words.say("攻: a chain of %d") % one["moves"].size())
	for one: Dictionary in style["arts"]["strong"]["moves"].filter(starts):
		found.append("%s: %s" % [Words.say({"plain": "强", "dash": "强 after a dash", "counter": "强 after a perfect dash"}[one["when"]]), titles.call(one["moves"])])
	for one: Dictionary in style["arts"]["ultimate"]["moves"].filter(starts):
		found.append(Words.say("绝: %s") % moves[one["move"]]["name"])
	return found


# --- Waiting

func whole(style: Dictionary, button: String) -> float:
	return float(style["arts"][button]["seconds"]) * pace


## Seconds until the strong attack or the ultimate of this style is ready.
func wait(style: Dictionary, button: String) -> float:
	return 0.0 if free else _waits.get(_key(style, button), 0.0)


func spend(style: Dictionary, button: String) -> void:
	_waits[_key(style, button)] = whole(style, button)


func _key(style: Dictionary, button: String) -> String:
	return "%s.%s" % [style["id"], button]


func tick(delta: float) -> void:
	for key: String in _waits:
		_waits[key] = maxf(_waits[key] - delta, 0.0)
	dash_wait = maxf(dash_wait - delta, 0.0)
	opening = maxf(opening - delta, 0.0)
	since_dash += delta
	_since_hit += delta


## Hits bring the arts of the weapon in hand back sooner.
func struck(style: Dictionary) -> void:
	if _since_hit < HIT_APART:
		return
	_since_hit = 0.0
	for button: String in HIT_BACK:
		_shorten(style, button, HIT_BACK[button])


## A 变招 that hurries both arts.
func sooner(style: Dictionary, seconds: float) -> void:
	for button: String in ["strong", "ultimate"]:
		_shorten(style, button, seconds)


func ready(style: Dictionary, button: String = "strong") -> void:
	_waits[_key(style, button)] = 0.0


func dashed() -> void:
	dash_wait = DASH_APART
	since_dash = 0.0


## A blow was dashed away from at the last moment: the strong attack is ready at once.
func perfect(style: Dictionary) -> void:
	dash_wait = 0.0
	opening = OPENING
	_waits[_key(style, "strong")] = 0.0
	_shorten(style, "ultimate", PERFECT_BACK)


func _shorten(style: Dictionary, button: String, by: float) -> void:
	var key: String = _key(style, button)
	_waits[key] = maxf(_waits.get(key, 0.0) - by, 0.0)


func reset() -> void:
	_waits.clear()
	dash_wait = 0.0
	opening = 0.0
