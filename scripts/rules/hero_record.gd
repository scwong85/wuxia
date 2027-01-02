class_name HeroRecord
extends RefCounted
## One hero: everything that is learned, owned and saved, and what it adds up to in a fight. No nodes.

const VERSION: int = 2
const TOP_LEVEL: int = 30
const STOLEN: float = 0.5  ## share of practice that counts for an art of another school that nobody has shown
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
var hands: PackedStringArray = []  ## the styles of the first and second hand. The first is "" when nothing suits its weapon
var lent: PackedStringArray = []  ## one or two styles whose weapons are only borrowed, the newest first, see "lend" in Story
var inner: String = ""
var fresh: PackedStringArray = []  ## arts that are new in the book
var untold: PackedStringArray = []  ## arts that LearnedPanel still has to show; not saved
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
var meals_over: int = 0  ## journeys since it was eaten; some last longer than one
var meal: String = ""  ## eaten, and still felt
var bounties: Array[Dictionary] = []  ## under way, see Bounties
var paid: int = 0  ## bounties so far
var bundle: Dictionary = {}  ## what whoever beat the hero has taken, see Journey


static func school_of(art: String) -> String:
	for id: String in StyleData.schools():
		var school: Dictionary = StyleData.schools()[id]
		if school["inner"] == art or art in school["styles"]:
			return id
	return ""


## An art that no school teaches: it is found, or somebody on the road shows it.
static func wanders(art: String) -> bool:
	return art != "" and school_of(art) == ""


## What an art asks to be done with it, in place of a teacher, or {}: {text, needs}. Every style has one, and the wandering 内功.
static func deed_of(art: String) -> Dictionary:
	var about: Dictionary = StyleData.inner(art) if StyleData.inners().has(art) else StyleData.load_style(art)["sign"]
	return about.get("deed", {})


## Starts a hero as a pupil of this school, or without one at the beginning of the prologue.
static func begin(new_name: String, new_look: int, school: String) -> HeroRecord:
	var made: HeroRecord = HeroRecord.new()
	made.name = new_name
	World.forget(new_name)
	made.look = new_look
	made.appearance = Appearance.usual(new_look)
	if school != "":
		made.join(school)
		return made
	made.styles[World.opening()["style"]] = _art({})
	made.hands = PackedStringArray([World.opening()["style"]])
	made.begin_story()
	return made


## The prologue, from its first morning.
func begin_story() -> void:
	World.forget(name)
	story = Story.new()
	lent.clear()
	area = World.opening()["area"]
	story.act(["start:" + str(World.opening()["task"])] + World.opening().get("then", []), self)


## Still in the prologue.
func opening() -> bool:
	return story.tasks.has(World.opening()["task"])


## The styles in the hands: whoever has borrowed a weapon leaves their own at home.
func in_hands() -> PackedStringArray:
	return PackedStringArray(Array(hands).filter(func(id: String) -> bool: return id != "")) if lent.is_empty() else lent


## Everything that is in use and grows: the styles in the hands and the 内功.
func in_use() -> Array[String]:
	var made: Array[String] = []
	made.assign((Array(hands) + [inner]).filter(func(id: String) -> bool: return id != ""))
	return made


## In the prologue there is nothing to fight with before somebody lends it, and no style may suit the weapons.
func unarmed() -> bool:
	return in_hands().is_empty() or opening() and lent.is_empty()


func borrow(style: String) -> void:
	lent = PackedStringArray([style] + Array(lent).filter(func(one: String) -> bool: return one != style).slice(0, 1))


## What lay in the bundle is the hero's again.
func unpack() -> void:
	silver += int(bundle.get("silver", 0))
	for id: String in bundle.get("stuff", {}):
		Craft.give(self, id, int(bundle["stuff"][id]))
	bundle = {}


# --- Level

