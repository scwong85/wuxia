class_name Kit
## The six buttons on trial: a basic attack, a strong one and an ultimate for each weapon, with waiting times instead
## of 真气, and a dash that turns a blow away when it comes at the right moment. A fighter without a kit fights the old way.
##
## A style says in "arts" which of its moves these are, and from which tier on:
##   "chain": [{tier, moves}], "strong": {seconds, moves: [{when, tier, move}]}, "ultimate": {seconds, moves: [{tier, move}]}
## `when` is plain, dash (right after a dash), hold (the button stays down) or counter (after a perfect dash).

const PERFECT_MS: float = 180.0  ## a blow that lands this soon after the press is turned away
const OPENING: float = 1.3  ## seconds in which the strong attack is a counter
const AFTER_DASH: float = 0.3
const DASH_APART: float = 0.55  ## seconds between two dashes, unless the first was perfect
const SOON: float = 0.15  ## a press this early waits
const HIT_BACK: Dictionary[String, float] = {"strong": 0.35, "ultimate": 0.6}  ## seconds that a hit takes off
const HIT_APART: float = 0.1  ## a crowd hit at once counts as one
const PERFECT_BACK: float = 4.0  ## and what a perfect dash takes off the ultimate
const WHENS: PackedStringArray = ["plain", "dash", "hold", "counter"]

var free: bool = false  ## no waiting at all, for practice
var dash_wait: float = 0.0
var opening: float = 0.0
var since_dash: float = INF
var _waits: Dictionary[String, float] = {}
var _since_hit: float = INF


## What a style does with the buttons. Those without "arts" lend their forms.
static func arts(style: Dictionary) -> Dictionary:
	if style.has("arts"):
		return style["arts"]
	var forms: Array = style["forms"]
	return {
		"chain": [{"tier": 0.0, "moves": style["chain"]}],
		"strong": {"seconds": 7.0, "moves": [
			{"when": "plain", "tier": 0.0, "move": forms[1]}, {"when": "dash", "tier": 1.0, "move": forms[0]},
			{"when": "hold", "tier": 2.0, "move": forms[3]}, {"when": "counter", "tier": 0.0, "move": style.get("counter", forms[0])}]},
		"ultimate": {"seconds": 50.0, "moves": [{"tier": 0.0, "move": forms[4]}]},
	}


static func chain(style: Dictionary, tier: int) -> Array:
	var best: Array = style["chain"]
	for one: Dictionary in arts(style)["chain"]:
		if tier >= int(one["tier"]):
			best = one["moves"]
	return best


## The strong move for this moment, or "" when the style has none for it yet.
static func strong(style: Dictionary, tier: int, when: String) -> String:
	return _last(arts(style)["strong"]["moves"].filter(func(one: Dictionary) -> bool: return one["when"] == when), tier)


static func ultimate(style: Dictionary, tier: int) -> String:
	return _last(arts(style)["ultimate"]["moves"], tier)


static func _last(moves: Array, tier: int) -> String:
	var found: String = ""
	for one: Dictionary in moves:
		if tier >= int(one["tier"]):
			found = one["move"]
	return found


static func seconds(style: Dictionary, button: String) -> float:
	return float(arts(style)[button]["seconds"])


## Seconds until the strong attack or the ultimate of this style is ready.
func wait(style: Dictionary, button: String) -> float:
	return 0.0 if free else _waits.get(_key(style, button), 0.0)


func spend(style: Dictionary, button: String) -> void:
	_waits[_key(style, button)] = seconds(style, button)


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
