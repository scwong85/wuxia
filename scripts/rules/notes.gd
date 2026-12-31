class_name Notes
## 札记: what the hero has heard and found on the main story that does not fit together, and the doubt it left. "notes" in
## data/world.json: {id, chapter, if: conditions, head, fact: what it was, doubt: what the hero makes of it}. They follow from
## what has happened, so nothing more is saved, and a chapter that begins again takes its notes back.


static func all() -> Array:
	return StyleData.world()["notes"]


## What this hero has met, in the order of the story.
static func of(hero: HeroRecord) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	made.assign(all().filter(func(note: Dictionary) -> bool: return Story.all_hold(note["if"], hero)))
	return made


static func ids(hero: HeroRecord) -> PackedStringArray:
	return PackedStringArray(of(hero).map(func(note: Dictionary) -> String: return note["id"]))
