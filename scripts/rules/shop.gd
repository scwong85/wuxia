class_name Shop
## What somebody in the world sells and does for silver, from "shop" of a person in data/world.json:
##   "gear": how many pieces lie there, "slots": only these kinds, "pages": how many arts have a 秘籍 page there,
##   "goods": things of the story with their price, "supplies": for the pouch, "crafts": recipes that are made here, "breaks": takes
##   equipment apart, "tempers": works on equipment, "buys": takes what the hero does not need.
## The goods are the same for as long as the hero stays between two journeys; what was bought is gone until the next.

const MARKUP: int = 6  ## a piece costs so many times what it can be sold for
const PAGE: int = 90
const TEMPER: int = 30  ## for each tier that is reached, times the grade


static func about(person: String) -> Dictionary:
	return World.person(person).get("shop", {})


## The difficulty that suits this hero: goods and work go up to it.
static func tier_for(hero: HeroRecord) -> int:
	var made: int = 1
	for i: int in World.SUITS.size():
		if hero.level() >= World.SUITS[i]:
			made = i + 1
	return made


## Everything on offer: [{what: "gear", item} or {what: "page", art} or {what: "thing", id}, each with price and gone].
static func stock(person: String, hero: HeroRecord) -> Array[Dictionary]:
	var shop: Dictionary = about(person)
	var made: Array[Dictionary] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([person, hero.name, hero.count])
	var slots: Array = shop.get("slots", Array(Loot.SLOTS))
	for i: int in int(shop.get("gear", 0)):
		var item: Dictionary = Loot.roll(rng, tier_for(hero), 0.1, slots[i % slots.size()])
		made.append({"what": "gear", "item": item, "price": Loot.price(item) * MARKUP})
	var arts: Array = Array(StyleData.player_styles()) + StyleData.inners().keys().filter(func(id: String) -> bool: return not HeroRecord.wanders(id))
	for i: int in mini(int(shop.get("pages", 0)), arts.size()):
		made.append({"what": "page", "art": arts.pop_at(rng.randi() % arts.size()), "price": PAGE})
	for id: String in shop.get("goods", {}):
		made.append({"what": "thing", "id": id, "price": int(shop["goods"][id])})
	for id: String in shop.get("supplies", []):
		made.append({"what": "supply", "id": id, "price": int(Craft.about(id)["price"])})
	var bought: Array = hero.bought.get(person, [])
	for i: int in made.size():
		made[i]["gone"] = not made[i]["what"] in ["thing", "supply"] and bought.has(i)
	return made


static func can_buy(one: Dictionary, hero: HeroRecord) -> bool:
	return not one["gone"] and hero.silver >= int(one["price"]) and (one["what"] != "gear" or hero.gear.size() < Loot.MOST)


## Returns what the player should read besides, or null when it cannot be had.
static func buy(person: String, index: int, hero: HeroRecord) -> Variant:
	var all: Array[Dictionary] = stock(person, hero)
	if not index in range(all.size()) or not can_buy(all[index], hero):
		return null
	var one: Dictionary = all[index]
	hero.silver -= int(one["price"])
	var news: PackedStringArray = []
	match one["what"]:
		"gear":
			hero.take(one["item"])
		"page":
			hero.pages[one["art"]] = hero.pages.get(one["art"], 0) + 1
		"thing":
			news = hero.story.act(["item:" + str(one["id"])], hero)
		"supply":
			Craft.give(hero, one["id"])
	if not one["what"] in ["thing", "supply"]:
		hero.bought[person] = hero.bought.get(person, []) + [index]
	return news


## What it costs to raise a piece by one tier, or 0 when the hero could not make use of more.
static func temper_price(item: Dictionary, hero: HeroRecord) -> int:
	var next: int = int(item["tier"]) + 1
	return TEMPER * next * (int(item["grade"]) + 1) if next <= tier_for(hero) else 0


static func temper(item: Dictionary, hero: HeroRecord) -> bool:
	var price: int = temper_price(item, hero)
	if price == 0 or hero.silver < price:
		return false
	hero.silver -= price
	item["tier"] = int(item["tier"]) + 1
	return true


## Sells everything of these grades that lies in the bag. Returns the silver.
static func sell_up_to(grade: int, hero: HeroRecord) -> int:
	var before: int = hero.silver
	for i: int in range(hero.gear.size() - 1, -1, -1):
		if int(hero.gear[i]["grade"]) <= grade:
			hero.sell(i)
	return hero.silver - before


static func tidy(raw: Variant) -> Dictionary[String, Array]:
	var made: Dictionary[String, Array] = {}
	for id: Variant in (raw if raw is Dictionary else {}):
		if id is String and not about(id).is_empty() and raw[id] is Array:
			made[id] = raw[id].filter(func(one: Variant) -> bool: return one is int or one is float).slice(0, 40).map(func(one: Variant) -> int: return int(one))
	return made
