class_name HeroRecord
extends RefCounted
## One hero: everything that is learned, owned and saved, and what it adds up to in a fight. No nodes.

const VERSION: int = 1
const TOP_LEVEL: int = 30
const STOLEN: float = 0.5  ## share of practice that counts for a style without a teacher
const PAGES_TO_LEARN: int = 3
const BREAK_STANDING: PackedInt32Array = [60, 140]  ## what a teacher asks for the first two breakthroughs
const BREAK_PAGES: PackedInt32Array = [1, 2, 4]  ## the last one is only for who has no school to duel in
const STYLE_STANDING: int = 40  ## for each further style of a school
const LESSON_STANDING: int = 15  ## times the tier that is being learned
const LESSONS: PackedFloat32Array = [30.0, 60.0, 110.0]  ## the practice that a lesson is worth

var story: Story = Story.new()  ## what was seen and done in the world
var area: String = World.home()  ## where the hero is between journeys
var name: String = ""
var look: int = 0  ## one of the three looks of older versions
var appearance: Dictionary = Appearance.usual(0)
var xp: float = 0.0:  ## in tenths, as it is saved, so that nobody comes back a level lower
	set(value):
		xp = snappedf(value, 0.1)
var silver: int = 0
var styles: Dictionary[String, Dictionary] = {}  ## id -> {points, opened, ways, proved}
var inners: Dictionary[String, Dictionary] = {}  ## the same
var hands: PackedStringArray = []  ## one or two styles
var inner: String = ""
var gear: Array[Dictionary] = []
var worn: Dictionary[String, Dictionary] = {}  ## slot -> item
var pages: Dictionary[String, int] = {}  ## style or 内功 -> 秘籍 pages
var schools: Dictionary[String, Dictionary] = {}  ## id -> {member, standing, trials: won and not used yet}
var runs: Dictionary[String, int] = {}  ## dungeon -> highest tier won
var count: int = 0  ## runs begun
var bought: Dictionary[String, Array] = {}  ## person -> what of their goods is gone until the next journey, see Shop
var points: Dictionary[String, int] = {}  ## attribute -> points spent
var pouch: Dictionary[String, int] = {}  ## materials, medicine, meals and stones, see Craft
var remedy: String = ""  ## the medicine under the button
var used: int = 0  ## medicine taken on this journey
var meal: String = ""  ## eaten, and still felt
var bounties: Array[Dictionary] = []  ## under way, see Bounties
var paid: int = 0  ## bounties so far


static func school_of(art: String) -> String:
	for id: String in StyleData.schools():
		var school: Dictionary = StyleData.schools()[id]
		if school["inner"] == art or art in school["styles"]:
			return id
	return ""


## An art that no school teaches: it is found, or somebody on the road shows it.
static func wanders(art: String) -> bool:
	return StyleData.inners().has(art) and StyleData.inner(art)["school"] == ""


## Starts a hero as a pupil of this school.
static func begin(new_name: String, new_look: int, school: String) -> HeroRecord:
	var made: HeroRecord = HeroRecord.new()
	made.name = new_name
	World.forget(new_name)
	made.look = new_look
	made.appearance = Appearance.usual(new_look)
	made.join(school)
	return made


# --- Level

static func xp_for(level_wanted: int) -> float:
	return snappedf(40.0 * pow(level_wanted - 1, 1.65), 0.1)


func level() -> int:
	var now: int = 1
	while now < TOP_LEVEL and xp >= xp_for(now + 1):
		now += 1
	return now


func level_share() -> float:
	var now: int = level()
	return 1.0 if now >= TOP_LEVEL else (xp - xp_for(now)) / (xp_for(now + 1) - xp_for(now))


# --- What it adds up to

