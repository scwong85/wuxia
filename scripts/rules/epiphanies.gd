class_name Epiphanies
## 顿悟: what comes to a hero on the road and is gone at its end. Each changes how a style behaves, whichever style it is:
## it is written like a 变招 (see Ways.EFFECTS) for one part of every style, or for a moment that no style owns.
## In data/epiphanies.json: {name, english, about, part, and what changes}. Also understood:
##   "needs": another one that has to be there, "families": only for these weapons, "most": how often it can be taken (once)
##   "borrow": 强 is followed by the 强 of the other weapon, "strike": {radius, share} a blow at everybody near, for a moment

const MOMENTS: PackedStringArray = ["dash", "swap", "land"]
const ANY: String = "any"
const OWN: PackedStringArray = ["name", "english", "about", "part", "needs", "families", "most", "borrow", "strike", "kind", "price", "robe", "shoes", "jade"]
const MOST: int = 24  ## that one hero can carry


## Stones in a weapon are written the same way and do the same, see Craft.
static func about(id: String) -> Dictionary:
	return StyleData.epiphanies().get(id, Craft.about(id) if Craft.kind_of(id) == "stone" else {})


## Whether it does something for this style.
static func suits(id: String, style: Dictionary) -> bool:
	return not about(id).has("families") or style["family"] in about(id)["families"]


## The change to a part of this style: what was chosen for good, and everything that came on the road.
static func on_top(way: Dictionary, have: PackedStringArray, style: Dictionary, part: String) -> Dictionary:
	if have.is_empty() or part == "":
		return way
	var made: Dictionary = way
	for id: String in have:
		if about(id)["part"] in [part, ANY] and suits(id, style):
			made = join(made, about(id))
	return made


## Two changes at once. Factors multiply, amounts add up, and of two fields the later one stays.
static func join(one: Dictionary, other: Dictionary) -> Dictionary:
	var made: Dictionary = one.duplicate(true)
	made.erase("moves")
	for key: String in other:
		if key in OWN or key == "moves":
			continue
		var more: Variant = other[key]
		if not made.has(key) or more is bool:
			made[key] = more.duplicate() if more is Dictionary else more
		elif key in ["damage", "posture", "knock", "reach", "wide"]:
			made[key] = float(made[key]) * float(more)
		elif key in ["degrees", "pull", "hold", "focus"]:
			made[key] = maxf(float(made[key]), float(more))
		elif key == "again":
			made[key] = {"count": float(made[key]["count"]) + float(more["count"]), "share": maxf(float(made[key]["share"]), float(more["share"]))}
		elif key == "splash":
			made[key] = {"radius": maxf(float(made[key]["radius"]), float(more["radius"])), "share": float(made[key]["share"]) + float(more["share"])}
		elif more is Dictionary:
			made[key] = more.duplicate()
		else:
			made[key] = float(made[key]) + float(more)
	return made


## Those that are there for one of the moments.
static func at(moment: String, have: PackedStringArray) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for id: String in have:
		if about(id)["part"] == moment:
			made.append(about(id))
	return made


static func can_come(id: String, have: PackedStringArray, styles: Array[Dictionary]) -> bool:
	var one: Dictionary = about(id)
	if have.count(id) >= int(one.get("most", 1)) or one.has("needs") and not have.has(one["needs"]) or one.get("borrow", false) and styles.size() < 2:
		return false
	return styles.any(func(style: Dictionary) -> bool: return suits(id, style))


## Some to choose from, each for another part as long as there are enough.
static func offer(rng: RandomNumberGenerator, have: PackedStringArray, styles: Array[Dictionary], count: int = 3) -> Array[String]:
	var left: Array = StyleData.epiphanies().keys().filter(func(id: String) -> bool: return can_come(id, have, styles))
	var made: Array[String] = []
	while made.size() < count and not left.is_empty():
		var parts: Array = made.map(func(id: String) -> String: return about(id)["part"])
		var fresh: Array = left.filter(func(id: String) -> bool: return not about(id)["part"] in parts)
		var bag: Array = fresh if not fresh.is_empty() else left
		var pick: String = bag[rng.randi() % bag.size()]
		made.append(pick)
		left.erase(pick)
	return made


## From a friend: only what exists, and no more than makes sense.
static func tidy(raw: Variant) -> PackedStringArray:
	var made: PackedStringArray = []
	if raw is Array or raw is PackedStringArray:
		for id: Variant in raw:
			if id is String and not about(id).is_empty() and made.size() < MOST:
				made.append(id)
	return made
