class_name Story
## What one hero has seen, promised and done in the world. It is saved with the hero.
## Data speaks to it in short words. Conditions: "flag:x", "task:x" (under way), "task:x=2" (at that step, from 0), "done:x",
## "seen:area", "won:dungeon", "member:school" (or "member:any"), "level:8", "has:letter" or "has:herb:3", "guest:2/6" (it is such a visit to the library that its number leaves 2 when divided by 6), each also with "!" before it for the opposite.
## Effects: "flag:x", "start:task", "silver:50", "xp:60", "page:art:2", "standing:school:10",
## "item:letter" or "item:herb:2", "lose:letter", "stuff:iron:2" for the pouch, "stone:frost" for a stone that is found only once, "step:task=2" goes on elsewhere in a task, "end:task" ends it here.
## "heard:person" counts as having talked with them, "do:x" as having done it. "scene:x" is played as soon as nothing else is open, "go:area"
## leads there. "lend:style" puts a borrowed weapon into the hands, beside the one borrowed before (which is "do:second"); "lend:" gives all back. "join:school". "lean:ask" and "lean:decide" count
## quietly how somebody treats others. "learn:own" is the 内功 of the own sect and "learn:second" its second style, "page:own" is one for the art in the first hand, "gear:shoes" a find of that kind, "choose:gear" three good pieces to pick one from. "eat:stew" is a meal on the spot.
## Goals of a task: "visit:area", "talk:person", "win:dungeon", "fell:any:12" or "fell:brute:2",
## "broke:Bamboo:10", "flag:x", "flags:met_:5" (so many that begin so), "have:herb:3" (carry so many), "bring:person:herb:3" (hand them over), "lead:person:area" (walk
## there with them), "do:strong:2" (use what a button does, see Journey). A step may have effects of its own in "then", and lie in an "area" other than the one of its task. A task ends with the first of its "endings" whose conditions hold, or else with "gives".

const CONDITIONS: PackedStringArray = ["flag", "task", "done", "seen", "won", "member", "level", "has", "knows", "guest"]
const EFFECTS: PackedStringArray = ["flag", "start", "silver", "xp", "page", "standing", "item", "lose", "step", "end", "stuff", "stone", "learn", "heard", "do", "film", "card", "scene", "go", "lend", "join", "lean", "gear", "choose", "eat", "gift", "named"]
const GOALS: PackedStringArray = ["visit", "talk", "win", "fell", "broke", "flag", "flags", "have", "bring", "lead", "do"]
const ME: String = "me"  ## the hero, where a scene names who speaks or acts
const LEANS: PackedStringArray = ["ask", "decide"]
const GIFT: String = "gift/"  ## the flag that remembers one of the "gifts" of data/world.json
const MOST: int = 500  ## of each kind in a save

var flags: PackedStringArray = []
var seen: PackedStringArray = []
var done: PackedStringArray = []
var items: Dictionary[String, int] = {}  ## what the hero carries for the story, see "things"
var leans: Dictionary[String, int] = {}  ## 问 and 断, counted and never shown
var ahead: PackedStringArray = []  ## what still has to be shown: "film:x", "card:chapter", "scene:x", "go:area"
var visits: int = 0  ## to the library
var follows: String = ""  ## the task that the player has picked to be shown first
static var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
static var names: Callable  ## says what to press for "{strong}" in the text of a step

var tasks: Dictionary[String, Dictionary] = {}  ## under way: {step, count, with: whether the person to be led walks along}


static func all_hold(conditions: Array, hero: HeroRecord) -> bool:
	return conditions.all(func(one: String) -> bool: return hero.story.holds(one, hero))