## The first levels come quickly, the later ones ask for whole regions. Chapter 1 ends at about level 7, or 9 for whoever explores it all.
## Level 2 has to stay at 40: the prologue teaches how to spend its points right after the bout with Shu.
static func xp_for(level_wanted: int) -> float:
	return snappedf(66.0 * pow(level_wanted - 1, 2.4) - 26.0, 0.1) if level_wanted > 1 else 0.0


## Until version 1 of the saves a level cost far less. Everybody keeps their level, and their way to the next one.
static func xp_from_before(was: float) -> float:
	var steps: float = pow(was / 40.0, 1.0 / 1.65)  # level 5 and a half is 4.5
	if steps >= TOP_LEVEL - 1:
		return xp_for(TOP_LEVEL)
	var now: int = floori(steps + 0.0005) + 1
	var low: float = 40.0 * pow(now - 1, 1.65)
	return ceilf(10.0 * lerpf(xp_for(now), xp_for(now + 1), clampf((was - low) / (40.0 * pow(now, 1.65) - low), 0.0, 0.999))) / 10.0


## What an enemy made for level `suits` still teaches a hero of this level: everything up to five levels above it, then less and less.
static func teaches(level_now: int, suits: int) -> float:
	return clampf(1.0 - 0.2 * (level_now - suits - 5), 0.1, 1.0)


func level() -> int:
	var now: int = 1
	while now < TOP_LEVEL and xp >= xp_for(now + 1):
		now += 1
	return now


func level_share() -> float:
	var now: int = level()
	return 1.0 if now >= TOP_LEVEL else (xp - xp_for(now)) / (xp_for(now + 1) - xp_for(now))


# --- What it adds up to

## Of the two weapons only the one counts whose hand is in use.
func build(place: int = 0) -> Build:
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
	var all: Dictionary[String, int] = attributes(place)
	made.extra = Attributes.gives(level(), all)
	made.feats = Attributes.feats(all)
	made.epiphanies = PackedStringArray(Craft.stones_in(weapon_for(place) if lent.is_empty() else {}))
	for slot: String in Craft.SETTINGS:
		if worn.has(slot) and not Craft.stones_in(worn[slot]).is_empty():
			made.stones[slot] = Craft.stones_in(worn[slot])[0]
	var more: Dictionary[String, float] = _from_worn(place)
	for key: String in more:
		made.extra[key] = made.extra.get(key, 0.0) + more[key]
	for id: String in StyleData.world()["gifts"]:
		if story.flags.has(Story.GIFT + id):
			for key: String in StyleData.world()["gifts"][id]:
				made.extra[key] = made.extra.get(key, 0.0) + float(StyleData.world()["gifts"][id][key])
	return made


## How much more silver this hero finds, as a share.
func silver_share() -> float:
	return _from_worn(0).get("silver", 0.0)


func _from_worn(place: int) -> Dictionary[String, float]:
	var sum: Dictionary[String, float] = {}
	var all: Array = worn.keys().filter(func(slot: String) -> bool: return not slot in Loot.HANDS).map(func(slot: String) -> Dictionary: return worn[slot])
	if lent.is_empty() and not weapon_for(place).is_empty():
		all.append(weapon_for(place))
	for item: Dictionary in all:
		var more: Dictionary[String, float] = Loot.extra(item)
		for key: String in more:
			sum[key] = sum.get(key, 0.0) + more[key]
	var eaten: Dictionary = Craft.about(meal).get("extra", {})
	for key: String in eaten:
		sum[key] = sum.get(key, 0.0) + float(eaten[key])
	return sum


## The five attributes with what the equipment adds.
func attributes(place: int = 0) -> Dictionary[String, int]:
	return Attributes.with_worn(points, _from_worn(place))


func life(place: int = 0) -> float:
	return Attributes.life(build(place).extra)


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


## A new art that the player should hear about: `untold` until LearnedPanel has shown it, `fresh` until it was looked at or used.
func mark_new(id: String) -> void:
	if not untold.has(id):
		untold.append(id)
	if not in_use().has(id) and not fresh.has(id):
		fresh.append(id)


