class_name Craft
## Everything that a hero carries by number in the pouch, and what is made of it, from data/craft.json. "supplies" are
##   "stuff": materials,
##   "remedy": used up in a fight with one button. It gives "heal", "qi" and "posture" as shares of the whole, and "ready" arts,
##   "meal": eaten outside of a journey, adds its "extra" (as equipment does) until the end of the next one,
##   "stone": set into a weapon, written like an epiphany (see Epiphanies) and lasting as long as it sits there.
## "recipes" say what is made of what; the "shop" of a person names those they know in "crafts".

const KINDS: PackedStringArray = ["stuff", "remedy", "meal", "stone"]
const MOST: int = 999
const LUCK: float = 0.35  ## equipment made to order is better than what lies on the road


static func about(id: String) -> Dictionary:
	return StyleData.craft()["supplies"].get(id, {})


static func kind_of(id: String) -> String:
	return about(id).get("kind", "")


static func recipe(id: String) -> Dictionary:
	return StyleData.craft()["recipes"].get(id, {})


## What the hero has, in the order of the data. "" for every kind.
static func carried(hero: HeroRecord, kind: String = "") -> Array[String]:
	var made: Array[String] = []
	for id: String in StyleData.craft()["supplies"]:
		if hero.pouch.get(id, 0) > 0 and (kind == "" or kind_of(id) == kind):
			made.append(id)
	return made


## Every kind in a heap once, in the order of the data.
static func carried_order(heap: PackedStringArray) -> Array:
	return StyleData.craft()["supplies"].keys().filter(func(id: String) -> bool: return heap.has(id))


static func give(hero: HeroRecord, id: String, count: int = 1) -> void:
	hero.pouch[id] = clampi(hero.pouch.get(id, 0) + count, 0, MOST)
	if hero.pouch[id] == 0:
		hero.pouch.erase(id)
	if hero.remedy == "" and count > 0 and kind_of(id) == "remedy":
		hero.remedy = id


## What a fallen enemy of this rank leaves: [id, ...], one entry for each piece. `own` is for those who carry something else.
static func drops(rng: RandomNumberGenerator, rank: String, own: Dictionary = {}) -> PackedStringArray:
	return _roll(rng, own if not own.is_empty() else StyleData.craft()["drops"].get(rank, {}))


## Chances above 1 are sure, and the rest is rolled.
static func _roll(rng: RandomNumberGenerator, chances: Dictionary) -> PackedStringArray:
	var made: PackedStringArray = []
	for id: String in chances:
		var chance: float = chances[id]
		for i: int in int(chance) + int(rng.randf() < fmod(chance, 1.0)):
			made.append(id)
	return made


static func from_broken(rng: RandomNumberGenerator, kind: String) -> PackedStringArray:
	return _roll(rng, StyleData.breakables().get(kind, {}).get("yields", {}))


# --- Making

static func can_make(id: String, hero: HeroRecord) -> bool:
	var one: Dictionary = recipe(id)
	if one.is_empty() or hero.silver < int(one["silver"]) or str(one["makes"]).begins_with("gear:") and hero.gear.size() >= Loot.MOST:
		return false
	return one["needs"].keys().all(func(need: String) -> bool: return hero.pouch.get(need, 0) >= int(one["needs"][need]))


## Returns the new piece of equipment, {"supply": id, "count": n}, or {} when something is missing.
static func make(id: String, hero: HeroRecord, rng: RandomNumberGenerator) -> Dictionary:
	if not can_make(id, hero):
		return {}
	var one: Dictionary = recipe(id)
	hero.silver -= int(one["silver"])
	for need: String in one["needs"]:
		give(hero, need, -int(one["needs"][need]))
	if str(one["makes"]).begins_with("gear:"):
		var item: Dictionary = Loot.roll(rng, Shop.tier_for(hero), LUCK, one["makes"].get_slice(":", 1), hero.families(), Chapters.finest(hero))
		if item.has("family"):  # made to order
			item["family"] = hero.families()[rng.randi() % hero.families().size()]
		hero.take(item)
		return item
	give(hero, one["makes"], int(one.get("count", 1)))
	return {"supply": one["makes"], "count": int(one.get("count", 1))}


## What a piece of equipment is worth in materials: {id: count}.
static func remains(item: Dictionary) -> Dictionary[String, int]:
	var made: Dictionary[String, int] = {}
	var main: String = StyleData.craft()["broken_up"][Loot.slot_of(item)]
	made[main] = 1 + int(item["grade"]) if main != "jade" else 1
	if int(item["grade"]) >= 2:
		made["jade"] = made.get("jade", 0) + int(item["grade"]) - 1
	return made


static func break_up(index: int, hero: HeroRecord) -> Dictionary[String, int]:
	var item: Dictionary = hero.gear[index]
	if Loot.is_simple(item):
		return {}
	var made: Dictionary[String, int] = remains(item)
	hero.gear.remove_at(index)
	free_stones(item, hero)
	hero.stay_armed()
	for id: String in made:
		give(hero, id, made[id])
	return made


# --- Stones

## Every weapon has room for one, the best for two.
static func holes(item: Dictionary) -> int:
	return 0 if Loot.slot_of(item) != "weapon" else 2 if int(item["grade"]) >= 3 else 1


static func stones_in(item: Dictionary) -> Array:
	return item.get("stones", [])


## A weapon never holds two of the same.
static func can_set(id: String, item: Dictionary, hero: HeroRecord) -> bool:
	return kind_of(id) == "stone" and hero.pouch.get(id, 0) > 0 and stones_in(item).size() < holes(item) and not stones_in(item).has(id)


static func set_stone(id: String, item: Dictionary, hero: HeroRecord) -> bool:
	if not can_set(id, item, hero):
		return false
	give(hero, id, -1)
	item["stones"] = stones_in(item) + [id]
	return true


static func take_stone(id: String, item: Dictionary, hero: HeroRecord) -> bool:
	if not stones_in(item).has(id):
		return false
	item["stones"].erase(id)
	give(hero, id)
	return true


## Whoever parts with a weapon keeps its stones.
static func free_stones(item: Dictionary, hero: HeroRecord) -> void:
	for id: String in stones_in(item).duplicate():
		take_stone(id, item, hero)


# --- Using up

static func each_journey() -> int:
	return int(StyleData.craft()["remedies"]["each_journey"])


static func eat(id: String, hero: HeroRecord) -> bool:
	if kind_of(id) != "meal" or hero.pouch.get(id, 0) < 1 or hero.meal == id:
		return false
	give(hero, id, -1)
	hero.meal = id
	return true


# --- Saving

static func tidy(raw: Variant) -> Dictionary[String, int]:
	var made: Dictionary[String, int] = {}
	for id: Variant in (raw if raw is Dictionary else {}):
		if id is String and not about(id).is_empty() and int(Loot._number(raw[id])) > 0:
			made[id] = mini(int(Loot._number(raw[id])), MOST)
	return made