func holds(condition: String, hero: HeroRecord) -> bool:
	if condition.begins_with("!"):
		return not holds(condition.substr(1), hero)
	var what: String = condition.get_slice(":", 1)
	match condition.get_slice(":", 0):
		"flag":
			return flags.has(what)
		"task":
			var id: String = what.get_slice("=", 0)
			return tasks.has(id) and (not what.contains("=") or int(tasks[id]["step"]) == int(what.get_slice("=", 1)))
		"done":
			return done.has(what)
		"seen":
			return seen.has(what)
		"won":
			return hero.runs.get(what, 0) > 0
		"member":
			return hero.school() != "" if what == "any" else hero.is_member(what)
		"level":
			return hero.level() >= int(what)
		"knows":
			return not hero.art(what).is_empty()
		"has":
			return items.get(what, 0) >= _amount(condition)
		"guest":
			return visits % maxi(int(what.get_slice("/", 1)), 1) == int(what.get_slice("/", 0))
	return false


## Does what a conversation or a task brings. Returns what the player should read.
func act(effects: Array, hero: HeroRecord) -> PackedStringArray:
	var news: PackedStringArray = []
	for effect: String in effects:
		var what: String = effect.get_slice(":", 1)
		match effect.get_slice(":", 0):
			"flag":
				if not flags.has(what):
					flags.append(what)
					news.append_array(happened("flag", what, hero))
			"start":
				news.append_array(start(what, hero))
			"silver":
				var pay: int = roundi(int(what) * (1.0 + hero.silver_share())) if int(what) > 0 else int(what)
				hero.silver += pay
				news.append(Words.say("+%d silver") % pay)
			"xp":
				hero.xp += float(what)
				news.append(Words.say("+%d experience") % int(what))
			"item":
				items[what] = items.get(what, 0) + _amount(effect)
				news.append(Words.say("You have: %s") % World.thing(what)["name"])
				news.append_array(happened("item", what, hero))
			"stuff":
				Craft.give(hero, what, _amount(effect))
				news.append("+%d %s" % [_amount(effect), Craft.about(what)["name"]])
			"stone":
				if hero.story.flags.has(Craft.KNOWN + what):  # a second time there is only dust
					news.append_array(act(["stuff:jade:2"], hero))
				else:
					Craft.give(hero, what)
					news.append(Words.say("A stone: %s") % Craft.about(what)["name"])
			"gift":  # makes the hero stronger for good, and only once
				if not flags.has(GIFT + what):
					flags.append(GIFT + what)
					for key: String in StyleData.world()["gifts"][what]:
						news.append(Words.say("真气 +%d, for good") % int(StyleData.world()["gifts"][what][key]))
			"eat":
				hero.meal = what
				hero.meals_over = 0
				news.append(Words.say("Eaten: %s") % Craft.about(what)["name"])
			"lose":
				_lose(what, _amount(effect))
			"step":
				var id: String = what.get_slice("=", 0)
				if tasks.has(id):
					tasks[id] = {"step": clampi(int(what.get_slice("=", 1)), 0, World.task(id)["steps"].size()), "count": 0}
					news.append_array(_go_on(id, hero))
			"end":
				if tasks.has(what):
					news.append_array(_end(what, hero))
			"learn":
				if what in ["own", "second"]:  # the 内功 of the own sect, or its second style
					var sect: Dictionary = StyleData.schools().get(hero.school(), {})
					what = "" if sect.is_empty() else sect["inner"] if what == "own" else sect["styles"][1]
				if what != "" and hero.art(what).is_empty():
					var hands: int = hero.in_hands().size()
					var family: bool = hero.is_new_weapon(what)
					hero.learn(what)
					hero.mark_new(what)
					news.append(Words.say("Learned: %s") % StyleData.told_name(what))
					if hero.in_hands().size() > hands:
						news.append(Words.say("A second weapon at your side. 换 changes to it, also in the middle of a chain."))
					elif family:
						news.append(Words.say("A new kind of weapon. It lies in your bag: equip it, and its style is ready."))
			"heard":
				news.append_array(happened("talk", what, hero))
			"do":
				news.append_array(happened("do", what, hero))
			"film", "card", "scene", "go", "choose":
				ahead.append(effect)
			"lend":
				if what == "":
					hero.lent.clear()
				else:
					hero.borrow(what)
					news.append(Words.say("Borrowed: %s") % StyleData.told_name(what))
					if hero.lent.size() > 1:
						news.append_array(happened("do", "second", hero))
			"join":
				hero.join(what)
			"lean":
				leans[what] = leans.get(what, 0) + 1
			"named":  # one of a kind: whoever has it already gets nothing more
				if not flags.has("named/" + what):
					flags.append("named/" + what)
					hero.take(Loot.named(what))
					news.append(Words.say("Found: %s") % Loot.title(Loot.named(what)))
			"gear":
				var item: Dictionary = Loot.roll(_chance, 2, 0.35, what, hero.families(), Chapters.finest(hero))
				hero.take(item)
				news.append(Words.say("Found: %s") % Loot.title(item))
			"page":
				if what == "own":
					what = hero.in_use()[0]
				hero.pages[what] = hero.pages.get(what, 0) + _amount(effect)
				news.append(Words.say("A page of %s") % StyleData.told_name(what))
			"standing":
				hero.earn_standing(what, int(effect.get_slice(":", 2)))
				news.append(Words.say("贡献 +%d") % int(effect.get_slice(":", 2)))
	return news


