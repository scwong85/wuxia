class_name Craft
## Everything that a hero carries by number in the pouch, and what is made of it, from data/craft.json. "supplies" are
##   "stuff": materials,
##   "remedy": used up in a fight with one button. It gives "heal", "qi" and "posture" as shares of the whole, and "ready" arts,
##   "meal": eaten outside of a journey, adds its "extra" (as equipment does) until the end of the next one,
##   "stone": set into what the hero wears, and lasting as long as it sits there. In a weapon it is written like an epiphany (see
##   Epiphanies); "robe", "shoes" and "jade" say what it does there, see StoneArt. "frost+" is a polished 寒玉, "frost++" a clear one.
## "recipes" say what is made of what; the "shop" of a person names those they know in "crafts".

const KINDS: PackedStringArray = ["stuff", "remedy", "meal", "stone"]
const MOST: int = 999
const SETTINGS: PackedStringArray = ["robe", "shoes", "jade"]  ## where a stone works through StoneArt
const QUALITIES: PackedStringArray = ["%s", "Polished %s", "Clear %s"]
const BETTER: float = 0.4  ## what each quality adds to the numbers of a stone
const ALIKE: int = 3  ## stones that make one of the next quality
const GRIND: int = 40  ## silver for that, times the quality that comes out
const FIXED: PackedStringArray = ["radius", "seconds", "every", "crowd", "below"]  ## the same for every quality
const KNOWN: String = "known/"  ## the flag that a hero has held a stone of this kind
const LUCK: float = 0.35  ## equipment made to order is better than what lies on the road


static func about(id: String) -> Dictionary:
	var one: Dictionary = StyleData.craft()["supplies"].get(plain(id), {})
	return one if quality(id) == 0 else _finer(one, quality(id))


## The stone without its quality.
static func plain(id: String) -> String:
	return id.trim_suffix("+").trim_suffix("+")


## 0 rough, 1 polished, 2 clear.
static func quality(id: String) -> int:
	return id.length() - plain(id).length()


## The same stone, ground finer. What it does in a weapon is stronger; the other places are asked with `amount`.
static func _finer(one: Dictionary, how: int) -> Dictionary:
	if one.get("kind", "") != "stone":
		return {}
	var made: Dictionary = one.duplicate(true)
	made["name"] = Words.say(QUALITIES[how]) % one["name"]
	made["price"] = int(one["price"]) * int(pow(ALIKE, how))
	for key: String in ["chill", "pull"]:
		if made.has(key):
			made[key] = float(made[key]) * (1.0 + BETTER * how)
	for key: String in ["again", "strike"]:
		if made.has(key):
			made[key]["share"] = float(made[key]["share"]) * (1.0 + BETTER * how)
	return made


## A number of what this stone does in robe, shoes or pendant. 0 for what it does not have.
static func amount(id: String, slot: String, key: String) -> float:
	if id == "":
		return 0.0
	var much: float = float(StyleData.craft()["supplies"].get(plain(id), {}).get(slot, {}).get(key, 0.0))
	if FIXED.has(key):
		return much
	return much / (1.0 + BETTER * quality(id)) if key == "apart" else much * (1.0 + BETTER * quality(id))


## What it does in this place, in words.
static func effect(id: String, slot: String) -> String:
	return str(about(id)["about"] if slot == "weapon" else about(id)[slot]["about"])


static func stones() -> Array:
	return StyleData.craft()["supplies"].keys().filter(func(id: String) -> bool: return kind_of(id) == "stone")


static func kind_of(id: String) -> String:
	return about(id).get("kind", "")


static func recipe(id: String) -> Dictionary:
	return StyleData.craft()["recipes"].get(id, {})


## What the hero has, in the order of the data. "" for every kind.
static func carried(hero: HeroRecord, kind: String = "") -> Array[String]:
	var made: Array[String] = []
	for id: String in StyleData.craft()["supplies"]:
		for one: String in [id, id + "+", id + "++"]:
			if hero.pouch.get(one, 0) > 0 and (kind == "" or kind_of(one) == kind):
				made.append(one)
	return made


## Every kind in a heap once, in the order of the data.
static func carried_order(heap: PackedStringArray) -> Array:
	return StyleData.craft()["supplies"].keys().filter(func(id: String) -> bool: return heap.has(id))


