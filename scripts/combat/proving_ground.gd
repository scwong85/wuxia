class_name ProvingGround
extends Node3D
## Performs every form of a style with a 内功 on a row of targets and measures it. Used by tests/integration/test_balance.gd
## and by tools/balance.gd, which writes the whole table.

const STEP: float = 1.0 / 60.0
const PLACES: Array[Vector3] = [Vector3(0, 0, 1.5), Vector3(-1.1, 0, 1.7), Vector3(1.1, 0, 1.7)]

var hero: Fighter
var targets: Array[Dummy] = []
var missiles: Missiles = Missiles.new()
var now: float = 0.0


func _ready() -> void:
	hero = Fighter.new("Hero", ["tingyu", "hanyue"], "Sword", 200.0, 16)
	hero.kit = Kit.new()
	add_child(hero)
	add_child(missiles)
	hero.struck.connect(func(who: Fighter, window: Dictionary) -> void: missiles.handle(who, window, who.foes))
	for i: int in PLACES.size():
		var target: Dummy = Dummy.new("Bandit", "dummy_sabre", "", PLACES[i])
		add_child(target)
		targets.append(target)
		hero.foes.append(target)


## {damage, posture, seconds} of one move, starting with fresh targets. Damage to the second and third target counts less.
func measure(style: String, inner: String, tier: int, move: String, picks: Array[int] = []) -> Dictionary:
	var build: Build = Build.new()
	build.inner = inner
	build.inner_tier = tier
	build.style_tiers[style] = tier
	if not picks.is_empty():
		build.ways[style] = picks
	hero.learn(build)
	hero.arm(0, style)
	hero.slot = 0
	hero.position = Vector3.ZERO
	hero.push = Vector3.ZERO
	hero.clock = FightClock.new()
	missiles.clear()
	hero.way_art.clear()
	hero.stone_art.clear()
	hero.forget_signs()
	for target: Dummy in targets:
		target.most_health = 100000.0
		target.rise()
		target.posture = Posture.new(100000.0)
		target.chill = 0.0
		target.venom = 0.0
		target.clock = FightClock.new()
	# A form that waits for a blow is worth what it answers with.
	var answer: Dictionary = StyleData.find_move(move).get("answer", {})
	if not answer.is_empty() and float(StyleData.find_move(move)["damage"]) < 0.5:
		move = answer["move"]
	hero.start(move, Vector3(0, 0, 1), minf(float(StyleData.find_move(move)["dash"]["metres"]), 0.6))
	var busy: float = 0.0
	for i: int in 420:
		now += STEP
		hero.advance(STEP, now, Vector3.UP)
		missiles.tick(STEP, now, Vector3.UP)
		for target: Dummy in targets:
			target.advance(STEP, now, Vector3.UP)
		if hero.busy() or hero.way_art.going():
			busy = (i + 1) * STEP
		elif i * STEP > busy + 0.9:
			break
	var sum: Dictionary = {"damage": 0.0, "posture": 0.0, "seconds": busy}
	for i: int in targets.size():
		var worth: float = 1.0 if i == 0 else 0.35
		sum["damage"] += (targets[i].most_health - targets[i].health) * worth
		sum["posture"] += targets[i].posture.value * worth
	return sum


## One row for each move that this tier of a style uses.
func table(styles: PackedStringArray, inners: PackedStringArray, tier: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for style: String in styles:
		var data: Dictionary = StyleData.load_style(style)
		for inner: String in inners:
			for id: String in used(data, tier):
				var row: Dictionary = measure(style, inner, tier, id)
				row.merge({"style": style, "inner": inner, "move": id, "part": Kit.part(data, id), "rate": row["damage"] / maxf(row["seconds"], 0.1)})
				rows.append(row)
	return rows


static func used(style: Dictionary, tier: int) -> Array:
	var ids: Array = Kit.chain(style, tier).duplicate()
	for when: String in Kit.WHENS:
		ids.append_array(Kit.strong(style, tier, when).filter(func(id: String) -> bool: return not id in ids))
	return ids + [Kit.ultimate(style, tier)]


## Prints the table; the options are described in tools/balance.gd.
func report() -> void:
	var options: Dictionary[String, String] = StartOptions.all()
	var inners: PackedStringArray = [""]
	inners.append_array(PackedStringArray(StyleData.inners().keys()))
	var styles: PackedStringArray = [options["style"]] if options.has("style") else StyleData.player_styles()
	var rows: Array[Dictionary] = table(styles, inners, int(options.get("tier", "0")))
	var sums: Dictionary[String, Array] = {}
	if not options.has("short"):
		print("form                 内功      damage  posture  seconds  damage/s")
	for row: Dictionary in rows:
		if not options.has("short"):
			print("%-20s %-8s %7.0f %8.0f %8.2f %9.0f" % [row["move"], row["inner"], row["damage"], row["posture"], row["seconds"], row["rate"]])
		sums.get_or_add("%-10s %-8s" % [row["style"], row["inner"]], []).append(row)
	print("\nstyle      内功      damage/s  posture/s, all forms together")
	for key: String in sums:
		var damage: float = 0.0
		var posture: float = 0.0
		var seconds: float = 0.0
		for row: Dictionary in sums[key]:
			damage += row["damage"]
			posture += row["posture"]
			seconds += row["seconds"]
		print("%s %8.0f %10.0f" % [key, damage / seconds, posture / seconds])
	print("\nExtreme:\n", "\n".join(extremes(rows)))


## Forms that do far more or less than others of the same price. "might" is left out: it lifts or lowers a whole style, by
## what real fights show (tools/heroes.py styles), and says nothing about one form.
static func extremes(rows: Array[Dictionary], most: float = 3.3, least: float = 0.3) -> PackedStringArray:
	var kinds: Dictionary[String, Array] = {}
	for row: Dictionary in rows:
		if HeroRecord.wanders(row["inner"]):  # they add little to a single form, and would lower what counts as usual
			continue
		kinds.get_or_add(_kind(row), []).append(row["rate"] / StyleData.might(row["style"]))
	for kind: String in kinds:
		kinds[kind].sort()
	var found: PackedStringArray = []
	for row: Dictionary in rows:
		var usual: float = kinds[_kind(row)][kinds[_kind(row)].size() / 2]
		var share: float = row["rate"] / StyleData.might(row["style"]) / maxf(usual, 0.01)
		if share > most or share < least:
			found.append("%s with %s: %.1f times the usual %s" % [row["move"], row["inner"] if row["inner"] != "" else "no 内功", share, _kind(row)])
	return found


static func _kind(row: Dictionary) -> String:
	return row["part"]