func look_at_art(id: String) -> void:
	var at: int = fresh.find(id)
	if at >= 0:
		fresh.remove_at(at)


## `shown` is false for whoever has it only from pages.
func learn(id: String, shown: bool = true) -> void:
	if StyleData.inners().has(id):
		if not inners.has(id):
			inners[id] = _art({"shown": shown})
		if inner == "":
			inner = id
	elif not styles.has(id):
		styles[id] = _art({"shown": shown})
		_get_weapon_for(id)
		_find_a_hand(id)


# --- Weapons and the styles that suit them

func hand(place: int) -> String:
	return hands[place] if place < hands.size() else ""


func weapon_at(place: int) -> Dictionary:
	return worn.get(Loot.HANDS[place], {})


## The weapon that the style of this hand is used with. One weapon is enough for two styles of its kind: a hand without a
## weapon of its own uses that of the other hand.
func weapon_for(place: int) -> Dictionary:
	if weapon_at(place).is_empty() and shares(place, hand(place)):
		return weapon_at(1 - place)
	return weapon_at(place)


## Whether this style could be used here with the weapon of the other hand.
func shares(place: int, style: String) -> bool:
	return style != "" and weapon_at(place).is_empty() and not weapon_at(1 - place).is_empty() and family_of(style) == Loot.family_of(weapon_at(1 - place))


## Whether this hand can use a style. With no weapon at all it can still use fists and feet.
func fits(place: int, style: String) -> bool:
	return shares(place, style) or family_of(style) == (Loot.family_of(weapon_at(place)) if not weapon_at(place).is_empty() else "fist")


## Known styles that this hand can use now, the best first.
func fitting(place: int) -> Array[String]:
	var made: Array[String] = []
	made.assign(styles.keys().filter(func(id: String) -> bool: return fits(place, id)))
	made.sort_custom(func(a: String, b: String) -> bool: return level_in(a) > level_in(b))
	return made


static func family_of(style: String) -> String:
	return StyleData.load_style(style)["family"]


## Known styles for this kind of weapon, the best first.
func styles_for(family: String) -> Array[String]:
	var made: Array[String] = []
	made.assign(styles.keys().filter(func(id: String) -> bool: return family_of(id) == family))
	made.sort_custom(func(a: String, b: String) -> bool: return level_in(a) > level_in(b))
	return made


## The kinds of weapon that this hero can use.
func families() -> Array[String]:
	var made: Array[String] = []
	for id: String in styles:
		if not made.has(family_of(id)):
			made.append(family_of(id))
	return made


## The place in the hands of a slot in the fight, which has no empty ones.
func place_of(slot: int) -> int:
	return 1 if lent.is_empty() and (slot == 1 or hand(0) == "") and hand(1) != "" else 0


func _put_in_hand(place: int, id: String) -> void:
	while hands.size() <= place:
		hands.append("")
	hands[place] = id
	while not hands.is_empty() and hands[-1] == "":
		hands.remove_at(hands.size() - 1)


## Whoever knows a style has at least a simple weapon for it.
func _get_weapon_for(id: String) -> void:
	var family: String = family_of(id)
	if not (gear + worn.values()).any(func(item: Dictionary) -> bool: return Loot.slot_of(item) == "weapon" and Loot.family_of(item) == family):
		gear.append(Loot.simple(family))


## After parting with a weapon it may have been the last of its kind.
func stay_armed() -> void:
	if styles.has(World.opening()["style"]) and school() == "":
		return  # in the prologue every weapon is borrowed
	for id: String in styles:
		_get_weapon_for(id)


## A new style goes into a hand that has nothing to do, with a weapon for it if there is none.
func _find_a_hand(id: String) -> void:
	for place: int in 2:
		if hand(place) != "":
			continue
		if weapon_at(place).is_empty() and not shares(place, id):
			_arm(place, family_of(id))
		if fits(place, id):
			_put_in_hand(place, id)
			return


