class_name Story
## What one hero has seen, promised and done in the world. It is saved with the hero.
## Data speaks to it in short words. Conditions: "flag:x", "task:x" (under way), "task:x=2" (at that step, from 0), "done:x",
## "seen:area", "won:dungeon", "member:school", "level:8", each also with "!" before it for the opposite.
## Effects: "flag:x", "start:task", "silver:50", "xp:60", "page:art:2", "standing:school:10".
## Goals of a task: "visit:area", "talk:person", "win:dungeon", "fell:any:12" or "fell:brute:2",
## "broke:Bamboo:10", "flag:x".

const CONDITIONS: PackedStringArray = ["flag", "task", "done", "seen", "won", "member", "level"]
const EFFECTS: PackedStringArray = ["flag", "start", "silver", "xp", "page", "standing"]
const GOALS: PackedStringArray = ["visit", "talk", "win", "fell", "broke", "flag"]
const MOST: int = 500  ## of each kind in a save

var flags: PackedStringArray = []
var seen: PackedStringArray = []
var done: PackedStringArray = []
var tasks: Dictionary[String, Dictionary] = {}  ## under way: {step, count}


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
			return hero.is_member(what)
		"level":
			return hero.level() >= int(what)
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
				hero.silver += int(what)
				news.append(Words.say("+%d silver") % int(what))
			"xp":
				hero.xp += float(what)
				news.append(Words.say("+%d experience") % int(what))
			"page":
				var count: int = maxi(int(effect.get_slice(":", 2)), 1) if effect.get_slice_count(":") > 2 else 1
				hero.pages[what] = hero.pages.get(what, 0) + count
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
	for id: String in tasks.keys():
		var goal: PackedStringArray = goal_of(id)
		if goal[0] == kind and (goal[1] == what or goal[1] == "any"):
			tasks[id]["count"] = int(tasks[id]["count"]) + 1
			if int(tasks[id]["count"]) >= int(goal[2]):
				tasks[id] = {"step": int(tasks[id]["step"]) + 1, "count": 0}
				news.append_array(_go_on(id, hero))
	return news


## [kind, what, how often] of the present step.
func goal_of(id: String) -> PackedStringArray:
	var parts: PackedStringArray = str(World.task(id)["steps"][int(tasks[id]["step"])]["goal"]).split(":")
	if parts.size() < 3:
		parts.append("1")
	return parts


## The line for the present step, with a count where there is one.
func step_text(id: String) -> String:
	var text: String = World.task(id)["steps"][int(tasks[id]["step"])]["text"]
	var most: int = int(goal_of(id)[2])
	return text if most < 2 else "%s   %d/%d" % [text, int(tasks[id]["count"]), most]


## The task that is shown while walking: the story first.
func leading() -> String:
	for id: String in tasks:
		if World.task(id).get("story", false):
			return id
	return tasks.keys()[0] if not tasks.is_empty() else ""


## Passes over steps that this hero has done before, and ends the task after its last.
func _go_on(id: String, hero: HeroRecord) -> PackedStringArray:
	var steps: Array = World.task(id)["steps"]
	while int(tasks[id]["step"]) < steps.size():
		var goal: PackedStringArray = goal_of(id)
		if not (goal[0] == "win" and holds("won:" + goal[1], hero) or goal[0] == "visit" and seen.has(goal[1]) or goal[0] == "flag" and flags.has(goal[1])):
			return [step_text(id)]
		tasks[id]["step"] = int(tasks[id]["step"]) + 1
	tasks.erase(id)
	done.append(id)
	return PackedStringArray([Words.say("Done: %s") % World.task(id)["name"]]) + act(World.task(id).get("gives", []), hero)


# --- Saving

func to_data() -> Dictionary:
	return {"flags": Array(flags), "seen": Array(seen), "done": Array(done), "tasks": tasks.duplicate(true)}


## Keeps what this version knows.
static func from_data(raw: Variant) -> Story:
	var made: Story = Story.new()
	if not raw is Dictionary:
		return made
	made.flags = _list(raw.get("flags"), func(_id: String) -> bool: return true)
	made.seen = _list(raw.get("seen"), World.has_area)
	made.done = _list(raw.get("done"), func(id: String) -> bool: return not World.task(id).is_empty())
	var under_way: Variant = raw.get("tasks")
	for id: Variant in (under_way if under_way is Dictionary else {}):
		if id is String and not World.task(id).is_empty() and not made.done.has(id) and under_way[id] is Dictionary:
			var step: int = int(Loot._number(under_way[id].get("step")))
			if step >= 0 and step < World.task(id)["steps"].size():
				made.tasks[id] = {"step": step, "count": clampi(int(Loot._number(under_way[id].get("count"))), 0, 9999)}
	return made


static func _list(raw: Variant, fits: Callable) -> PackedStringArray:
	var made: PackedStringArray = []
	for one: Variant in (raw if raw is Array else []):
		if one is String and made.size() < MOST and not made.has(one) and fits.call(one):
			made.append(one)
	return made