func start(id: String, hero: HeroRecord) -> PackedStringArray:
	if tasks.has(id) or done.has(id) or World.task(id).is_empty():
		return []
	tasks[id] = {"step": 0, "count": 0}
	return PackedStringArray([Words.say("New task: %s") % World.task(id)["name"]]) + _go_on(id, hero)


## Something took place in the world: tasks that waited for it go on.
func happened(kind: String, what: String, hero: HeroRecord) -> PackedStringArray:
	var news: PackedStringArray = []
	if kind == "visit" and not seen.has(what):
		seen.append(what)
	if kind == "visit" and what == "library":
		visits += 1
	for id: String in tasks.keys():
		if not tasks.has(id):  # another one has ended it just now
			continue
		var goal: PackedStringArray = goal_of(id)
		var there: bool = false
		match goal[0]:
			"flags":
				there = kind == "flag" and _begin_with(goal[1]) >= int(goal[2])
			"have":
				there = kind == "item" and items.get(goal[1], 0) >= int(goal[2])
			"bring":
				there = kind == "talk" and goal[1] == what and items.get(goal[2], 0) >= int(goal[3])
				if there:
					_lose(goal[2], int(goal[3]))
			"lead":
				there = kind == "visit" and goal[2] == what and tasks[id].get("with", false)
				if kind == "talk" and goal[1] == what and not tasks[id].get("with", false):
					tasks[id]["with"] = true
					news.append(Words.say("%s comes with you.") % World.person(what)["name"])
			_:
				if goal[0] == kind and (goal[1] == what or goal[1] == "any"):
					tasks[id]["count"] = int(tasks[id]["count"]) + 1
					there = int(tasks[id]["count"]) >= int(goal[2])
		if there:
			news.append_array(_pass(id, hero))
			news.append_array(_go_on(id, hero))
	return news


## What grows by the road can be picked again after each journey.
func grow_back() -> void:
	flags = PackedStringArray(Array(flags).filter(func(one: String) -> bool:
		return not one.begins_with("found/") or not World.find(one.get_slice("/", 1), int(one.get_slice("/", 2))).get("grows", false)))


func _begin_with(start_of_it: String) -> int:
	return Array(flags).filter(func(one: String) -> bool: return one.begins_with(start_of_it)).size()


## The number at the end of a word, or 1.
static func _amount(word: String) -> int:
	return maxi(int(word.get_slice(":", 2)), 1) if word.get_slice_count(":") > 2 else 1


func _lose(what: String, count: int) -> void:
	items[what] = items.get(what, 0) - count
	if items[what] <= 0:
		items.erase(what)


## Who walks with the hero at the moment.
func led() -> PackedStringArray:
	var made: PackedStringArray = []
	for id: String in tasks:
		if goal_of(id)[0] == "lead" and tasks[id].get("with", false):
			made.append(goal_of(id)[1])
	return made


