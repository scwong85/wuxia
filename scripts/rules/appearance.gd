class_name Appearance
## What a hero looks like: small numbers that point into data/looks.json, and what they wear. No nodes.
## A look is {gender, face, eyes, eye_colour, skin, hair, hair_colour, beard, outfit, dye, own}; `own` shows the hero's own clothes in place of
## the robe that they wear. What is worn travels as {slot: [item, grade]}.

const LISTS: Dictionary[String, String] = {"gender": "genders", "face": "faces", "eyes": "eyes", "eye_colour": "eye_colours", "skin": "skins", "hair": "hairs", "hair_colour": "hair_colours", "beard": "beards", "outfit": "outfits", "dye": "dyes"}


static func lists() -> Dictionary:
	return StyleData.looks()


## The entries that `what` can be, for this look.
static func choices(look: Dictionary, what: String) -> Array:
	var all: Array = lists()[LISTS[what]]
	return all[int(look["gender"])] if what == "face" else all


## The three that a hero could be before there was a choice.
static func usual(old: int) -> Dictionary:
	return tidy({}, old)


## Only what exists. What is missing comes from the old look.
static func tidy(raw: Variant, old: int = 0) -> Dictionary:
	var given: Dictionary = raw if raw is Dictionary else {}
	var from: Dictionary = lists()["usual"][posmod(old, lists()["usual"].size())]
	var made: Dictionary = {}
	for what: String in LISTS:
		var number: Variant = given.get(what, from[what])
		var wanted: int = int(Loot._number(number))
		made[what] = clampi(wanted, 0, (lists()["faces"][made["gender"]] if what == "face" else lists()[LISTS[what]]).size() - 1)
	made["own"] = given.get("own") is bool and given["own"]
	return made


static func by_chance(rng: RandomNumberGenerator) -> Dictionary:
	var made: Dictionary = {}
	for what: String in LISTS:
		made[what] = rng.randi() % 9 % lists()[LISTS[what]].size()
	made["face"] = rng.randi() % lists()["faces"][made["gender"]].size()
	if made["gender"] == 1 or rng.randf() < 0.5:
		made["beard"] = 0
	return tidy(made)


## One of the people of the world: the same number is always the same person.
static func stranger(number: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7919 * (number + 1)
	return by_chance(rng)


## A new gender proposes a hair and clothes to begin with. Everything stays open to all.
static func of_gender(look: Dictionary, gender: int) -> Dictionary:
	var made: Dictionary = look.duplicate()
	var from: Dictionary = usual(gender)
	made["gender"] = gender
	for what: String in ["face", "eyes", "hair", "beard", "outfit"]:
		made[what] = from[what]
	return made


## What others need to know about the equipment. `place` is the hand whose weapon is seen.
static func shown(worn: Dictionary, place: int = 0) -> Dictionary:
	var made: Dictionary = {}
	for slot: String in worn:
		if slot != Loot.HANDS[1]:
			made[slot] = [worn[slot]["base"], int(worn[slot]["grade"])]
	made.erase("weapon")
	if worn.has(Loot.HANDS[place]):
		made["weapon"] = [worn[Loot.HANDS[place]]["base"], int(worn[Loot.HANDS[place]]["grade"])]
	return made


static func tidy_shown(raw: Variant) -> Dictionary:
	var made: Dictionary = {}
	for slot: String in Loot.SLOTS:
		var one: Variant = raw.get(slot) if raw is Dictionary else null
		if one is Array and one.size() == 2 and one[0] is String and StyleData.gear()["items"].get(one[0], {}).get("slot", "") == slot:
			made[slot] = [one[0], clampi(int(Loot._number(one[1])), 0, 3)]
	return made
