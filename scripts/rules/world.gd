class_name World
## The world between the journeys, from data/world.json: areas that are joined by paths, the people in them, and tasks.
## An area is a place to walk through; at an exit the whole party goes on to the next one, at a gate a journey begins.
## What a hero has seen and done is in Story.


static func home() -> String:
	return StyleData.world()["home"]


static func area(id: String) -> Dictionary:
	return StyleData.world()["areas"].get(id, {})


static func has_area(id: Variant) -> bool:
	return id is String and StyleData.world()["areas"].has(id)


static func person(id: String) -> Dictionary:
	return StyleData.world()["people"].get(id, {})


static func task(id: String) -> Dictionary:
	return StyleData.world()["tasks"].get(id, {})


## Who is here for this hero.
static func people_in(id: String, hero: HeroRecord) -> Array[String]:
	var made: Array[String] = []
	for one: String in StyleData.world()["people"]:
		if person(one)["area"] == id and Story.all_hold(person(one).get("here", []), hero):
			made.append(one)
	return made


## The part of a conversation that fits: the first whose conditions hold, or {}.
static func words_of(id: String, hero: HeroRecord) -> Dictionary:
	for one: Dictionary in person(id).get("talk", []):
		if Story.all_hold(one.get("if", []), hero):
			return one
	return {}


## How the plan of a stage names an area. Home is {}, as it always was.
static func plan_to(id: String, from: String = "") -> Dictionary:
	if not has_area(id) or id == home() and from == "":
		return {}
	return {"area": id} if from == "" else {"area": id, "from": from}


static func makes_sense(plan: Dictionary) -> bool:
	return has_area(plan.get("area")) and (not plan.has("from") or has_area(plan["from"])) and plan.keys().all(func(key: Variant) -> bool: return key in ["area", "from"])


## Where somebody arrives: a few steps inside the exit that leads back, or at the start of the place.
static func arrival(plan: Dictionary) -> Vector2:
	var about: Dictionary = area(plan.get("area", home()))
	for one: Dictionary in about["exits"]:
		if one["to"] == plan.get("from", ""):
			var at: Vector2 = Terrain.pair(one["at"])
			return at - at.normalized() * 3.2
	return Terrain.pair(StyleData.place(about["place"])["start"])