func build() -> Build:
	var made: Build = Build.new()
	made.inner = inner
	if inner != "":
		made.inner_tier = tier(inner)
		made.inner_way = way(inner, 1)
	for id: String in styles:
		made.style_tiers[id] = tier(id)
		made.levels[id] = level_in(id)
		made.ways[id] = (styles[id]["ways"] as Array).duplicate()
	for id: String in inners:
		made.levels[id] = level_in(id)
		if tier(id) > 0:
			made.kept[id] = float(tier(id)) / Build.TOP
	var all: Dictionary[String, int] = attributes()
	made.extra = Attributes.gives(level(), all)
	made.feats = Attributes.feats(all)
	made.epiphanies = PackedStringArray(Craft.stones_in(worn.get("weapon", {})))
	var more: Dictionary[String, float] = _from_worn()
	for key: String in more:
		made.extra[key] = made.extra.get(key, 0.0) + more[key]
	return made


func _from_worn() -> Dictionary[String, float]:
	var sum: Dictionary[String, float] = {}
	for slot: String in worn:
		var more: Dictionary[String, float] = Loot.extra(worn[slot])
		for key: String in more:
			sum[key] = sum.get(key, 0.0) + more[key]
	var eaten: Dictionary = Craft.about(meal).get("extra", {})
	for key: String in eaten:
		sum[key] = sum.get(key, 0.0) + float(eaten[key])
	return sum


## The five attributes with what the equipment adds.
func attributes() -> Dictionary[String, int]:
	return Attributes.with_worn(points, _from_worn())


func life() -> float:
	return Attributes.life(build().extra)


## Attribute points that wait to be spent.
func points_left() -> int:
	return Attributes.earned(level()) - Attributes.spent(points)


## Takes on a new spread of points. False when it costs more than there is.
func spread(wanted: Dictionary) -> bool:
	var clean: Dictionary[String, int] = Attributes.tidy(wanted, level())
	if Attributes.spent(clean) != Attributes.spent(wanted):
		return false
	points = clean
	return true


# --- Arts

func art(id: String) -> Dictionary:
	return styles.get(id, inners.get(id, {}))


func tier(id: String) -> int:
	var one: Dictionary = art(id)
	return Mastery.tier(one["points"], one["opened"]) if not one.is_empty() else 0


## 1 to 10, or 0 for an art that was never learned.
func level_in(id: String) -> int:
	var one: Dictionary = art(id)
	return Mastery.level(one["points"], one["opened"]) if not one.is_empty() else 0


## The 变招 picked at this breakthrough (0 to 2), or Ways.NONE.
func way(id: String, place: int) -> int:
	return int(art(id)["ways"][place]) if not art(id).is_empty() else Ways.NONE


## The two ways at a breakthrough of a style or a 内功, or [].
static func ways_at(id: String, place: int) -> Array:
	if StyleData.inners().has(id):
		return StyleData.inner(id)["ways"] if place == Ways.INNER_TIER - 1 else []
	return Ways.pair(StyleData.load_style(id), place)


func choose_way(id: String, place: int, pick: int) -> bool:
	if tier(id) <= place or ways_at(id, place).is_empty() or not pick in [0, 1]:
		return false
	art(id)["ways"][place] = pick
	return true


## Breakthroughs of this art whose 变招 has not been picked yet.
func ways_unpicked(id: String) -> Array[int]:
	var found: Array[int] = []
	for place: int in tier(id):
		if not ways_at(id, place).is_empty() and way(id, place) == Ways.NONE:
			found.append(place)
	return found


## An art waits for a decision: a breakthrough that can be had now, or a 变招 to choose.
func calls(id: String) -> bool:
	return not art(id).is_empty() and (not ways_to_break(id).is_empty() or not ways_unpicked(id).is_empty())


func arts_calling() -> int:
	return (styles.keys() + inners.keys()).filter(calls).size()


func learn(id: String) -> void:
	if StyleData.inners().has(id):
		if not inners.has(id):
			inners[id] = _art({})
		if inner == "":
			inner = id
	elif not styles.has(id):
		styles[id] = _art({})
		if hands.size() < 2:
			hands.append(id)


