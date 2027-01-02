class_name World
## The world between the journeys, from data/world.json: areas that are joined by paths, the people in them, and tasks.
## An area is a place to walk through; at an exit the whole party goes on to the next one, at a gate a journey begins.
## What a hero has seen and done is in Story.


const SUITS: PackedInt32Array = [1, 6, 12, 18, 24]  ## the level that each difficulty is meant for

const OWN: Dictionary[String, String] = {"qingyan": "m_wenren", "wudeng": "m_jiu", "beishuo": "m_huo", "hanting": "m_shen", "zhenyue": "m_shi"}  ## who teaches in each sect

const MOST_GROUNDS: int = 1000000

static var grounds: Dictionary[String, int] = {}  ## the seed of each zone; "ground" in the plan of a party
static var zones_kept: Dictionary[String, Dictionary] = {}  ## {"place:hero": what this hero has seen and done there, see Roaming}
static var _beaten: Dictionary[String, bool] = {}  ## "area:number:hero" (of a zone "area#ground:number:hero") of the bands that are beaten


static func home() -> String:
	return StyleData.world()["home"]


## A zone gets its place and its enemies from the seed that it was given for as long as the game runs, see grounds.
static func area(id: String) -> Dictionary:
	var about: Dictionary = StyleData.world()["areas"].get(id, {})
	if about.has("zone") and not about.has("place") or about.get("ground", -1) != grounds.get(id, -1):
		if not grounds.has(id):
			grounds[id] = randi() % MOST_GROUNDS
		about["ground"] = grounds[id]
		about["place"] = Zone.place_name(about["zone"], grounds[id])
		about["bands"] = StyleData.place(about["place"])["bands"]
	return about


static func is_zone(id: String) -> bool:
	return StyleData.world()["areas"].get(id, {}).has("zone")


static func has_area(id: Variant) -> bool:
	return id is String and StyleData.world()["areas"].has(id)


static func person(id: String) -> Dictionary:
	return StyleData.world()["people"].get(id, {})


## Something of the story that a hero can carry.
static func thing(id: String) -> Dictionary:
	return StyleData.world()["things"].get(id, {})


## The prologue: {task, style, area}. A hero without a school begins there.
static func opening() -> Dictionary:
	return StyleData.world()["opening"]


## Where an area is found on the map of the world: the library by night is the library.
static func on_map(id: String) -> String:
	return area(id).get("on_map", id)


## The places that can be walked to from here now, over roads that are open to this hero.
static func open_from(id: String, hero: HeroRecord) -> PackedStringArray:
	var all: PackedStringArray = [id]
	var next: int = 0
	while next < all.size():
		for one: Dictionary in area(all[next]).get("exits", []):
			if not all.has(one["to"]) and Story.all_hold(one.get("needs", []), hero):
				all.append(one["to"])
		next += 1
	return all


## Every place on the map that roads join to this one, itself included.
static func joined(id: String) -> PackedStringArray:
	var all: PackedStringArray = [id]
	var next: int = 0
	while next < all.size():
		for one: Dictionary in area(all[next])["exits"]:
			if on_map(one["to"]) == one["to"] and not all.has(one["to"]):
				all.append(one["to"])
		next += 1
	return all


## Whether an area belongs to the prologue. It is not on the map of the world.
static func in_opening(id: String) -> bool:
	return area(id).get("opening", false)


## What several people say one after another: {lines: [{who, text, at, answers}], then}.
static func scene(id: String) -> Dictionary:
	return StyleData.world()["scenes"].get(id, {})


## Where somebody is for this hero: {area, at, turn}. The first of their "moves" whose conditions hold, or their own place.
static func place_of(id: String, hero: HeroRecord) -> Dictionary:
	for one: Dictionary in person(id).get("moves", []):
		if Story.all_hold(one.get("if", []), hero):
			return one
	return person(id)


## What lies in this area for the hero to pick up: number -> its entry in "finds".
static func finds_in(id: String, hero: HeroRecord) -> Dictionary[int, Dictionary]:
	var made: Dictionary[int, Dictionary] = {}
	var all: Array = area(id).get("finds", [])
	for i: int in all.size():
		if not hero.story.flags.has(found(id, i)) and Story.all_hold(all[i].get("if", []), hero):
			made[i] = all[i]
	return made


static func find(id: String, index: int) -> Dictionary:
	var all: Array = area(id).get("finds", [])
	return all[index] if index in range(all.size()) else {}


## What it is: something of the story, or something for the pouch.
static func find_name(one: Dictionary) -> String:
	if one.has("art"):
		return StyleData.told_name(one["art"])
	return Craft.about(one["stuff"])["name"] if one.has("stuff") else thing(one["thing"])["name"]


## The flag that remembers it.
static func found(id: String, index: int) -> String:
	return "found/%s/%d" % [id, index]


static func task(id: String) -> Dictionary:
	return StyleData.world()["tasks"].get(id, {})


