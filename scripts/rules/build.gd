class_name Build
## What a fighter has learned and wears, as numbers: the active 内功, mastery, lasting passives and equipment.
## `modify` of a 内功 holds factors (0.97). Passives and `extra` hold shares to add (0.05), or plain amounts for names in PLAIN.

const TIERS: PackedStringArray = ["初窥门径", "登堂入室", "炉火纯青", "登峰造极"]
const TOP: int = 3
const DAMAGE: PackedFloat32Array = [1.0, 1.07, 1.15, 1.25]
const POSTURE: PackedFloat32Array = [1.0, 1.05, 1.1, 1.18]
const PLAIN: PackedStringArray = ["dodgeWindowMs", "qiOnKill", "cancelEarlyMs", "parryWindowMs"]
const WIDTHS: PackedFloat32Array = [0.72, 0.95, 1.05, 1.2]  ## how thick each tier paints

var inner: String = ""  ## the active 内功, or "" for none
var inner_tier: int = 0
var style_tiers: Dictionary[String, int] = {}
var mastered: PackedStringArray = []  ## every 内功 whose passive stays
var extra: Dictionary[String, float] = {}  ## from equipment and level


func about() -> Dictionary:
	return StyleData.inner(inner)


func inner_ink() -> Color:
	return Color(str(about()["ink"])) if inner != "" else Color.TRANSPARENT


func tier_of(style: String) -> int:
	return clampi(style_tiers.get(style, 0), 0, TOP)


## Everything that multiplies `key`, such as "damage", "posture", "speed", "qiCost", "mostPosture" or "reach".
func factor(key: String) -> float:
	var own: float = float(about().get("modify", {}).get(key, 1.0)) if inner != "" else 1.0
	return own * maxf(1.0 + _added(key), 0.1)


## Everything that adds to `key`, for the names in PLAIN.
func plus(key: String) -> float:
	var own: float = float(about().get("modify", {}).get(key, 0.0)) if inner != "" else 0.0
	return own + _added(key)


func _added(key: String) -> float:
	var total: float = extra.get(key, 0.0)
	for id: String in mastered:
		total += float(StyleData.inner(id).get("passive", {}).get(key, 0.0))
	return total


## The numbers of the active rule at the present tier.
func rule() -> Dictionary:
	return about()["tiers"][clampi(inner_tier, 0, TOP)]


## What this build does to a hit before the rule of its 内功 has a say. `place` is the form's place, 1 to 5, or 0.
func power(style: String, place: int = 0) -> Power:
	var made: Power = Power.new()
	var tier: int = tier_of(style)
	made.damage = DAMAGE[tier] * factor("damage") * (1.0 + extra.get("form%d.damage" % place, 0.0))
	made.posture = POSTURE[tier] * factor("posture") * (1.0 + extra.get("form%d.posture" % place, 0.0))
	made.knock = factor("knockback")
	return made


## A move as this fighter performs it: earlier cancels, longer reach, and strokes that grow with mastery.
func tune(move: Dictionary, style: String, place: int = 0) -> Dictionary:
	var made: Dictionary = move.duplicate()
	var early: float = minf(plus("cancelEarlyMs"), float(move["cancelFromMs"]) * 0.2)  # quick moves gain less
	if early > 0.0:
		var last: float = float(move["hitWindowsMs"][-1][1])
		made["cancelFromMs"] = maxf(float(move["cancelFromMs"]) - early, last)
		made["dodgeFromMs"] = minf(maxf(float(move["dodgeFromMs"]) - early, last), made["cancelFromMs"])
	var reach: float = factor("reach") * (1.0 + extra.get("form%d.reach" % place, 0.0))
	if reach != 1.0:
		var shape: Dictionary = move["shape"].duplicate()
		for size: String in ["radius", "length", "width", "range"]:
			if shape.has(size):
				shape[size] = float(shape[size]) * reach
		made["shape"] = shape
	made["strokes"] = _strokes(move["strokes"], tier_of(style), reach)
	return made


func _strokes(plain: Array, tier: int, reach: float) -> Array:
	var made: Array = []
	for one: Dictionary in plain:
		var look: Dictionary = one.duplicate()
		look["width"] = float(one["width"]) * WIDTHS[tier]
		look["reach"] = float(one.get("reach", 0.0)) + (reach - 1.0) * 2.0
		look["layer"] = 0
		made.append(look)
		if tier >= 2:  # a second brush in the colour of the 内功, further in and drier
			var under: Dictionary = look.duplicate()
			under["width"] = float(look["width"]) * 0.55
			under["reach"] = float(look["reach"]) - 0.45
			under["life"] = float(look["life"]) * 1.35
			under["layer"] = 1
			made.append(under)
		if inner != "" and rule().has("echo"):
			var late: Dictionary = look.duplicate()
			late["width"] = float(look["width"]) * 0.7
			late["late"] = 0.16
			late["layer"] = 2
			made.append(late)
	return made


## What friends have to know to show this fighter as it is.
func to_wire() -> Dictionary:
	return {"inner": inner, "innerTier": inner_tier, "tiers": style_tiers.duplicate(), "speed": snappedf(factor("speed"), 0.01)}


static func from_wire(about_it: Dictionary) -> Build:
	var made: Build = Build.new()
	if about_it.get("inner") is String and StyleData.inners().has(about_it["inner"]):
		made.inner = about_it["inner"]
	if about_it.get("innerTier") is int:
		made.inner_tier = clampi(about_it["innerTier"], 0, TOP)
	if about_it.get("tiers") is Dictionary:
		for id: Variant in about_it["tiers"]:
			if id is String and about_it["tiers"][id] is int and made.style_tiers.size() < 20:
				made.style_tiers[id] = clampi(about_it["tiers"][id], 0, TOP)
	return made