## Practice from a fight. Returns what is new: "", "level" or "ripe".
func practise(id: String, gain: float) -> String:
	var one: Dictionary = art(id)
	if one.is_empty():
		return ""
	var before: int = level_in(id)
	var was_ripe: bool = ripe(id)
	one["points"] = Mastery.practise(one["points"], one["opened"], gain, (1.0 if wanders(id) or is_member(school_of(id)) else STOLEN) * (Mastery.KINDRED if kindred(id) else 1.0))
	if ripe(id) and not was_ripe:
		return "ripe"
	return "level" if level_in(id) > before else ""


## 触类旁通: who has mastered one style learns the others faster, and the same with 内功.
func kindred(id: String) -> bool:
	var all: Dictionary[String, Dictionary] = inners if inners.has(id) else styles
	return all.keys().any(func(other: String) -> bool: return other != id and tier(other) >= Build.TOP)


func ripe(id: String) -> bool:
	return not art(id).is_empty() and Mastery.ripe(art(id)["points"], art(id)["opened"])


## Pages that the next breakthrough takes. The last one can be read about only by who has no master to face.
func pages_to_break(id: String) -> int:
	return BREAK_PAGES[clampi(int(art(id)["opened"]), 0, 2)]


## Deeds done with a wandering 内功, and how many its next breakthrough asks for.
func deeds(id: String) -> int:
	return int(art(id).get("deeds", 0))


static func deeds_to_break(id: String, opened: int) -> int:
	return int(StyleData.inner(id)["deed"]["needs"][clampi(opened, 0, 2)])


## How a breakthrough can be had now: "deed" for a wandering 内功, "page", "teacher" or "trial" (won against the master of its school). The last one asks
## a pupil for a duel in which this very art was used.
func ways_to_break(id: String) -> PackedStringArray:
	var ways: PackedStringArray = []
	if not ripe(id):
		return ways
	var opened: int = int(art(id)["opened"])
	var school: String = school_of(id)
	var pupil: bool = is_member(school)
	if (opened < 2 or not pupil) and pages.get(id, 0) >= pages_to_break(id):
		ways.append("page")
	if wanders(id) and deeds(id) >= deeds_to_break(id, opened):
		ways.append("deed")
	if pupil and opened < 2 and standing(school) >= BREAK_STANDING[opened]:
		ways.append("teacher")
	if pupil and (bool(art(id)["proved"]) if opened == 2 else int(schools[school]["trials"]) > 0):
		ways.append("trial")
	return ways


func break_through(id: String, how: String) -> bool:
	if not ways_to_break(id).has(how):
		return false
	var opened: int = int(art(id)["opened"])
	if how == "page":
		pages[id] -= pages_to_break(id)
	elif how == "teacher":
		schools[school_of(id)]["standing"] -= BREAK_STANDING[opened]
	elif how == "trial" and opened < 2:
		schools[school_of(id)]["trials"] -= 1
	art(id)["opened"] = opened + 1
	return true


## A master was beaten: the arts in use that wait for their last breakthrough have proved themselves. Returns which.
func prove(school: String) -> PackedStringArray:
	var proved: PackedStringArray = []
	for id: String in Array(hands) + [inner]:
		if id != "" and school_of(id) == school and ripe(id) and int(art(id)["opened"]) == 2 and not art(id)["proved"]:
			art(id)["proved"] = true
			proved.append(id)
	return proved


## 偷学: pages of an unknown art, put together.
func can_piece_together(id: String) -> bool:
	return art(id).is_empty() and pages.get(id, 0) >= PAGES_TO_LEARN


func piece_together(id: String) -> bool:
	if not can_piece_together(id):
		return false
	pages[id] -= PAGES_TO_LEARN
	learn(id)
	return true


func hold(place: int, id: String) -> void:
	if not styles.has(id):
		return
	var other: int = hands.find(id)
	if place >= hands.size():
		if other < 0:
			hands.append(id)
	elif other >= 0 and other != place:
		hands[other] = hands[place]
		hands[place] = id
	else:
		hands[place] = id


# --- Schools

func is_member(school: String) -> bool:
	return bool(schools.get(school, {}).get("member", false))


func standing(school: String) -> int:
	return int(schools.get(school, {}).get("standing", 0))


