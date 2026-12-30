class_name Build
## What a fighter has learned and wears, as numbers: the active 内功, mastery, lasting passives and equipment.
## `modify` of a 内功 holds factors (0.97). Passives and `extra` hold shares to add (0.05), or plain amounts for names in PLAIN.

const TIERS: PackedStringArray = ["初窥门径", "登堂入室", "炉火纯青", "登峰造极"]
const TOP: int = 3
## By level (重), with one entry before the first.
const DAMAGE: PackedFloat32Array = [1.0, 1.0, 1.025, 1.05, 1.07, 1.1, 1.125, 1.15, 1.18, 1.215, 1.25]
const POSTURE: PackedFloat32Array = [1.0, 1.0, 1.017, 1.033, 1.05, 1.067, 1.083, 1.1, 1.125, 1.15, 1.18]
const MIGHT: float = 0.02  ## what a level of a 内功 between two breakthroughs adds to its effect
const PLAIN: PackedStringArray = ["dodgeWindowMs", "qiOnKill", "cancelEarlyMs", "perfectMs", "mostQi", "keen", "thorns", "ailing", "mend", "lifeOnKill"]
## No sum of 内功, level, attributes and equipment goes past these.
const LIMITS: Dictionary[String, Vector2] = {"wait": Vector2(0.65, 9.0), "speed": Vector2(0.1, 1.2), "harm": Vector2(0.6, 9.0), "leapCost": Vector2(0.5, 9.0)}
const MOST_PERFECT_MS: float = 35.0  ## more, or an ordinary dash (230 ms) would always be a perfect one
const WIDTHS: PackedFloat32Array = [0.72, 0.95, 1.05, 1.2]  ## how thick each tier paints

var inner: String = ""  ## the active 内功, or "" for none
var inner_tier: int = 0
var style_tiers: Dictionary[String, int] = {}
var kept: Dictionary[String, float] = {}  ## 内功 -> the share of its passive that stays, whichever is active
var levels: Dictionary[String, int] = {}  ## 1 to 10 for styles and 内功; what is missing is the first level of its tier
var ways: Dictionary[String, Array] = {}  ## style -> the 变招 chosen at each breakthrough, see Ways
var inner_way: int = Ways.NONE
var extra: Dictionary[String, float] = {}  ## from equipment and level
var epiphanies: PackedStringArray = []  ## what has come on this journey, see Epiphanies
var stones: Dictionary[String, String] = {}  ## in robe, shoes and pendant, see StoneArt
var feats: PackedStringArray = []  ## what the attributes have brought, see FeatArt


func about() -> Dictionary:
	return StyleData.inner(inner)


func inner_ink() -> Color:
	return Color(str(about()["ink"])) if inner != "" else Color.TRANSPARENT


func tier_of(style: String) -> int:
	return clampi(style_tiers.get(style, 0), 0, TOP)


func level_of(id: String) -> int:
	return levels.get(id, Mastery.level_of(inner_tier if id == inner else tier_of(id)))


## What changes this move, or {}: the 变招 that was chosen, with everything that has come on the road.
func way_for(style: Dictionary, id: String) -> Dictionary:
	var own: Dictionary = Ways.for_move(style, ways[style["id"]], tier_of(style["id"]), id) if ways.has(style.get("id", "")) else {}
	return own if epiphanies.is_empty() else Epiphanies.on_top(own, epiphanies, style, Ways.part(style, id))


## Everything that multiplies `key`, such as "damage", "posture", "speed", "wait", "mostPosture" or "reach".
func factor(key: String) -> float:
	var own: float = float(about().get("modify", {}).get(key, 1.0)) if inner != "" else 1.0
	var all: float = own * maxf(1.0 + _added(key), 0.1)
	return clampf(all, LIMITS[key].x, LIMITS[key].y) if LIMITS.has(key) else all


## What is left of a blow of which this share is 内劲. Clothes may hold off one kind more than the other.
func harm(inner_share: float) -> float:
	var own: float = float(about().get("modify", {}).get("harm", 1.0)) if inner != "" else 1.0
	return clampf(own * (1.0 + _added("harm") + lerpf(extra.get("outer.harm", 0.0), extra.get("inner.harm", 0.0), inner_share)), LIMITS["harm"].x, LIMITS["harm"].y)


## Everything that adds to `key`, for the names in PLAIN.
func plus(key: String) -> float:
	var own: float = float(about().get("modify", {}).get(key, 0.0)) if inner != "" else 0.0
	var all: float = own + _added(key)
	return minf(all, MOST_PERFECT_MS) if key == "perfectMs" else all


func _added(key: String) -> float:
	var total: float = extra.get(key, 0.0)
	for id: String in kept:
		total += float(StyleData.inner(id).get("passive", {}).get(key, 0.0)) * kept[id]
	return total


## The numbers of the active rule at the present tier, with the choice that was made. "might" grows with every level.
func rule() -> Dictionary:
	var made: Dictionary = (about()["tiers"][clampi(inner_tier, 0, TOP)] as Dictionary).duplicate()
	made["might"] = 1.0 + MIGHT * (level_of(inner) - 1 - inner_tier)
	if inner_tier >= Ways.INNER_TIER and inner_way >= 0:
		var factors: Dictionary = about()["ways"][inner_way]["factors"]
		for key: String in factors:
			if key in ["wide", "windborne"]:
				made[key] = float(made.get(key, 1.0)) * float(factors[key])
			elif made.has(key):
				made[key] = float(made[key]) * float(factors[key])
	return made