## Who is here for this hero.
static func people_in(id: String, hero: HeroRecord) -> Array[String]:
	var made: Array[String] = []
	for one: String in StyleData.world()["people"]:
		var there: Dictionary = place_of(one, hero)
		if there["area"] == id and not there.get("away", false) and not hero.story.led().has(one) and (there.get("stays", false) or Story.all_hold(person(one).get("here", []), hero)):
			made.append(one)
	return made


## Who walks through this area with the hero as a companion, from its "company".
static func company(id: String, hero: HeroRecord) -> PackedStringArray:
	var made: PackedStringArray = []
	for one: Dictionary in area(id).get("company", []):
		if not made.has(one["who"]) and Story.all_hold(one["if"], hero):
			made.append(one["who"])
	return made


## The part of a conversation that fits: the first whose conditions hold, or {}.
static func words_of(id: String, hero: HeroRecord) -> Dictionary:
	for one: Dictionary in person(id).get("talk", []):
		if Story.all_hold(one.get("if", []), hero):
			return one
	return {}


## How the plan of a stage names an area. Home is {}, as it always was. Enemies are as strong as `players` ask for.
static func plan_to(id: String, from: String = "", players: int = 1) -> Dictionary:
	if not has_area(id) or id == home() and from == "":
		return {}
	var made: Dictionary = {"area": id}
	if from != "":
		made["from"] = from
	if players > 1:
		made["players"] = players
	if is_zone(id):
		made["ground"] = area(id)["ground"]
	return made


## This hero has beaten a band. It stays away until the game is started again, so this is not saved.
static func beat(id: String, index: int, hero: HeroRecord) -> void:
	_beaten[_key(id, index, hero)] = true


## These come back the next time, because it is their trade, see FourRoofs.again().
static func unbeat(id: String, index: int, hero: HeroRecord) -> void:
	_beaten.erase(_key(id, index, hero))


static func _key(id: String, index: int, hero: HeroRecord) -> String:
	return "%s%s:%d:%s" % [id, "#%d" % grounds.get(id, 0) if is_zone(id) else "", index, hero.name]


## Whether a band of this area is there for this hero.
static func roams(id: String, index: int, hero: HeroRecord) -> bool:
	return not _beaten.has(_key(id, index, hero)) and Story.all_hold(area(id)["bands"][index].get("if", []), hero)


## Whoever was beaten before their lesson was over (possible before 0.25.1) comes back for it, or the task could never go on.
static func take_up_lessons(id: String, hero: HeroRecord) -> void:
	for i: int in area(id).get("bands", []).size():
		var band: Dictionary = area(id)["bands"][i]
		if not band.has("until") or not hero.opening() or Story.all_hold(band["until"], hero):
			continue
		for effect: String in band.get("gives", []):
			if effect.begins_with("flag:"):
				hero.story.flags.erase(effect.get_slice(":", 1))
		_beaten.erase(_key(id, i, hero))


## How many bands are left to beat, in one area or in "any".
## Who lies in wait or runs away is met by chance, and whom the story calls only then. Nobody counts on them.
static func is_extra(band: Dictionary) -> bool:
	return band.has("hidden") or band.has("flees") or band.has("called")


static func bands_left(where: String, hero: HeroRecord) -> int:
	var count: int = 0
	for id: String in StyleData.world()["areas"]:
		if where in [id, "any"]:
			for i: int in area(id).get("bands", []).size():
				count += int(roams(id, i, hero) and not is_extra(area(id)["bands"][i]))
	return count


## A new hero finds the world as it was, even with the name of an earlier one.
static func forget(name: String) -> void:
	for one: String in zones_kept.keys():
		if one.get_slice(":", 1) == name:
			zones_kept.erase(one)
	for one: String in _beaten.keys():
		if one.split(":", true, 2)[2] == name:
			_beaten.erase(one)


## Nobody attacks here, unless the story has called them.
static func peaceful(id: String) -> bool:
	return area(id).get("bands", []).all(func(band: Dictionary) -> bool: return band.get("called", false))


static func makes_sense(plan: Dictionary) -> bool:
	return has_area(plan.get("area")) and (not plan.has("from") or has_area(plan["from"])) and (not plan.has("players") or plan["players"] is int and plan["players"] in range(1, Party.PLAYERS + 1)) \
			and (not plan.has("ground") or plan["ground"] is int and plan["ground"] in range(MOST_GROUNDS)) and plan.has("ground") == is_zone(plan["area"]) \
			and plan.keys().all(func(key: Variant) -> bool: return key in ["area", "from", "players", "ground"])


## Where somebody arrives: a few steps inside the exit that leads back, or at the start of the place.
static func arrival(plan: Dictionary) -> Vector2:
	var about: Dictionary = area(plan.get("area", home()))
	for one: Dictionary in about["exits"]:
		if one["to"] == plan.get("from", ""):
			var at: Vector2 = Terrain.pair(one["at"])
			return at - at.normalized() * 3.2
	return Terrain.pair(about.get("start", StyleData.place(about["place"])["start"]))