## The school that keeps this one closed, or "".
func rival_in_the_way(school: String) -> String:
	var rival: String = StyleData.schools()[school]["rival"]
	return rival if rival != "" and is_member(rival) else ""


## 拜师. Teaches the 内功 and the first style.
func join(school: String) -> bool:
	if is_member(school) or rival_in_the_way(school) != "":
		return false
	schools[school] = {"member": true, "standing": 0, "trials": int(schools.get(school, {}).get("trials", 0))}
	learn(StyleData.schools()[school]["inner"])
	learn(StyleData.schools()[school]["styles"][0])
	return true


## Keeps what was learned; standing is gone.
func leave(school: String) -> bool:
	if not is_member(school):
		return false
	schools[school] = {"member": false, "standing": 0, "trials": int(schools[school]["trials"])}
	return true


func earn_standing(school: String, amount: int) -> void:
	if is_member(school):
		schools[school]["standing"] = standing(school) + amount


func win_trial(school: String) -> void:
	if is_member(school):
		schools[school]["trials"] = mini(int(schools[school]["trials"]) + 1, 5)


func can_be_taught(id: String) -> bool:
	return art(id).is_empty() and is_member(school_of(id)) and standing(school_of(id)) >= STYLE_STANDING


func be_taught(id: String) -> bool:
	if not can_be_taught(id):
		return false
	schools[school_of(id)]["standing"] -= STYLE_STANDING
	learn(id)
	return true


func lesson_price(id: String) -> int:
	return LESSON_STANDING * (tier(id) + 1)


## A teacher corrects what a pupil does, which is worth many fights.
func can_have_lesson(id: String) -> bool:
	return styles.has(id) and tier(id) < Build.TOP and not ripe(id) and is_member(school_of(id)) and standing(school_of(id)) >= lesson_price(id)


func have_lesson(id: String) -> bool:
	if not can_have_lesson(id):
		return false
	schools[school_of(id)]["standing"] -= lesson_price(id)
	practise(id, LESSONS[tier(id)])
	return true


# --- Things

## False when the bag is full; then it is sold.
func take(item: Dictionary) -> bool:
	if gear.size() >= Loot.MOST:
		silver += Loot.price(item)
		return false
	gear.append(item)
	if not worn.has(Loot.slot_of(item)):
		wear(gear.size() - 1)
	return true


func wear(index: int) -> void:
	var item: Dictionary = gear.pop_at(index)
	var slot: String = Loot.slot_of(item)
	if worn.has(slot):
		gear.append(worn[slot])
	worn[slot] = item


func take_off(slot: String) -> void:
	if worn.has(slot) and gear.size() < Loot.MOST:
		gear.append(worn[slot])
		worn.erase(slot)


func sell(index: int) -> void:
	var item: Dictionary = gear.pop_at(index)
	Craft.free_stones(item, self)
	silver += Loot.price(item)


## A new journey begins: goods, medicine and what grows by the road are there again.
func set_off() -> void:
	count += 1
	used = 0
	bought.clear()
	story.grow_back()


const PAGE_PRICE: int = 60


func buy_page(id: String) -> bool:
	if silver < PAGE_PRICE:
		return false
	silver -= PAGE_PRICE
	pages[id] = pages.get(id, 0) + 1
	return true


# --- Saving

func to_data() -> Dictionary:
	return {"version": VERSION, "name": name, "look": look, "appearance": appearance.duplicate(), "xp": xp, "silver": silver, "styles": styles.duplicate(true), "inners": inners.duplicate(true),
		"hands": Array(hands), "inner": inner, "gear": gear.duplicate(true), "worn": worn.duplicate(true), "pages": pages.duplicate(), "schools": schools.duplicate(true),
		"runs": runs.duplicate(), "count": count, "points": points.duplicate(), "area": area, "story": story.to_data(), "bought": bought.duplicate(true),
		"pouch": pouch.duplicate(), "remedy": remedy, "used": used, "meal": meal, "bounties": bounties.duplicate(true), "paid": paid}


