extends GutTest
## Many seeds: no dead ends, no missing rooms, and the same for everybody.

const SEEDS: int = 300


func _walk(run_seed: int, id: String, choose: Callable) -> Array:
	var dungeon: Dictionary = StyleData.dungeons()[id]
	var past: Array = [RunPlan.first(run_seed, dungeon)]
	while past[-1]["kind"] != "boss" and past.size() < 20:
		var doors: Array[Dictionary] = RunPlan.doors(run_seed, dungeon, past)
		if doors.is_empty():
			return past
		past.append(choose.call(doors))
	return past


func test_every_run_reaches_the_boss() -> void:
	var bad: PackedStringArray = []
	var seen: Dictionary = {}
	for id: String in StyleData.dungeons():
		var dungeon: Dictionary = StyleData.dungeons()[id]
		for run_seed: int in SEEDS:
			for side: int in 2:
				var past: Array = _walk(run_seed, id, func(doors: Array[Dictionary]) -> Dictionary: return doors[side % doors.size()])
				var kinds: Array = past.map(func(one: Dictionary) -> String: return one["kind"])
				seen[str(kinds)] = true
				if kinds[-1] != "boss" or past.size() != int(dungeon["rooms"]) + 1:
					bad.append("%s %d: %s" % [id, run_seed, kinds])
				for i: int in past.size():
					if StyleData.place(past[i]["room"]).is_empty():
						bad.append("no room " + past[i]["room"])
					if i > 0 and past[i]["room"] == past[i - 1]["room"]:
						bad.append("%s %d: twice %s" % [id, run_seed, past[i]["room"]])
	assert_eq(bad, PackedStringArray())
	assert_gt(seen.size(), 60, "runs differ")


func test_doors_always_offer_a_choice() -> void:
	var same: int = 0
	for run_seed: int in SEEDS:
		_walk(run_seed, "bamboo", func(doors: Array[Dictionary]) -> Dictionary:
			same += int(doors.size() == 2 and doors[0]["kind"] == doors[1]["kind"] and doors[0]["reward"] == doors[1]["reward"])
			return doors[0])
	assert_eq(same, 0)


func test_there_was_always_a_chance_to_rest() -> void:
	for run_seed: int in SEEDS:
		var offered: Array[bool] = [false]
		var past: Array = _walk(run_seed, "bamboo", func(doors: Array[Dictionary]) -> Dictionary:
			offered[0] = offered[0] or doors.any(func(door: Dictionary) -> bool: return door["kind"] == "rest")
			return doors[0])
		if not offered[0]:
			fail_test("seed %d: %s" % [run_seed, past])
			return
	pass_test("rest offered in every run")


func test_the_same_seed_gives_the_same_run() -> void:
	var first: Callable = func(doors: Array[Dictionary]) -> Dictionary: return doors[0]
	assert_eq(_walk(77, "bamboo", first), _walk(77, "bamboo", first))
	var dungeon: Dictionary = StyleData.dungeons()["bamboo"]
	assert_eq(RunPlan.waves(77, 3, dungeon, "horde", 2), RunPlan.waves(77, 3, dungeon, "horde", 2))


## Walks and leaps over a grid of each room: the doors and every spot must be in reach from the start.
func test_no_room_is_a_dead_end() -> void:
	StyleData.problems.clear()
	for file: String in DirAccess.get_files_at("res://data/places"):
		var id: String = file.get_basename()
		var layout: Dictionary = StyleData.place(id)
		var land: Terrain = Terrain.from_layout(layout)
		var start: Vector3 = Vector3(layout["start"][0], 0, layout["start"][1])
		assert_eq(land.landing(start, start).distance_to(start) < 0.1, true, id + ": the start is blocked")
		var goals: Array[Vector3] = []
		for one: Array in layout.get("doors", []) + layout.get("spots", []) + ([layout["goal"]] if layout.has("goal") else []):
			goals.append(Vector3(one[0], one[2] if one.size() > 2 else 0.6, one[1]))
		var reached: Array[Vector3] = [start]
		var known: Dictionary[Vector2i, bool] = {}
		var next: int = 0
		while next < reached.size():
			var from: Vector3 = reached[next]
			next += 1
			for i: int in 8:
				for far: float in [2.0, 5.5]:
					var there: Vector3 = land.landing(from, from + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 8.0), true)
					if there == Vector3.INF or land.wet(Vector2(there.x, there.z), there.y):
						continue
					var cell: Vector2i = Vector2i(roundi(there.x / 1.5), roundi(there.z / 1.5))
					if not known.has(cell):
						known[cell] = true
						reached.append(there)
		for goal: Vector3 in goals:
			var near: float = INF
			for spot: Vector3 in reached:
				near = minf(near, Vector2(spot.x - goal.x, spot.z - goal.z).length())
			assert_lt(near, 1.8, "%s: %s cannot be reached" % [id, goal])
			var stand: Vector3 = land.footing(Vector2(goal.x, goal.z), goal.y)
			assert_lt(Vector2(stand.x - goal.x, stand.z - goal.z).length(), 1.5, "%s: nobody can stand at %s" % [id, goal])
	assert_eq(StyleData.problems, PackedStringArray())