## Wears the best weapon of this kind from the bag, if there is one.
func _arm(place: int, family: String) -> void:
	for i: int in Loot.sorted(gear, "grade", "weapon"):
		if Loot.family_of(gear[i]) == family:
			var found: Dictionary = gear.pop_at(i)
			_lay_into_bag(place)
			worn[Loot.HANDS[place]] = found
			return


func _lay_into_bag(place: int) -> void:
	if not weapon_at(place).is_empty():
		gear.append(weapon_at(place))
		worn.erase(Loot.HANDS[place])


## After a change of weapon: a style that does not suit it any more makes room for the best that does, or for none.
func _suit(place: int) -> void:
	if hand(place) != "" and fits(place, hand(place)):
		return
	var free: Array[String] = fitting(place).filter(func(id: String) -> bool: return id != hand(1 - place))
	_put_in_hand(place, free[0] if not free.is_empty() else "")


## The hand for which this weapon is meant: one that already uses its kind, else a free one, else the first.
func place_for(item: Dictionary) -> int:
	var family: String = Loot.family_of(item)
	for place: int in 2:
		if hand(place) != "" and not weapon_for(place).is_empty() and Loot.family_of(weapon_for(place)) == family or not weapon_at(place).is_empty() and Loot.family_of(weapon_at(place)) == family:
			return place
	for place: int in 2:
		if weapon_at(place).is_empty() and hand(place) == "":
			return place
	return 0


## A found weapon is taken at once only where nothing or something simple is held and a style is there for it.
func _wear_found(item: Dictionary) -> void:
	for place: int in 2:
		var now: Dictionary = weapon_for(place)
		if not now.is_empty() and (not Loot.is_simple(now) or not Craft.stones_in(now).is_empty()):
			continue
		if hand(place) != "" and family_of(hand(place)) == Loot.family_of(item):
			wear(gear.size() - 1, place if not weapon_at(place).is_empty() or now.is_empty() else 1 - place)
			return


## A style whose kind of weapon the hero has never learned.
func is_new_weapon(id: String) -> bool:
	return StyleData.player_styles().has(id) and not styles.keys().any(func(known: String) -> bool: return StyleData.load_style(known)["family"] == StyleData.load_style(id)["family"])


## Practice from a fight. Returns what is new: "", "level" or "ripe".
func practise(id: String, gain: float) -> String:
	var one: Dictionary = art(id)
	if one.is_empty():
		return ""
	var before: int = level_in(id)
	var was_ripe: bool = ripe(id)
	one["points"] = Mastery.practise(one["points"], one["opened"], gain, (STOLEN if is_stolen(id) else 1.0) * (Mastery.KINDRED if kindred(id) else 1.0))
	if ripe(id) and not was_ripe:
		return "ripe"
	return "level" if level_in(id) > before else ""


## An art of another school, learned from pages alone.
func is_stolen(id: String) -> bool:
	return not wanders(id) and not is_member(school_of(id)) and not bool(art(id).get("shown", false))


## 触类旁通: who has mastered one style learns the others faster, and the same with 内功.
func kindred(id: String) -> bool:
	var all: Dictionary[String, Dictionary] = inners if inners.has(id) else styles
	return all.keys().any(func(other: String) -> bool: return other != id and tier(other) >= Build.TOP)


func ripe(id: String) -> bool:
	return not art(id).is_empty() and Mastery.ripe(art(id)["points"], art(id)["opened"])


## Pages that the next breakthrough takes. The last one can be read about only by who has no master to face.
func pages_to_break(id: String) -> int:
	return BREAK_PAGES[clampi(int(art(id)["opened"]), 0, 2)]


## Whoever has no teacher for an art comes further by deeds.
func by_deeds(id: String) -> bool:
	return not deed_of(id).is_empty() and not is_member(school_of(id))


## Deeds done with an art, and how many its next breakthrough asks for.
func deeds(id: String) -> int:
	return int(art(id).get("deeds", 0))


