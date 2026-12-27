class_name Breaking
extends Stage
## A test ground for what can be cut and broken. place=bamboo_grove is the layout, stalks=1000 plants that many more.
## With auto=1 the hero walks through it and strikes without a pause; cut=0 leaves everything whole, for comparison, and
## storm=20 breaks that many things at once each second. It prints ARENA_RESULT with the times.

var _whole: bool = false
var _storm: int = 0
var _since: float = 0.0
var _cost: FrameStats = FrameStats.new(100000)  ## ms of each frame spent on blows against things and on their pieces
var _most: int = 0
var _strikes: float = 0.0


func _furnish() -> void:
	var options: Dictionary[String, String] = StartOptions.all()
	var layout: Dictionary = StyleData.place(options.get("place", "bamboo_grove")).duplicate(true)
	var more: float = float(options.get("stalks", "0"))
	if more > 0.0:
		layout["plants"] = layout["plants"].filter(func(one: Dictionary) -> bool: return one["kind"] != "Bamboo")
		layout["plants"].append({"kind": "Bamboo", "at": [0.0, 0.0], "size": [layout["half"][0] * 2.0, layout["half"][1] * 2.0], "count": more})
	_whole = options.get("cut", "1") == "0"
	_storm = int(options.get("storm", "0"))
	set_place(layout)
	hero.position = start_place()


func _begin_play(_options: Dictionary[String, String]) -> void:
	hud.announce("竹海", "Strike the bamboo, the jars and the crates.")


func _sweep(from: Fighter, window: Dictionary) -> void:
	if not _whole:
		super(from, window)


func _process(delta: float) -> void:
	if ready_to_play and auto_play:
		_mow(delta)
	if ready_to_play:
		_since += delta
		if _storm > 0 and _since > 1.0:
			_since = 0.0
			var here: Breakables = things()
			for i: int in here._things.size():
				if int(here._things[i]["left"]) > 0 and i % 7 == randi() % 7:
					here.strike(i, hero, Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), true)
					_storm -= 1
				if _storm <= 0:
					break
			_storm = int(StartOptions.all().get("storm", "0"))
	super(delta)
	if ready_to_play:
		_cost.add(things().cost / 1000.0)
		things().cost = 0
		_most = maxi(_most, things().debris.count())


## Up and down the grove, striking all the time.
func _mow(delta: float) -> void:
	_strikes -= delta
	var half: Vector2 = Fighter.land.half - Vector2(2, 2)
	var row: float = fposmod(now * 0.12, 2.0)
	var goal: Vector3 = Vector3(sin(now * 0.7) * half.x, 0, lerpf(half.y, -half.y, row if row < 1.0 else 2.0 - row))
	hero.wish = (goal - hero.position).limit_length(1.0)
	hero.aim = hero.wish
	if _strikes <= 0.0:
		_strikes = 0.12
		hero.press("strong" if hero.kit.wait(hero.style(), "strong") <= 0.0 else "light", now)


func _result() -> Dictionary:
	return {"stalks": things()._things.size(), "broke": things().broken, "mostPieces": _most, "piecesMs": snappedf(_cost.average(), 0.001), "piecesWorstMs": snappedf(_cost.worst(), 0.01),
		"p50": snappedf(stats.percentile(0.5), 0.1), "p95": snappedf(stats.percentile(0.95), 0.1), "p99": snappedf(stats.percentile(0.99), 0.1)}


func fill_menu(to: FightHud, rows: Node) -> void:
	to.button(rows, "Training ground", func() -> void: Main.open("arena"))