## They were hurt and went back to where they came from. Speaking to them begins it again.
func leave_behind(person: String) -> void:
	for id: String in tasks:
		if goal_of(id)[0] == "lead" and goal_of(id)[1] == person:
			tasks[id]["with"] = false


## [kind, what, how often] of the present step; [bring, person, thing, how many]; [lead, person, area].
func goal_of(id: String) -> PackedStringArray:
	var parts: PackedStringArray = str(World.task(id)["steps"][int(tasks[id]["step"])]["goal"]).split(":")
	if parts.size() < (4 if parts[0] == "bring" else 3):
		parts.append("1")
	return parts


## Where the present step leads to in this area, or [].
func way_to(id: String, area: String) -> Array:
	var step: Dictionary = World.task(id)["steps"][int(tasks[id]["step"])]
	return step["at"] if step.has("at") and place_of(id) == area else []


## The area in which the present step is done.
func place_of(id: String) -> String:
	return World.task(id)["steps"][int(tasks[id]["step"])].get("area", World.task(id).get("area", ""))


## The line for the present step, with a count where there is one.
func step_text(id: String) -> String:
	var text: String = _named(World.task(id)["steps"][int(tasks[id]["step"])]["text"])
	var goal: PackedStringArray = goal_of(id)
	if goal[0] in ["bring", "lead"] or int(goal[2]) < 2:
		return text
	return "%s   %d/%d" % [text, items.get(goal[1], 0) if goal[0] == "have" else _begin_with(goal[1]) if goal[0] == "flags" else int(tasks[id]["count"]), int(goal[2])]


static func _named(text: String) -> String:
	while names.is_valid() and text.contains("{"):
		var what: String = text.get_slice("{", 1).get_slice("}", 0)
		text = text.replace("{%s}" % what, names.call(what))
	return text


## The present step is behind the hero, and brings what it brings.
func _pass(id: String, hero: HeroRecord) -> PackedStringArray:
	var step: Dictionary = World.task(id)["steps"][int(tasks[id]["step"])]
	tasks[id] = {"step": int(tasks[id]["step"]) + 1, "count": 0}
	return act(step.get("then", []), hero)


## The task that is shown while walking: the one the player follows, or else the story first.
func leading() -> String:
	if tasks.has(follows):
		return follows
	return leading_story() if leading_story() != "" else tasks.keys()[0] if not tasks.is_empty() else ""


func leading_story() -> String:
	for id: String in tasks:
		if World.task(id).get("story", false):
			return id
	return ""


## All tasks under way as they are listed: the followed one, the story, the others.
func in_order() -> Array[String]:
	var made: Array[String] = []
	made.assign([follows, leading_story()] + tasks.keys().filter(is_main) + tasks.keys())
	var once: Array[String] = []
	for id: String in made:
		if tasks.has(id) and not once.has(id):
			once.append(id)
	return once


static func is_main(id: String) -> bool:
	return World.task(id).get("story", false)


## What was done in a task before its present step.
func steps_behind(id: String) -> PackedStringArray:
	return PackedStringArray(World.task(id)["steps"].slice(0, int(tasks[id]["step"])).filter(func(step: Dictionary) -> bool: return Array(step.get("if", [])).all(func(one: String) -> bool: return flags.has(one.get_slice(":", 1)) != one.begins_with("!"))).map(func(step: Dictionary) -> String: return _named(step["text"])))


