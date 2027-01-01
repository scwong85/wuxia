class_name Loot
## What a hero can find and what it is worth. An item is {base, grade, traits: [[id, amount], ...]}; the texts are in data/gear.json.
## A weapon also has a "family", which decides the styles it can be used with.

const SLOTS: PackedStringArray = ["weapon", "robe", "shoes", "jade"]
const HANDS: PackedStringArray = ["weapon", "weapon2"]  ## where the weapons of the first and the second hand are worn
const PLACES: PackedStringArray = ["weapon", "weapon2", "robe", "shoes", "jade"]  ## everywhere something can be worn
const OWN_KIND: float = 0.7  ## chance that a weapon is of a kind the hero can use
const MOST: int = 40  ## items in the bag
const BEST: int = 3  ## the highest grade
const LOCAL: float = 0.5  ## chance that a find is one of those that this land is known for

static var region: Array = []  ## what they are, "known" of an area


## The chance of each grade at a difficulty (1 to 5), from "chances" in data/gear.json. `luck` (0 to 1), as for a chest or a boss,
## makes the better grades likelier, but never opens one that this difficulty does not have. Nothing is better than `finest`.
static func chances(tier: int, luck: float = 0.0, finest: int = BEST) -> PackedFloat32Array:
	var about: Dictionary = StyleData.gear()["chances"]
	var row: Array = about["tiers"][clampi(tier, 1, about["tiers"].size()) - 1]
	var better: float = 1.0 + float(about["luck"]) * luck
	var made: PackedFloat32Array = [0.0, minf(float(row[0]) * (1.0 + 0.5 * luck), 0.75), float(row[1]) * better, float(row[2]) * better]
	for level: int in range(BEST, finest, -1):  # what may not be there yet is one grade less
		made[level - 1] += made[level]
		made[level] = 0.0
	made[1] = clampf(made[1], 0.0, 1.0 - made[2] - made[3])
	made[0] = maxf(1.0 - made[1] - made[2] - made[3], 0.0)
	return made


static func grade(rng: RandomNumberGenerator, tier: int, luck: float = 0.0, finest: int = BEST) -> int:
	var left: float = rng.randf()
	var all: PackedFloat32Array = chances(tier, luck, finest)
	for level: int in range(BEST, 0, -1):
		left -= all[level]
		if left < 0.0:
			return level
	return 0


static func roll(rng: RandomNumberGenerator, tier: int, luck: float = 0.0, slot: String = "", known: Array = [], finest: int = BEST) -> Dictionary:
	var data: Dictionary = StyleData.gear()
	var fits: Callable = func(id: String) -> bool: return slot == "" or data["items"][id]["slot"] == slot
	var bases: Array = region.filter(fits)
	if bases.is_empty() or rng.randf() > LOCAL:
		bases = data["items"].keys().filter(func(id: String) -> bool: return fits.call(id) and not data["items"][id].get("given", false) and not data["items"][id].get("local", false))
	var level: int = grade(rng, tier, luck, finest)
	var item: Dictionary = {"base": bases[rng.randi() % bases.size()], "grade": level, "tier": tier, "traits": []}
	var left: Array = data["traits"].keys()
	for i: int in int(data["grades"][level]["traits"]):
		var id: String = left.pop_at(rng.randi() % left.size())
		var about: Dictionary = data["traits"][id]
		# Deeper dungeons roll in the upper part of the range.
		var share: float = clampf(rng.randf() * 0.7 + (tier - 1) * 0.075, 0.0, 1.0)
		item["traits"].append([id, roundi(lerpf(about["low"], about["high"], share))])
	if slot_of(item) == "weapon":
		var kinds: Array = known if not known.is_empty() and rng.randf() < OWN_KIND else StyleData.families().keys()
		item["family"] = kinds[rng.randi() % kinds.size()]
	return item


## The simple weapon that comes with a style. It is never sold, so nobody ends up without one.
static func simple(family: String) -> Dictionary:
	return {"base": "plain", "grade": 0, "tier": 1, "traits": [], "family": family}


## A piece that there is only one of, see "named" in data/gear.json.
static func named(id: String) -> Dictionary:
	return {"base": id, "grade": 2, "tier": 2, "traits": [], "family": StyleData.gear()["items"][id].get("family", "sword")} if StyleData.gear()["items"][id]["slot"] == "weapon" else {"base": id, "grade": 2, "tier": 2, "traits": []}