static func deeds_to_break(id: String, opened: int) -> int:
	return int(deed_of(id)["needs"][clampi(opened, 0, 2)])


## How a breakthrough can be had now: "deed" for an art without a teacher, "page", "teacher" or "trial" (won against the master of its school). The last one asks
## a pupil for a duel in which this very art was used.
func ways_to_break(id: String) -> PackedStringArray:
	var ways: PackedStringArray = []
	if not ripe(id):
		return ways
	var opened: int = int(art(id)["opened"])
	var home: String = school_of(id)
	var pupil: bool = is_member(home)
	if (opened < 2 or not pupil) and pages.get(id, 0) >= pages_to_break(id):
		ways.append("page")
	if by_deeds(id) and deeds(id) >= deeds_to_break(id, opened):
		ways.append("deed")
	if pupil and opened < 2 and standing(home) >= BREAK_STANDING[opened]:
		ways.append("teacher")
	if pupil and (bool(art(id)["proved"]) if opened == 2 else int(schools[home]["trials"]) > 0):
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


## Pages for these can be found and bought: only arts that the hero already knows. All others are for people and places to give.
## Those that still wait for a 突破 come first.
func within_reach() -> Array:
	var known: Array = styles.keys() + inners.keys()
	var open: Array = known.filter(func(id: String) -> bool: return int(art(id)["opened"]) < Mastery.GATES.size())
	return open if not open.is_empty() else known


## 偷学: pages of an unknown art, put together.
func can_piece_together(id: String) -> bool:
	return art(id).is_empty() and pages.get(id, 0) >= PAGES_TO_LEARN


func piece_together(id: String) -> bool:
	if not can_piece_together(id):
		return false
	pages[id] -= PAGES_TO_LEARN
	learn(id, false)
	mark_new(id)
	return true


func hold(place: int, id: String) -> void:
	if not styles.has(id):
		return
	if hand(1 - place) == id:  # both hands change, with their weapons
		var before: Array = [weapon_at(0), weapon_at(1), hand(0), hand(1)]
		for i: int in 2:
			worn.erase(Loot.HANDS[i])
			if not before[1 - i].is_empty():
				worn[Loot.HANDS[i]] = before[1 - i]
		for i: int in 2:
			_put_in_hand(i, before[3 - i])
	elif fits(place, id):
		_put_in_hand(place, id)


# --- Schools

func is_member(school: String) -> bool:
	return bool(schools.get(school, {}).get("member", false))


func standing(school: String) -> int:
	return int(schools.get(school, {}).get("standing", 0))


## The school of the hero, or "". There is only one in a life; heroes of older versions may have two.
func school() -> String:
	for id: String in schools:
		if is_member(id):
			return id
	return ""


## 拜师. Teaches the first style and the 内功. What the hero could do before stays behind with the broom.
## Whoever joins at the end of the prologue has the 内功 still before them: it is the first lesson of chapter 1 ("learn:own").
func join(wanted: String, all_at_once: bool = not opening()) -> bool:
	if school() != "":
		return false
	schools[wanted] = {"member": true, "standing": 0, "trials": int(schools.get(wanted, {}).get("trials", 0))}
	if opening():
		lent.clear()
		area = World.home()
		styles.erase(World.opening()["style"])
		hands.clear()
		for place: int in 2:
			_lay_into_bag(place)
	if all_at_once:
		learn(StyleData.schools()[wanted]["inner"])
	learn(StyleData.schools()[wanted]["styles"][0])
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
	mark_new(id)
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
	if Loot.slot_of(item) == "weapon":
		_wear_found(item)
	elif not worn.has(Loot.slot_of(item)):
		wear(gear.size() - 1)
	return true


