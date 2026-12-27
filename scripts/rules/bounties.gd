class_name Bounties
## Work that comes anew: a board shows three notices, made from the kinds in "bounties" of data/world.json. Each asks for one
## goal so many times: "fell:any" or an enemy, "elite:any", "band:any" or an area, "win:dungeon", "pay:supply" (handed over at a
## board). The three are easy, usual and hard; "count" and "silver" of a kind have a number for each.
## A finished one is paid at any board. After that, or after a journey, new notices hang there.

const MOST: int = 3  ## under way at once
const EASE: PackedStringArray = ["Easy", "Usual", "Hard"]
const GOALS: PackedStringArray = ["fell", "elite", "band", "win", "pay"]
const JADE: PackedInt32Array = [0, 1, 2]  ## on top of the silver


static func about(kind: String) -> Dictionary:
	return StyleData.world()["bounties"].get(kind, {})


static func goal(one: Dictionary) -> PackedStringArray:
	return str(about(one["kind"])["goal"]).split(":")


static func needed(one: Dictionary) -> int:
	return int(about(one["kind"])["count"][one["ease"]])


static func silver(one: Dictionary) -> int:
	return roundi(float(about(one["kind"])["silver"][one["ease"]]) * (1.0 + 0.4 * (int(one["tier"]) - 1)))


## What hangs on the boards for this hero, whichever board it is.
static func notices(hero: HeroRecord) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(["bounties", hero.name, hero.count, hero.paid])
	var kinds: Array = StyleData.world()["bounties"].keys().filter(func(kind: String) -> bool: return Story.all_hold(about(kind).get("if", []), hero))
	var made: Array[Dictionary] = []
	for ease_of_it: int in 3:
		while not kinds.is_empty():
			var one: Dictionary = {"kind": kinds.pop_at(rng.randi() % kinds.size()), "ease": ease_of_it, "tier": Shop.tier_for(hero), "count": 0}
			if goal(one)[0] != "band" or needed(one) <= World.bands_left(goal(one)[1], hero):  # beaten bands do not come back
				made.append(one)
				break
	return made


static func has(hero: HeroRecord, kind: String) -> bool:
	return hero.bounties.any(func(one: Dictionary) -> bool: return one["kind"] == kind)


static func accept(index: int, hero: HeroRecord) -> bool:
	var all: Array[Dictionary] = notices(hero)
	if not index in range(all.size()) or hero.bounties.size() >= MOST or has(hero, all[index]["kind"]):
		return false
	hero.bounties.append(all[index])
	return true


static func give_up(index: int, hero: HeroRecord) -> void:
	if index in range(hero.bounties.size()):
		hero.bounties.remove_at(index)


static func progress(one: Dictionary, hero: HeroRecord) -> int:
	return mini(hero.pouch.get(goal(one)[1], 0) if goal(one)[0] == "pay" else int(one["count"]), needed(one))


static func ready(one: Dictionary, hero: HeroRecord) -> bool:
	return progress(one, hero) >= needed(one)


static func any_ready(hero: HeroRecord) -> bool:
	return hero.bounties.any(ready.bind(hero))


## Something took place. Returns what the player should read.
static func happened(kind: String, what: String, hero: HeroRecord) -> PackedStringArray:
	var news: PackedStringArray = []
	for one: Dictionary in hero.bounties:
		var wanted: PackedStringArray = goal(one)
		if wanted[0] != kind or not wanted[1] in [what, "any"] or ready(one, hero):
			continue
		one["count"] = int(one["count"]) + 1
		if ready(one, hero):
			news.append(Words.say("%s is done. Any notice board pays you.") % about(one["kind"])["name"])
	return news


## Pays a finished one. Returns what the player should read, or [] when it is not finished.
static func pay(index: int, hero: HeroRecord) -> PackedStringArray:
	if not index in range(hero.bounties.size()) or not ready(hero.bounties[index], hero):
		return []
	var one: Dictionary = hero.bounties[index]
	if goal(one)[0] == "pay":
		Craft.give(hero, goal(one)[1], -needed(one))
	hero.bounties.remove_at(index)
	hero.paid += 1
	hero.silver += silver(one)
	var jade: int = JADE[one["ease"]]
	if jade > 0:
		Craft.give(hero, "jade", jade)
	return [Words.say("Done: %s") % about(one["kind"])["name"], reward_text(one)]


static func reward_text(one: Dictionary) -> String:
	var jade: int = JADE[one["ease"]]
	return Words.say("%d silver") % silver(one) + ("" if jade == 0 else Words.say(", ") + "%s ×%d" % [Craft.about("jade")["name"], jade])


static func text(one: Dictionary, hero: HeroRecord) -> String:
	return "%s   %d/%d" % [about(one["kind"])["text"], progress(one, hero), needed(one)]


static func tidy(raw: Variant) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for one: Variant in (raw if raw is Array else []):
		if one is Dictionary and one.get("kind") is String and not about(one["kind"]).is_empty() and made.size() < MOST and not made.any(func(other: Dictionary) -> bool: return other["kind"] == one["kind"]):
			made.append({"kind": one["kind"], "ease": clampi(int(Loot._number(one.get("ease"))), 0, 2), "tier": clampi(int(Loot._number(one.get("tier"))), 1, 5),
				"count": clampi(int(Loot._number(one.get("count"))), 0, 999)})
	return made
