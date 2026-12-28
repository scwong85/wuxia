class_name StylePicture
## What each mastery and each 变招 adds to the picture of a style. Only to look at: it runs in every game of a party alike and
## never changes a number. The recipes are in data/styles/*.json:
##
## "paint": "second" is the second motif, in 攻 and 强 from the third mastery on; "full" the whole picture of the 绝 at the
## fourth, with a small echo in the last blow of 攻. "ways": "show" is what this 变招 looks like.
##
## A recipe: "as" says where (see PLACES), "stand" which upright picture and "how" it appears, "size" and "count";
## "mark" on the ground with "wide"; "falls" with "few"; "line" from the hero to the enemy; "grows" with every hit on the same
## enemy; "touch" its own colour; "high", "life", "far"; "late" waits for the last blow of the form.

## one: on the enemy that was hit, in an ultimate only on the strongest. all: on everybody it hits. near: from the enemy to
## the neighbours. front: before the hero. lane: along the way of the blow. feet: under the hero. round: circles the hero.
const PLACES: PackedStringArray = ["one", "all", "near", "front", "lane", "feet", "round"]
const FIELDS: PackedStringArray = ["as", "stand", "how", "size", "count", "mark", "wide", "falls", "few", "line", "grows", "touch", "high", "life", "far", "late"]
const AT_HIT: PackedStringArray = ["one", "all", "near"]
const NEIGHBOURS: float = 3.4
const LONGEST_ROW: int = 5

var _impact: Impact
var _seen: Dictionary[Fighter, FormClock] = {}
var _done: Dictionary[Fighter, Array] = {}  ## who of the enemies has had its picture in this form
var _rows: Dictionary[Fighter, Array] = {}  ## [the last enemy, hits in a row]


func _init(impact: Impact) -> void:
	_impact = impact


## Every recipe that belongs to what this fighter does now: [recipe, how large].
func _recipes(who: Fighter, form: FormClock) -> Array[Array]:
	var made: Array[Array] = []
	if form == null or who.build == null or not who.style().has("arts"):
		return made
	var id: String = form.id
	var part: String = who.part_of(id)
	var paint: Dictionary = Impact.paint_of(who)
	if part == "":
		return made
	if part != "ultimate" and who.tier() >= 2 and paint.has("second"):
		made.append([paint["second"], 0.8 if part == "basic" else 1.15])
	if who.tier() >= 3 and paint.has("full"):
		if part == "ultimate":
			made.append([paint["full"], 1.0])
		elif part == "basic" and id == last_of_chain(who.style(), who.tier()):
			made.append([paint["full"], 0.5])
	var way: Dictionary = who.build.way_for(who.style(), id)
	if way.has("show"):
		made.append([way["show"], 1.0])
	return made


## Whether the chosen 变招 of this part has a picture of its own, so that the common rings can stay away.
static func has_own(who: Fighter, part: String) -> bool:
	return who.build != null and Ways.chosen(who.style(), who.build.ways.get(who.style().get("id", ""), []), who.tier()).any(func(way: Dictionary) -> bool: return way["part"] == part and way.has("show"))


## The same for what this fighter did last.
func shows(who: Fighter) -> bool:
	return who.build != null and _seen.get(who) != null and who.build.way_for(who.style(), _seen[who].id).has("show")


## For a new room, where the old enemies are gone.
func clear() -> void:
	_seen.clear()
	_done.clear()
	_rows.clear()


static func last_of_chain(style: Dictionary, tier: int) -> String:
	var found: String = ""
	for row: Dictionary in style["arts"]["chain"]:
		if int(row["tier"]) <= tier:
			found = row["moves"][-1]
	return found


func swung(who: Fighter) -> void:
	if who.form == null:
		return
	var first: bool = _seen.get(who) != who.form
	if first:
		_seen[who] = who.form
		_done[who] = []
	var windows: Array = who.form.move["hitWindowsMs"]
	var last: bool = who.form.ms >= float(windows[-1][0]) - 46.0  # they swing 45 ms before
	for pair: Array in _recipes(who, who.form):
		var recipe: Dictionary = pair[0]
		if not recipe["as"] in AT_HIT and (last if recipe.get("late", false) else first):
			_paint(recipe, who, null, pair[1])


## Something thrown may land when the form is over, so it counts for the last one.
func hit(who: Fighter, target: Fighter, last: bool) -> void:
	var form: FormClock = _seen.get(who)
	if form == null:
		return
	var ultimate: bool = who.part_of(form.id) == "ultimate"
	if last and not form.move["shape"]["type"] in ["throw", "spirits"]:  # everything comes together at the end
		if target == _strongest(who) if ultimate else target in _done.get(who, []) and _long(form):
			_gather(who, form, target)
	var done: Array = _done.get_or_add(who, [])
	if target in done:
		return
	done.append(target)
	var row: Array = _rows.get(who, [null, 0])
	_rows[who] = [target, mini(int(row[1]) + 1, LONGEST_ROW) if is_same(row[0], target) else 0]
	for pair: Array in _recipes(who, form):
		var recipe: Dictionary = pair[0]
		if not recipe["as"] in AT_HIT or recipe["as"] == "one" and ultimate and not (form.move["shape"]["type"] in ["throw", "spirits"] and target == _strongest(who)) or recipe["as"] == "near" and done.size() > 1:
			continue
		_paint(recipe, who, target, pair[1])