static func is_simple(item: Dictionary) -> bool:
	return not item.is_empty() and about(item).get("given", false)


static func family_of(item: Dictionary) -> String:
	return item.get("family", "sword")


## The name with the kind of weapon: 寒铁剑, Cold Iron Sword.
static func name_of(item: Dictionary) -> String:
	if slot_of(item) != "weapon" or about(item).has("named"):
		return about(item)["name"]
	return ("%s%s" if Words.language == "zh" else "%s %s") % [about(item)["name"], kind_name(family_of(item))]


static func kind_name(family: String) -> String:
	return StyleData.gear()["kinds"][family]["name"]


static func about(item: Dictionary) -> Dictionary:
	return StyleData.gear()["items"][item["base"]]


static func slot_of(item: Dictionary) -> String:
	return about(item)["slot"]


## Everything it adds, for Build.extra.
static func extra(item: Dictionary) -> Dictionary[String, float]:
	var sum: Dictionary[String, float] = {}
	var better: float = 1.0 + 0.35 * float(item["grade"]) + 0.15 * (float(item["tier"]) - 1.0)
	for key: String in about(item)["stats"]:
		sum[key] = sum.get(key, 0.0) + float(about(item)["stats"][key]) * better
	for one: Array in item["traits"]:
		var what: Dictionary = StyleData.gear()["traits"][one[0]]
		sum[what["key"]] = sum.get(what["key"], 0.0) + float(one[1]) * float(what.get("sign", 1.0)) * (1.0 if what.get("plain", false) else 0.01)
	return sum


const WORDS: Dictionary[String, String] = {
	"damage": "Damage", "posture": "Posture damage", "reach": "Reach", "life": "Health", "harm": "Damage taken", "qiGain": "真气 return", "leapCost": "轻功 cost",
	"outer.harm": "Damage from 外功", "inner.harm": "Damage from 内劲",
	"speed": "Attack speed", "mostPosture": "Posture", "wait": "Waiting time", "knockback": "Knockback", "silver": "Silver found", "perfectMs": "Perfect dash",
}


static func lines(item: Dictionary) -> PackedStringArray:
	var made: PackedStringArray = []
	var better: float = 1.0 + 0.35 * float(item["grade"]) + 0.15 * (float(item["tier"]) - 1.0)
	for key: String in about(item)["stats"]:
		if RULES.has(key):
			made.append(Words.say(RULES[key]))
			continue
		var amount: float = float(about(item)["stats"][key]) * better
		made.append("%s %s" % [word_for(key), amount_of(key, amount)])
	for one: Array in item["traits"]:
		made.append(str(StyleData.gear()["traits"][one[0]]["text"]) % int(one[1]))
	for id: String in Craft.stones_in(item):
		made.append("%s: %s" % [Craft.about(id)["name"], Craft.effect(id, slot_of(item))])
	return made


const RULES: Dictionary[String, String] = {  ## what a named piece does, in a line of its own
	"freeLeap": "The first leap of each fight is free", "hush": "Whoever is struck from behind can't call the others for 4 seconds"}
const PARTS: Dictionary[String, String] = {"basic": "攻", "strong": "强", "ultimate": "绝"}
const MORE_WORDS: Dictionary[String, String] = {"dodgeWindowMs": "Dodge window", "qiOnKill": "真气 for a kill", "swapLonger": "Bonus after a swap", "parryPosture": "Perfect dash posture"}
const LESS_IS_BETTER: PackedStringArray = ["harm", "outer.harm", "inner.harm", "wait", "leapCost"]


static func word_for(key: String) -> String:
	if key.begins_with("at."):
		return str(StyleData.attributes()[key.trim_prefix("at.")]["name"])
	if key.contains(".") and not WORDS.has(key):
		return "%s: %s" % [Words.say(PARTS[key.get_slice(".", 0)]), word_for(key.get_slice(".", 1))]
	var word: String = WORDS.get(key, MORE_WORDS.get(key, ""))
	return Words.say(word) if word != "" else ""


