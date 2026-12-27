class_name Attributes
## The five attributes of a hero: what a point gives, and how many there are to spend. Each level brings two.
## Points become shares under the names that Build adds up, see data/attributes.json.

## Points at which an attribute brings something new to a fight, see FeatArt.
const FEATS_AT: PackedInt32Array = [10, 20, 35]
const MOST_WORN: int = 10  ## that equipment adds to one attribute; it may go past MOST
const EACH_LEVEL: int = 2
const MOST: int = 40  ## in one attribute
const LEVEL_DAMAGE: float = 0.01
const LEVEL_LIFE: float = 0.02
const LIFE: float = 200.0


static func ids() -> Array:
	return StyleData.attributes().keys()


static func earned(level: int) -> int:
	return EACH_LEVEL * (level - 1)


static func spent(points: Dictionary) -> int:
	var sum: int = 0
	for id: String in points:
		sum += int(points[id])
	return sum


## What a level and these points add to a fighter.
static func gives(level: int, points: Dictionary) -> Dictionary[String, float]:
	var made: Dictionary[String, float] = {"damage": LEVEL_DAMAGE * (level - 1), "life": LEVEL_LIFE * (level - 1)}
	for id: String in points:
		var each: Dictionary = StyleData.attributes()[id]["gives"]
		for key: String in each:
			made[key] = made.get(key, 0.0) + float(each[key]) * int(points[id])
	return made


## Points of a hero with what their equipment adds. In equipment the names begin with "at.".
static func with_worn(points: Dictionary, worn: Dictionary) -> Dictionary[String, int]:
	var made: Dictionary[String, int] = {}
	for id: String in ids():
		var here: int = int(points.get(id, 0)) + clampi(roundi(float(worn.get("at." + id, 0.0))), 0, MOST_WORN)
		if here > 0:
			made[id] = here
	return made


## The ids of everything that so many points have brought.
static func feats(points: Dictionary) -> PackedStringArray:
	var made: PackedStringArray = []
	for id: String in ids():
		for i: int in reached(int(points.get(id, 0))):
			made.append(StyleData.attributes()[id]["feats"][i]["id"])
	return made


## How many of the three so many points are enough for.
static func reached(points: int) -> int:
	var count: int = 0
	for at: int in FEATS_AT:
		count += int(points >= at)
	return count


static func life(extra: Dictionary) -> float:
	return LIFE * (1.0 + float(extra.get("life", 0.0)))


## Only what makes sense; everything back when more is spent than was earned.
static func tidy(raw: Dictionary, level: int) -> Dictionary[String, int]:
	var made: Dictionary[String, int] = {}
	for id: String in ids():
		var here: int = clampi(int(Loot._number(raw.get(id))), 0, MOST)
		if here > 0:
			made[id] = here
	if spent(made) > earned(level):
		made.clear()
	return made


## Spreads all points to suit these styles: first what drives their damage, then a body to carry it.
static func suggest(level: int, styles: PackedStringArray) -> Dictionary[String, int]:
	var wish: Dictionary[String, float] = {"body": 0.3, "insight": 0.12}
	for id: String in styles:
		var share: Vector2 = StyleData.shares(id)
		var drives: String = StyleData.drives(id)
		wish[drives] = wish.get(drives, 0.0) + 0.58 * share.x / styles.size()
		wish["breath"] = wish.get("breath", 0.0) + 0.58 * share.y / styles.size()
	var made: Dictionary[String, int] = {}
	for i: int in earned(level):
		var best: String = ""
		var need: float = -INF
		for id: String in wish:
			var missing: float = wish[id] * (i + 1) - made.get(id, 0)
			if made.get(id, 0) < MOST and missing > need:
				best = id
				need = missing
		made[best] = made.get(best, 0) + 1
	return made


## What a hero can do, in words and numbers: [name, value, unit]. `styles` are the weapons in hand.
static func sheet(build: Build, styles: PackedStringArray) -> Array[Array]:
	var made: Array[Array] = []
	for id: String in styles:
		made.append([Words.say("%s: damage") % StyleData.load_style(id)["name"], roundi(build.power(id).damage * 100.0), "%"])
	made.append(["绝: damage", roundi((1.0 + build.extra.get("ultimate.damage", 0.0)) * 100.0), "%"])
	made.append(["Posture damage", roundi(build.factor("posture") * 100.0), "%"])
	made.append(["Health", roundi(life(build.extra)), ""])
	made.append(["Own posture", roundi(build.factor("mostPosture") * 100.0), ""])
	made.append(["Damage taken", roundi(build.factor("harm") * 100.0), "%"])
	made.append(["Attack speed", roundi(build.factor("speed") * 100.0), "%"])
	made.append(["Perfect dash", roundi(Kit.PERFECT_MS + build.plus("perfectMs")), Words.say(" ms")])
	made.append(["Waits of 强 and 绝", roundi(build.factor("wait") * 100.0), "%"])
	made.append(["真气", roundi(Fighter.QI + build.plus("mostQi")), ""])
	made.append(["真气 returns", roundi(build.factor("qiGain") * 100.0), "%"])
	made.append(["轻功 cost", roundi(build.factor("leapCost") * 100.0), "%"])
	return made