## `place` is the hand for a weapon, or -1 for the one it suits.
func wear(index: int, place: int = -1) -> void:
	var item: Dictionary = gear[index]
	var slot: String = Loot.slot_of(item)
	if slot == "weapon":
		place = place_for(item) if place < 0 else place
		slot = Loot.HANDS[place]
	gear.remove_at(index)
	if worn.has(slot):
		gear.append(worn[slot])
	worn[slot] = item
	if slot in Loot.HANDS:
		var other: String = hand(1 - place)
		if other != "" and not fits(1 - place, other):  # it used the weapon that was here, and takes it over
			_arm(1 - place, family_of(other))
		_suit(place)
		_suit(1 - place)


func take_off(slot: String) -> void:
	if worn.has(slot) and gear.size() < Loot.MOST:
		gear.append(worn[slot])
		worn.erase(slot)
		if slot in Loot.HANDS:
			_suit(Loot.HANDS.find(slot))
			_suit(1 - Loot.HANDS.find(slot))


func sell(index: int) -> void:
	if Loot.is_simple(gear[index]):
		return
	var item: Dictionary = gear.pop_at(index)
	Craft.free_stones(item, self)
	silver += Loot.price(item)
	stay_armed()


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

## Weapons of older versions had no kind, and there was only one: they become what the hero can use, and every style in a
## hand gets a weapon that suits it.
func _sort_weapons() -> void:
	var known: Array[String] = families()
	if worn.has("weapon") and not worn["weapon"].has("family"):
		worn["weapon"]["family"] = family_of(hand(0)) if hand(0) != "" else known[0]
	var at: int = 0
	for item: Dictionary in gear + worn.values():
		if Loot.slot_of(item) == "weapon" and not item.has("family"):
			item["family"] = known[at % known.size()]
			at += 1
	if styles.has(World.opening()["style"]) and school() == "":
		return  # in the prologue every weapon is borrowed
	stay_armed()
	# In 0.23.0 a second style of a kind came with a second simple weapon. It would only keep the better one away.
	for place: int in [1, 0]:
		if Loot.is_simple(weapon_at(place)) and Craft.stones_in(weapon_at(place)).is_empty() and not weapon_at(1 - place).is_empty() and Loot.family_of(weapon_at(0)) == Loot.family_of(weapon_at(1)):
			worn.erase(Loot.HANDS[place])
	for place: int in 2:
		if hand(place) != "" and not fits(place, hand(place)):
			_arm(place, family_of(hand(place)))