static func amount_of(key: String, amount: float) -> String:
	if key.begins_with("at."):
		return "%+d" % roundi(amount)
	return "%+d%s" % [roundi(amount), Words.say(" ms") if key.ends_with("Ms") else ""] if Build.PLAIN.has(key) else "%+d%%" % roundi(amount * 100.0)


## Line by line what this item gives, and how that differs from the other one ({} for nothing worn):
## {word, value, by, good: 1 better, -1 worse, 0 the same}.
static func compare(item: Dictionary, other: Dictionary) -> Array[Dictionary]:
	var mine: Dictionary[String, float] = extra(item)
	var theirs: Dictionary[String, float] = {}
	if not other.is_empty():
		theirs = extra(other)
	var made: Array[Dictionary] = []
	for key: String in mine.keys() + theirs.keys().filter(func(one: String) -> bool: return not mine.has(one)):
		if RULES.has(key):
			made.append({"word": Words.say(RULES[key]), "value": "" if mine.has(key) else "–", "by": "", "good": 1 if not theirs.has(key) else 0 if mine.has(key) else -1})
			continue
		var by: float = mine.get(key, 0.0) - theirs.get(key, 0.0)
		var text: String = amount_of(key, by)
		var none: bool = text.trim_prefix("+").trim_prefix("-").to_int() == 0
		made.append({"word": word_for(key), "value": amount_of(key, mine[key]) if mine.has(key) else "–", "by": "" if none else text,
			"good": 0 if none else (1 if (by > 0.0) != LESS_IS_BETTER.has(key) else -1)})
	return made


## The places of the bag's items in the order of `how`: "new", "grade", "kind" or "tier". `only` keeps one kind.
static func sorted(gear: Array[Dictionary], how: String, only: String = "") -> Array[int]:
	var order: Array[int] = []
	for i: int in range(gear.size() - 1, -1, -1):  # the newest lies on top
		if only == "" or slot_of(gear[i]) == only:
			order.append(i)
	var worth: Callable = func(i: int) -> int:
		var item: Dictionary = gear[i]
		match how:
			"grade":
				return int(item["grade"]) * 10 + int(item["tier"])
			"tier":
				return int(item["tier"]) * 10 + int(item["grade"])
			"kind":
				return (9 - SLOTS.find(slot_of(item))) * 100 + int(item["grade"]) * 10 + int(item["tier"])
		return 0
	order.sort_custom(func(a: int, b: int) -> bool: return worth.call(a) > worth.call(b) if worth.call(a) != worth.call(b) else a > b)
	return order


static func title(item: Dictionary) -> String:
	return "%s·%s" % [StyleData.gear()["grades"][int(item["grade"])]["name"], name_of(item)]


static func price(item: Dictionary) -> int:
	return 0 if is_simple(item) else 6 * (int(item["grade"]) + 1) ** 2 + 4 * int(item["tier"])


## A copy that holds only what makes sense, or {}.
static func tidy(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not StyleData.gear()["items"].has(str(raw.get("base", ""))):
		return {}
	var item: Dictionary = {"base": str(raw["base"]), "grade": clampi(int(_number(raw.get("grade"))), 0, 3), "tier": clampi(int(_number(raw.get("tier"))), 1, 5), "traits": []}
	if slot_of(item) == "weapon" and raw.get("family") is String and StyleData.families().has(raw["family"]):
		item["family"] = raw["family"]
	if raw.get("traits") is Array:
		for one: Variant in raw["traits"]:
			if one is Array and one.size() == 2 and StyleData.gear()["traits"].has(str(one[0])) and item["traits"].size() < item["grade"]:
				var what: Dictionary = StyleData.gear()["traits"][str(one[0])]
				item["traits"].append([str(one[0]), clampi(int(_number(one[1])), int(what["low"]), int(what["high"]))])
	if raw.get("stones") is Array:
		var stones: Array = []
		for id: Variant in raw["stones"]:
			if id is String and Craft.kind_of(id) == "stone" and not stones.any(func(there: String) -> bool: return Craft.plain(there) == Craft.plain(id)) and stones.size() < Craft.holes(item):
				stones.append(id)
		if not stones.is_empty():
			item["stones"] = stones
	return item


static func _number(value: Variant) -> float:
	return float(value) if (value is float or value is int) and is_finite(float(value)) else 0.0