## Passes over steps that this hero has done before, and ends the task after its last.
func _go_on(id: String, hero: HeroRecord) -> PackedStringArray:
	var steps: Array = World.task(id)["steps"]
	var news: PackedStringArray = []
	while tasks.has(id) and int(tasks[id]["step"]) < steps.size():
		if not all_hold(steps[int(tasks[id]["step"])].get("if", []), hero):  # a step that is only for those who chose otherwise
			tasks[id] = {"step": int(tasks[id]["step"]) + 1, "count": 0}
			continue
		var goal: PackedStringArray = goal_of(id)
		if not (goal[0] == "win" and holds("won:" + goal[1], hero) or goal[0] == "visit" and seen.has(goal[1]) or goal[0] == "flag" and flags.has(goal[1]) or goal[0] == "flags" and _begin_with(goal[1]) >= int(goal[2]) \
				or goal[0] == "have" and items.get(goal[1], 0) >= int(goal[2]) or goal[0] == "do" and goal[1] == "points" and hero.points_left() == 0 \
				or goal[0] == "do" and goal[1] == "second" and hero.lent.size() > 1):
			if goal[0] == "lead":
				tasks[id]["with"] = true
			news.append(step_text(id))
			return news
		news.append_array(_pass(id, hero))
	return news + _end(id, hero) if tasks.has(id) else news


func _end(id: String, hero: HeroRecord) -> PackedStringArray:
	tasks.erase(id)
	done.append(id)
	var news: PackedStringArray = [Words.say("Done: %s") % World.task(id)["name"]]
	for one: Dictionary in World.task(id).get("endings", []):
		if all_hold(one.get("if", []), hero):
			return news + PackedStringArray([one["text"]]) + act(one.get("gives", []), hero)
	return news + act(World.task(id).get("gives", []), hero)


# --- Saving

func to_data() -> Dictionary:
	return {"edition": int(World.opening()["edition"]), "flags": Array(flags), "seen": Array(seen), "done": Array(done), "items": items.duplicate(), "leans": leans.duplicate(), "ahead": Array(ahead), "follows": follows, "visits": visits, "tasks": tasks.duplicate(true)}


## Keeps what this version knows.
static func from_data(raw: Variant) -> Story:
	var made: Story = Story.new()
	if not raw is Dictionary:
		return made
	made.flags = _list(raw.get("flags"), func(_id: String) -> bool: return true)
	made.seen = _list(raw.get("seen"), World.has_area)
	made.done = _list(raw.get("done"), func(id: String) -> bool: return not World.task(id).is_empty())
	made.ahead = _list(raw.get("ahead"), func(one: String) -> bool:
		return one == "choose:gear" or one.begins_with("card:") and not Chapters.about(one.get_slice(":", 1)).is_empty() or one.begins_with("film:") and StyleData.films().has(one.get_slice(":", 1)) or one.begins_with("scene:") and not World.scene(one.get_slice(":", 1)).is_empty() or one.begins_with("go:") and World.has_area(one.get_slice(":", 1)))
	for one: String in LEANS:
		if raw.get("leans") is Dictionary and raw["leans"].has(one):
			made.leans[one] = clampi(int(Loot._number(raw["leans"][one])), 0, 999)
	var carried: Variant = raw.get("items")
	for id: Variant in (carried if carried is Dictionary else {}):
		if id is String and not World.thing(id).is_empty() and int(Loot._number(carried[id])) > 0:
			made.items[id] = mini(int(Loot._number(carried[id])), 999)
	var under_way: Variant = raw.get("tasks")
	for id: Variant in (under_way if under_way is Dictionary else {}):
		if id is String and not World.task(id).is_empty() and not made.done.has(id) and under_way[id] is Dictionary:
			var step: int = int(Loot._number(under_way[id].get("step")))
			if step >= 0 and step < World.task(id)["steps"].size():
				made.tasks[id] = {"step": step, "count": clampi(int(Loot._number(under_way[id].get("count"))), 0, 9999)}
				if under_way[id].get("with") is bool and under_way[id]["with"]:
					made.tasks[id]["with"] = true
	made.visits = clampi(int(Loot._number(raw.get("visits"))), 0, 9999)
	made.follows = str(raw["follows"]) if raw.get("follows") is String and made.tasks.has(raw["follows"]) else ""
	return made


static func _list(raw: Variant, fits: Callable) -> PackedStringArray:
	var made: PackedStringArray = []
	for one: Variant in (raw if raw is Array else []):
		if one is String and made.size() < MOST and not made.has(one) and fits.call(one):
			made.append(one)
	return made