## What this build does to a hit before the rule of its 内功 has a say. `part` is the button of the move, see Kit.part.
func power(style: String, part: String = "") -> Power:
	var made: Power = Power.new()
	var level: int = level_of(style)
	var kinds: Vector2 = _schooled(style)
	made.damage = DAMAGE[level] * factor("damage") * (kinds.x + kinds.y) * StyleData.might(style) * (1.0 + extra.get(part + ".damage", 0.0))
	made.inner = kinds.y / (kinds.x + kinds.y)
	made.posture = POSTURE[level] * factor("posture") * StyleData.might(style) * (1.0 + extra.get(part + ".posture", 0.0))
	made.knock = factor("knockback")
	return made


## A style's shares of 外功 and 内劲, with what the attributes add to each. All shares of a hero add up, so this comes on top
## of "damage" as if it stood in the same sum.
func _schooled(style: String) -> Vector2:
	if style == "":
		return Vector2(1.0, 0.0)
	var share: Vector2 = StyleData.shares(style)
	var sum: float = 1.0 + _added("damage")
	return share * Vector2(1.0 + extra.get("outer." + StyleData.drives(style), 0.0) / sum, 1.0 + extra.get("inner", 0.0) / sum)


## A move as this fighter performs it: earlier cancels, longer reach, and strokes that grow with mastery.
func tune(move: Dictionary, style: String, part: String = "", way: Dictionary = {}, grown: float = 1.0) -> Dictionary:
	var made: Dictionary = move.duplicate()
	var early: float = minf(plus("cancelEarlyMs"), float(move["cancelFromMs"]) * 0.2)  # quick moves gain less
	if early > 0.0:
		var last: float = float(move["hitWindowsMs"][-1][1])
		made["cancelFromMs"] = maxf(float(move["cancelFromMs"]) - early, last)
		made["dodgeFromMs"] = minf(maxf(float(move["dodgeFromMs"]) - early, last), made["cancelFromMs"])
	var reach: float = factor("reach") * (1.0 + extra.get(part + ".reach", 0.0)) * float(way.get("reach", 1.0))
	if not way.is_empty():
		made["shape"] = Ways.shape(move["shape"], way)
	if reach != 1.0:
		var shape: Dictionary = made["shape"].duplicate()
		for size: String in ["radius", "length", "width", "range"]:
			if shape.has(size):
				shape[size] = float(shape[size]) * reach
		made["shape"] = shape
	made["strokes"] = _strokes(move["strokes"], tier_of(style), reach, grown, StyleData.load_style(style).get("brush", {}) if style != "" else {})
	return made


## `grown` is how much larger the small rule of the style has made this move. The brush grows with it.
func _strokes(plain: Array, tier: int, reach: float, grown: float, brush: Dictionary) -> Array:
	var made: Array = []
	for one: Dictionary in plain:
		var look: Dictionary = one.duplicate()
		look["width"] = float(one["width"]) * WIDTHS[tier] * grown
		look["reach"] = float(one.get("reach", 0.0)) + (reach * grown - 1.0) * 2.0
		if look.has("size"):
			look["size"] = float(one["size"]) * reach * grown
		if brush.has("late"):  # the cut opens when the blade is long past
			look["late"] = float(brush["late"])
		look["layer"] = 0
		made.append(look)
		if tier >= 2:  # a second brush in the colour of the 内功, further in and drier
			var under: Dictionary = look.duplicate()
			under["width"] = float(look["width"]) * 0.55
			under["reach"] = float(look["reach"]) - 0.45
			under["life"] = float(look["life"]) * 1.35
			if under.has("size"):
				under["size"] = float(look["size"]) * 0.93
			under["layer"] = 1
			made.append(under)
		if brush.has("echo"):  # the shadow strikes a moment later
			var pale: Dictionary = look.duplicate()
			pale["late"] = float(brush["echo"])
			pale["reach"] = float(look["reach"]) + 0.35
			pale["life"] = float(look["life"]) * 1.3
			pale["layer"] = 3
			made.append(pale)
		if inner != "" and rule().has("echo"):
			var late: Dictionary = look.duplicate()
			late["width"] = float(look["width"]) * 0.7
			late["late"] = 0.16
			late["layer"] = 2
			made.append(late)
	return made


## What friends have to know to show this fighter as it is.
func to_wire() -> Dictionary:
	return {"inner": inner, "innerTier": inner_tier, "tiers": style_tiers.duplicate(), "ways": ways.duplicate(true), "epiphanies": Array(epiphanies), "speed": snappedf(factor("speed"), 0.01)}


static func from_wire(about_it: Dictionary) -> Build:
	var made: Build = Build.new()
	if about_it.get("inner") is String and StyleData.inners().has(about_it["inner"]):
		made.inner = about_it["inner"]
	if about_it.get("innerTier") is int:
		made.inner_tier = clampi(about_it["innerTier"], 0, TOP)
	if about_it.get("tiers") is Dictionary:
		for id: Variant in about_it["tiers"]:
			if id is String and about_it["tiers"][id] is int and made.style_tiers.size() < 40:
				made.style_tiers[id] = clampi(about_it["tiers"][id], 0, TOP)
	if about_it.get("ways") is Dictionary:
		for id: Variant in about_it["ways"]:
			if id is String and made.ways.size() < 40:
				made.ways[id] = Ways.tidy(about_it["ways"][id])
	made.epiphanies = Epiphanies.tidy(about_it.get("epiphanies"))
	return made