static func give(hero: HeroRecord, id: String, count: int = 1) -> void:
	hero.pouch[id] = clampi(hero.pouch.get(id, 0) + count, 0, MOST)
	if hero.pouch[id] == 0:
		hero.pouch.erase(id)
	if count > 0 and kind_of(id) == "stone" and not hero.story.flags.has(KNOWN + plain(id)):
		hero.story.flags.append(KNOWN + plain(id))
	if hero.remedy == "" and count > 0 and kind_of(id) == "remedy":
		hero.remedy = id


## What a fallen enemy of this rank leaves: [id, ...], one entry for each piece. `own` is for those who carry something else.
static func drops(rng: RandomNumberGenerator, rank: String, own: Dictionary = {}) -> PackedStringArray:
	return _roll(rng, own if not own.is_empty() else StyleData.craft()["drops"].get(rank, {}))


## Chances above 1 are sure, and the rest is rolled. "stone" is any of them.
static func _roll(rng: RandomNumberGenerator, chances: Dictionary) -> PackedStringArray:
	var made: PackedStringArray = []
	for id: String in chances:
		var chance: float = chances[id]
		for i: int in int(chance) + int(rng.randf() < fmod(chance, 1.0)):
			made.append(id if id != "stone" else str(stones()[rng.randi() % stones().size()]))
	return made


static func from_broken(rng: RandomNumberGenerator, kind: String) -> PackedStringArray:
	return _roll(rng, StyleData.breakables().get(kind, {}).get("yields", {}))


# --- Making

static func can_make(id: String, hero: HeroRecord) -> bool:
	var one: Dictionary = recipe(id)
	if one.is_empty() or not knows(id, hero) or hero.silver < int(one["silver"]) or str(one["makes"]).begins_with("gear:") and hero.gear.size() >= Loot.MOST:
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

## Whoever makes a stone has to be shown one first. Everything else can be made at once.
static func knows(id: String, hero: HeroRecord) -> bool:
	var makes: String = str(recipe(id).get("makes", ""))
	return kind_of(makes) != "stone" or hero.story.flags.has(KNOWN + makes)


## Those that a hero has from before the flags existed.
static func remember(hero: HeroRecord) -> void:
	var have: Array = hero.pouch.keys().filter(func(id: String) -> bool: return kind_of(id) == "stone")
	for item: Dictionary in hero.gear + hero.worn.values():
		have.append_array(stones_in(item))
	for id: String in have:
		if not hero.story.flags.has(KNOWN + plain(id)):
			hero.story.flags.append(KNOWN + plain(id))


## Every weapon has room for one, the best for two. Clothes and pendants have room from 珍品 on.
static func holes(item: Dictionary) -> int:
	if Loot.slot_of(item) != "weapon":
		return 1 if int(item["grade"]) >= 2 else 0
	return 2 if int(item["grade"]) >= 3 else 1


static func can_grind(id: String, hero: HeroRecord) -> bool:
	return kind_of(id) == "stone" and quality(id) < Chapters.finest_stone(hero) and hero.pouch.get(id, 0) >= ALIKE and hero.silver >= grind_price(id)


static func grind_price(id: String) -> int:
	return GRIND * (quality(id) + 1)


## Three alike become one of the next quality.
static func grind(id: String, hero: HeroRecord) -> bool:
	if not can_grind(id, hero):
		return false
	hero.silver -= grind_price(id)
	give(hero, id, -ALIKE)
	give(hero, id + "+")
	return true


static func stones_in(item: Dictionary) -> Array:
	return item.get("stones", [])


## No piece holds two of the same.
static func can_set(id: String, item: Dictionary, hero: HeroRecord) -> bool:
	return kind_of(id) == "stone" and hero.pouch.get(id, 0) > 0 and stones_in(item).size() < holes(item) and not stones_in(item).any(func(there: String) -> bool: return plain(there) == plain(id))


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


## Whoever parts with a piece keeps its stones.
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
	hero.meals_over = 0
	return true


# --- Saving

static func tidy(raw: Variant) -> Dictionary[String, int]:
	var made: Dictionary[String, int] = {}
	for id: Variant in (raw if raw is Dictionary else {}):
		if id is String and not about(id).is_empty() and int(Loot._number(raw[id])) > 0:
			made[id] = mini(int(Loot._number(raw[id])), MOST)
	return made