## A blow of many hits, whose first picture is gone before the last.
static func _long(form: FormClock) -> bool:
	return float(form.move["hitWindowsMs"][-1][0]) - float(form.move["hitWindowsMs"][0][0]) > 500.0


func _gather(who: Fighter, form: FormClock, target: Fighter) -> void:
	for pair: Array in _recipes(who, form):
		if pair[0]["as"] == "one":
			_paint(pair[0], who, target, pair[1])


static func _strongest(who: Fighter) -> Fighter:
	var best: Fighter
	for foe: Fighter in who.foes:
		if is_instance_valid(foe) and foe.alive() and foe.position.distance_to(who.position) < 14.0 and (best == null or foe.most_health > best.most_health
				or foe.most_health == best.most_health and foe.health < best.health):
			best = foe
	return best


func _paint(recipe: Dictionary, who: Fighter, target: Fighter, large: float) -> void:
	var count: int = int(recipe.get("count", 1))
	if recipe.get("grows", false):
		large *= 0.55 + 0.17 * int(_rows[who][1])
	if Settings.low_detail():
		count = ceili(count * 0.6)
	var ahead: Vector3 = who.heading()
	match str(recipe["as"]):
		"one", "all":
			if recipe.has("line"):
				_impact.lines.draw(recipe["line"], who, target, _impact.now, 0.5, _tint(recipe, who), who.faint)
			for i: int in count:
				var beside: Vector3 = Vector3(cos(i * TAU / count + 0.6), 0, sin(i * TAU / count + 0.6)) * float(recipe.get("far", 0.9)) if count > 1 else Vector3.ZERO
				_at(recipe, who, target if count == 1 else target.position + beside, large, i * 0.05, i == 0)
		"near":
			var left: int = 3
			for foe: Fighter in who.foes:
				if left == 0:
					break
				if foe == target or not is_instance_valid(foe) or not foe.alive() or foe.position.distance_to(target.position) > NEIGHBOURS:
					continue
				left -= 1
				if recipe.has("line"):
					_impact.lines.draw(recipe["line"], target, foe, _impact.now, 0.55, _tint(recipe, who), who.faint, 1.3)
				if recipe.has("stand"):
					_impact.stands.fly(recipe["stand"], target.position, foe.position, float(recipe.get("size", 0.9)) * large, _impact.now, 0.24, _tint(recipe, who), 0.95 * who.faint, float(recipe.get("high", 0.5)))
				_ground(recipe, who, foe.position, large, 0.12)
		"front":
			var side: Vector3 = ahead.cross(Vector3.UP).normalized()
			for i: int in count:
				var off: float = (i - (count - 1) * 0.5) * float(recipe.get("size", 1.0)) * large * 0.8
				_at(recipe, who, who.position + ahead * float(recipe.get("far", 1.7)) * lerpf(0.7, 1.0, large) + side * off - ahead * absf(off) * 0.25, large, absf(i - (count - 1) * 0.5) * 0.03, i == count / 2)
		"lane":
			for i: int in count:
				_at(recipe, who, who.position + ahead * lerpf(1.0, float(recipe.get("far", 4.5)), float(i) / maxi(count - 1, 1)), large * (0.75 + 0.25 * i / maxi(count - 1, 1)), i * 0.045, true)
		"feet":
			_at(recipe, who, who.position, large, 0.0, true)
		"round":
			if recipe.has("stand"):
				var speed: float = 1.7 * (1.0 if count % 2 == 0 else -1.0)
				for i: int in count:
					_impact.stands.circle(recipe["stand"], who, float(recipe.get("far", 2.4)) * lerpf(0.6, 1.0, large), i * TAU / count, speed, float(recipe.get("size", 1.0)) * large,
							_impact.now, float(recipe.get("life", 3.2)) * lerpf(0.4, 1.0, large), _tint(recipe, who), 0.9 * who.faint, float(recipe.get("high", 0.0)))
			_ground(recipe, who, who.position, large, 0.0)


func _at(recipe: Dictionary, who: Fighter, at: Variant, large: float, late: float, ground: bool) -> void:
	if recipe.has("stand"):
		var size: float = float(recipe.get("size", 1.0)) * large
		# The larger, the paler, so that enemies can be seen through it.
		_impact.stands.stand(recipe["stand"], str(recipe.get("how", "rise")), at, size, _impact.now, float(recipe.get("life", 0.95)),
				_tint(recipe, who), clampf(1.12 - size * 0.14, 0.62, 0.94) * who.faint, float(recipe.get("high", 0.0)), late)
	if ground:
		_ground(recipe, who, InkStands._spot(at), large, late)


func _ground(recipe: Dictionary, who: Fighter, at: Vector3, large: float, late: float) -> void:
	if recipe.has("mark"):
		_impact.marks.trace(InkMarks.named(recipe["mark"]), at, who.heading(), float(recipe.get("wide", 1.0)) * large, _impact.now + late, _tint(recipe, who), 1.6, 0.8 * who.faint)
	if recipe.has("falls"):
		var few: float = float(recipe.get("few", 8)) * (0.55 if Settings.low_detail() else 1.0) * lerpf(0.4, 1.0, who.faint)
		_impact.rain.fall(at, maxf(float(recipe.get("wide", 0.9)) * large, 0.3), maxi(roundi(few), 1), _impact.now + late, _tint(recipe, who), who.faint, recipe["falls"])


static func _tint(recipe: Dictionary, who: Fighter) -> Color:
	return Color(str(recipe["touch"])) if recipe.has("touch") else Impact.colour_of(who)