func to_data() -> Dictionary:
	return {"version": VERSION, "name": name, "look": look, "appearance": appearance.duplicate(), "xp": xp, "silver": silver, "styles": styles.duplicate(true), "inners": inners.duplicate(true),
		"hands": Array(hands), "inner": inner, "fresh": Array(fresh), "lent": Array(lent), "gear": gear.duplicate(true), "worn": worn.duplicate(true), "pages": pages.duplicate(), "schools": schools.duplicate(true),
		"runs": runs.duplicate(), "count": count, "points": points.duplicate(), "area": area, "story": story.to_data(), "bought": bought.duplicate(true),
		"pouch": pouch.duplicate(), "remedy": remedy, "used": used, "meal": meal, "meals_over": meals_over, "bounties": bounties.duplicate(true), "paid": paid, "bundle": bundle.duplicate(true)}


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
	if version < 2.0:
		made.xp = xp_from_before(made.xp)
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
		if made.hands.size() < 2 and (str(id) == "" or made.styles.has(str(id)) and not made.hands.has(str(id))):
			made.hands.append(str(id))
	if not raw.get("hands") is Array:
		made.hands.append(made.styles.keys()[0])
	while not made.hands.is_empty() and made.hands[-1] == "":
		made.hands.remove_at(made.hands.size() - 1)
	made.inner = str(raw.get("inner", "")) if made.inners.has(str(raw.get("inner", ""))) else ""
	for id: Variant in (raw["fresh"] if raw.get("fresh") is Array else []):
		if id is String and not made.art(id).is_empty() and not made.fresh.has(id):
			made.fresh.append(id)
	for id: Variant in (raw["lent"] if raw.get("lent") is Array else []):
		if id is String and StyleData.player_styles().has(id) and made.lent.size() < 2 and not made.lent.has(id):
			made.lent.append(id)
	for item: Variant in (raw["gear"] if raw.get("gear") is Array else []):
		var clean: Dictionary = Loot.tidy(item)
		if not clean.is_empty() and made.gear.size() < Loot.MOST + 12:  # simple weapons come even into a full bag
			made.gear.append(clean)
	for slot: String in _table(raw.get("worn")):
		var clean: Dictionary = Loot.tidy(raw["worn"][slot])
		if not clean.is_empty() and (Loot.slot_of(clean) == slot or slot in Loot.HANDS and Loot.slot_of(clean) == "weapon"):
			made.worn[slot] = clean
	made._sort_weapons()
	for id: String in _table(raw.get("pages")):
		if StyleData.player_styles().has(id) or StyleData.inners().has(id):
			made.pages[id] = clampi(int(Loot._number(raw["pages"][id])), 0, 999)
	for id: String in _table(raw.get("schools")):
		if StyleData.schools().has(id):
			var one: Dictionary = _table(raw["schools"][id])
			made.schools[id] = {"member": one.get("member") is bool and one["member"], "standing": clampi(int(Loot._number(one.get("standing"))), 0, 99999), "trials": clampi(int(Loot._number(one.get("trials"))), 0, 5)}
	for id: String in _table(raw.get("runs")):
		made.runs[id] = clampi(int(Loot._number(raw["runs"][id])), 0, 5)
	made.points = Attributes.tidy(_table(raw.get("points")), made.level())
	made.story = Story.from_data(raw.get("story"))
	made.bought = Shop.tidy(raw.get("bought"))
	made.pouch = Craft.tidy(raw.get("pouch"))
	Craft.remember(made)
	made.remedy = raw["remedy"] if raw.get("remedy") is String and Craft.kind_of(raw["remedy"]) == "remedy" else ""
	made.used = clampi(int(Loot._number(raw.get("used"))), 0, 99)
	made.meals_over = maxi(int(raw.get("meals_over", 0)), 0)
	made.meal = raw["meal"] if raw.get("meal") is String and Craft.kind_of(raw["meal"]) == "meal" else ""
	made.bounties = Bounties.tidy(raw.get("bounties"))
	made.paid = maxi(int(Loot._number(raw.get("paid"))), 0)
	made.bundle = _bundle(raw.get("bundle"))
	made.area = raw["area"] if World.has_area(raw.get("area")) else World.home()
	if made.opening() and int(Loot._number(_table(raw.get("story")).get("edition"))) != int(World.opening()["edition"]):
		made.begin_story()  # the prologue has been written anew, and its steps are others
	return made


## What somebody took from the hero, see Journey: {area, ground, number, who, silver, stuff}, or {}.
static func _bundle(raw: Variant) -> Dictionary:
	if not raw is Dictionary or raw.is_empty() or not World.has_area(raw.get("area")):
		return {}
	return {"area": raw["area"], "ground": int(Loot._number(raw.get("ground"))), "number": int(Loot._number(raw.get("number"))), "who": str(raw.get("who", "")).left(40),
		"silver": clampi(int(Loot._number(raw.get("silver"))), 0, 999999), "stuff": Craft.tidy(raw.get("stuff"))}


static func _art(raw: Variant) -> Dictionary:
	var one: Dictionary = _table(raw)
	return {"points": clampf(Loot._number(one.get("points")), 0.0, 1.0e6), "opened": clampi(int(Loot._number(one.get("opened"))), 0, Build.TOP),
		"ways": Ways.tidy(one.get("ways")), "proved": one.get("proved") is bool and one["proved"], "shown": one.get("shown") is bool and one["shown"], "deeds": clampi(int(Loot._number(one.get("deeds"))), 0, 99999)}


static func _table(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}
