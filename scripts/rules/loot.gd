class_name Loot
## What a hero can find and what it is worth. An item is {base, grade, traits: [[id, amount], ...]}; the texts are in data/gear.json.

const SLOTS: PackedStringArray = ["weapon", "robe", "shoes", "jade"]
const MOST: int = 40  ## items in the bag


## The grade for a dungeon tier (1 to 5). `luck` lifts it, as for a boss.
static func grade(rng: RandomNumberGenerator, tier: int, luck: float = 0.0) -> int:
	var roll: float = rng.randf() + (tier - 1) * 0.07 + luck
	return 3 if roll > 1.12 else 2 if roll > 0.86 else 1 if roll > 0.40 else 0


static func roll(rng: RandomNumberGenerator, tier: int, luck: float = 0.0, slot: String = "") -> Dictionary:
	var data: Dictionary = StyleData.gear()
	var bases: Array = data["items"].keys().filter(func(id: String) -> bool: return slot == "" or data["items"][id]["slot"] == slot)
	var level: int = grade(rng, tier, luck)
	var item: Dictionary = {"base": bases[rng.randi() % bases.size()], "grade": level, "tier": tier, "traits": []}
	var left: Array = data["traits"].keys()
	for i: int in int(data["grades"][level]["traits"]):
		var id: String = left.pop_at(rng.randi() % left.size())
		var about: Dictionary = data["traits"][id]
		# Deeper dungeons roll in the upper part of the range.
		var share: float = clampf(rng.randf() * 0.7 + (tier - 1) * 0.075, 0.0, 1.0)
		item["traits"].append([id, roundi(lerpf(about["low"], about["high"], share))])
	return item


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
	"speed": "Form speed", "mostPosture": "Posture", "qiCost": "Form cost", "knockback": "Knockback", "parryWindowMs": "Parry window",
}


static func lines(item: Dictionary) -> PackedStringArray:
	var made: PackedStringArray = []
	var better: float = 1.0 + 0.35 * float(item["grade"]) + 0.15 * (float(item["tier"]) - 1.0)
	for key: String in about(item)["stats"]:
		var amount: float = float(about(item)["stats"][key]) * better
		made.append("%s %+d%s" % [WORDS[key], roundi(amount if Build.PLAIN.has(key) else amount * 100.0), " ms" if Build.PLAIN.has(key) else "%"])
	for one: Array in item["traits"]:
		made.append(str(StyleData.gear()["traits"][one[0]]["text"]) % int(one[1]))
	return made


static func title(item: Dictionary) -> String:
	return "%s·%s" % [StyleData.gear()["grades"][int(item["grade"])]["name"], about(item)["name"]]


static func price(item: Dictionary) -> int:
	return 6 * (int(item["grade"]) + 1) ** 2 + 4 * int(item["tier"])


## A copy that holds only what makes sense, or {}.
static func tidy(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not StyleData.gear()["items"].has(str(raw.get("base", ""))):
		return {}
	var item: Dictionary = {"base": str(raw["base"]), "grade": clampi(int(_number(raw.get("grade"))), 0, 3), "tier": clampi(int(_number(raw.get("tier"))), 1, 5), "traits": []}
	if raw.get("traits") is Array:
		for one: Variant in raw["traits"]:
			if one is Array and one.size() == 2 and StyleData.gear()["traits"].has(str(one[0])) and item["traits"].size() < item["grade"]:
				var what: Dictionary = StyleData.gear()["traits"][str(one[0])]
				item["traits"].append([str(one[0]), clampi(int(_number(one[1])), int(what["low"]), int(what["high"]))])
	return item


static func _number(value: Variant) -> float:
	return float(value) if (value is float or value is int) and is_finite(float(value)) else 0.0