## Reads a save of this or an older version. Whatever is broken or unknown is left out. Null when nothing usable is left,
## or when a newer game wrote it.
static func from_data(raw: Dictionary) -> HeroRecord:
	var version: float = Loot._number(raw.get("version"))
	if version < 1.0 or version > VERSION:
		return null
	var made: HeroRecord = HeroRecord.new()
	made.name = str(raw.get("name", "")).left(14)
	made.look = clampi(int(Loot._number(raw.get("look"))), 0, 9)
	made.appearance = Appearance.tidy(raw.get("appearance"), made.look)
	made.xp = clampf(Loot._number(raw.get("xp")), 0.0, 1.0e7)
	made.silver = clampi(int(Loot._number(raw.get("silver"))), 0, 9999999)
	made.count = maxi(int(Loot._number(raw.get("count"))), 0)
	for id: String in _table(raw.get("styles")):
		if StyleData.player_styles().has(id):
			made.styles[id] = _art(raw["styles"][id])
	for id: String in _table(raw.get("inners")):
		if StyleData.inners().has(id):
			made.inners[id] = _art(raw["inners"][id])
	if made.styles.is_empty():
		return null
	for id: Variant in (raw["hands"] if raw.get("hands") is Array else []):
		if made.styles.has(str(id)) and made.hands.size() < 2 and not made.hands.has(str(id)):
			made.hands.append(str(id))
	if made.hands.is_empty():
		made.hands.append(made.styles.keys()[0])
	made.inner = str(raw.get("inner", "")) if made.inners.has(str(raw.get("inner", ""))) else ""
	for item: Variant in (raw["gear"] if raw.get("gear") is Array else []):
		var clean: Dictionary = Loot.tidy(item)
		if not clean.is_empty() and made.gear.size() < Loot.MOST:
			made.gear.append(clean)
	for slot: String in _table(raw.get("worn")):
		var clean: Dictionary = Loot.tidy(raw["worn"][slot])
		if not clean.is_empty() and Loot.slot_of(clean) == slot:
			made.worn[slot] = clean
	for id: String in _table(raw.get("pages")):
		if StyleData.player_styles().has(id) or StyleData.inners().has(id):
			made.pages[id] = clampi(int(Loot._number(raw["pages"][id])), 0, 999)
	for id: String in _table(raw.get("schools")):
		if StyleData.schools().has(id):
			var one: Dictionary = _table(raw["schools"][id])
			made.schools[id] = {"member": one.get("member") is bool and one["member"] and made.rival_in_the_way(id) == "", "standing": clampi(int(Loot._number(one.get("standing"))), 0, 99999), "trials": clampi(int(Loot._number(one.get("trials"))), 0, 5)}
	for id: String in _table(raw.get("runs")):
		made.runs[id] = clampi(int(Loot._number(raw["runs"][id])), 0, 5)
	made.points = Attributes.tidy(_table(raw.get("points")), made.level())
	made.story = Story.from_data(raw.get("story"))
	made.bought = Shop.tidy(raw.get("bought"))
	made.pouch = Craft.tidy(raw.get("pouch"))
	made.remedy = raw["remedy"] if raw.get("remedy") is String and Craft.kind_of(raw["remedy"]) == "remedy" else ""
	made.used = clampi(int(Loot._number(raw.get("used"))), 0, 99)
	made.meal = raw["meal"] if raw.get("meal") is String and Craft.kind_of(raw["meal"]) == "meal" else ""
	made.bounties = Bounties.tidy(raw.get("bounties"))
	made.paid = maxi(int(Loot._number(raw.get("paid"))), 0)
	made.area = raw["area"] if World.has_area(raw.get("area")) else World.home()
	return made


static func _art(raw: Variant) -> Dictionary:
	var one: Dictionary = _table(raw)
	return {"points": clampf(Loot._number(one.get("points")), 0.0, 1.0e6), "opened": clampi(int(Loot._number(one.get("opened"))), 0, Build.TOP),
		"ways": Ways.tidy(one.get("ways")), "proved": one.get("proved") is bool and one["proved"], "deeds": clampi(int(Loot._number(one.get("deeds"))), 0, 99999)}


static func _table(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
