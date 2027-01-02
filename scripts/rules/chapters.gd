class_name Chapters
## The chapters of the story, from "chapters" in data/world.json, in their order. Beginning one again is not going on: whatever
## happened in it and after it has not happened yet, but level, arts, silver and bag stay with the hero.
## Each says where it begins, which tasks and things are its own, and what the flags of its story begin with ("forgets").

const PROLOGUE: String = "prologue"


static func all() -> Array:
	return StyleData.world()["chapters"]


static func about(id: String) -> Dictionary:
	for one: Dictionary in all():
		if one["id"] == id:
			return one
	return {}


## "Chapter 1 · Five Doors under One Roof"
static func title(id: String) -> String:
	return "%s · %s" % [Words.say(about(id)["seal"]), about(id)["name"]]


## The last chapter in which this hero has done anything, or "" for one who only ever walked the open world.
static func of(hero: HeroRecord) -> String:
	var found: String = ""
	for one: Dictionary in all():
		if one["tasks"].any(func(task: String) -> bool: return hero.story.tasks.has(task) or hero.story.done.has(task)):
			found = one["id"]
	return found


## The best grade of equipment that can be found as long as this is the last chapter of the hero ("finest").
static func finest(hero: HeroRecord) -> int:
	return int(about(of(hero)).get("finest", Loot.BEST))


## The highest difficulty that shops and smiths work for, however high the level is ("goods").
static func goods(hero: HeroRecord) -> int:
	return int(about(of(hero)).get("goods", World.SUITS.size()))


## The best quality that stones can be ground to: 0 rough, 1 polished, 2 clear ("stones").
static func finest_stone(hero: HeroRecord) -> int:
	return int(about(of(hero)).get("stones", Craft.QUALITIES.size() - 1))


## The chapter begins. `sect` is for whoever has none yet, and so comes past the prologue.
static func begin(id: String, hero: HeroRecord, sect: String = "") -> void:
	if id == PROLOGUE:
		hero.begin_story()
		return
	hero.unpack()
	if hero.school() == "":
		hero.join(sect, false)
	if hero.opening():
		hero.story = Story.new()
	hero.lent.clear()
	hero.story.ahead.clear()
	var from: int = all().find(about(id))
	for one: Dictionary in all().slice(from):
		_undo(one, hero)
	_look_back(about(id).get("before", {}), hero)
	hero.untold.clear()  # what was learned on the way here is no news
	hero.fresh.clear()
	hero.area = about(id)["area"]
	hero.story.ahead.append("card:" + id)
	hero.xp = maxf(hero.xp, HeroRecord.xp_for(int(about(id).get("level", 1))))
	World.forget(hero.name)


## Whoever begins here without having played what came before has lived through it all the same: "before" names its tasks and flags.
static func _look_back(before: Dictionary, hero: HeroRecord) -> void:
	if before.is_empty():
		return
	for task: String in before["done"]:
		hero.story.tasks.erase(task)
		if not hero.story.done.has(task):
			hero.story.done.append(task)
	for flag: String in before["flags"]:
		if not hero.story.flags.has(flag):
			hero.story.flags.append(flag)
	hero.story.act(["learn:own", "learn:second"], hero)
	hero.story.ahead.clear()


static func _undo(one: Dictionary, hero: HeroRecord) -> void:
	var story: Story = hero.story
	for task: String in one["tasks"]:
		story.tasks.erase(task)
		if story.done.has(task):
			story.done.remove_at(story.done.find(task))
	for thing: String in one.get("things", []):
		story.items.erase(thing)
	story.flags = PackedStringArray(Array(story.flags).filter(func(flag: String) -> bool:
		return not one.get("forgets", []).any(func(start: String) -> bool: return flag.begins_with(start))))
	for place: String in [one["area"]] + one.get("places", []):
		if story.seen.has(place):
			story.seen.remove_at(story.seen.find(place))
