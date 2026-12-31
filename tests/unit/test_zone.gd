extends GutTest
## Large stretches of land that a seed fills in, see Zone.

const SEEDS: int = 12


func test_the_data_is_sound() -> void:
	StyleData.problems.clear()
	assert_eq(DataCheck.zones("f", StyleData.zones()), PackedStringArray())
	var wrong: Dictionary = StyleData.zones().duplicate(true)
	wrong["zones"]["shallows"]["pool"].append("moon")
	wrong["zones"]["shallows"]["groups"]["usual"][0]["foes"] = {"moonman": 2.0}
	wrong["pieces"]["shrine"]["act"]["kind"] = "sleep"
	assert_eq(DataCheck.zones("f", wrong).size(), 3)


func test_a_seed_always_makes_the_same() -> void:
	assert_eq(JSON.stringify(Zone.new().make("shallows", 5)), JSON.stringify(Zone.new().make("shallows", 5)))
	assert_ne(JSON.stringify(Zone.new().make("shallows", 5)), JSON.stringify(Zone.new().make("shallows", 6)))


func test_there_are_enough_enemies_and_all_can_be_reached() -> void:
	_look_over("shallows", 118, 145, 4)


func test_the_old_road_too() -> void:
	_look_over("oldroad", 88, 118, 3)


func test_the_white_reeds() -> void:
	_look_over("reeds", 118, 150, 4)
	for zone_seed: int in 4:
		var layout: Dictionary = Zone.new().make("reeds", zone_seed)
		var kinds: Array = layout["spots"].map(func(spot: Dictionary) -> String: return spot["piece"])
		for one: String in StyleData.zones()["zones"]["reeds"]["always"]:
			assert_true(kinds.has(one), "%s, seed %d" % [one, zone_seed])
		var grown: PackedVector2Array = layout["plants"][-1]["spots"]
		assert_between(grown.size(), 9000, 16000)
		for road: Dictionary in StyleData.zones()["zones"]["reeds"]["roads"]:
			for i: int in range(0, grown.size(), 23):
				for j: int in road["points"].size() - 1:
					if Geometry2D.get_closest_point_to_segment(grown[i], Terrain.pair(road["points"][j]), Terrain.pair(road["points"][j + 1])).distance_to(grown[i]) < 1.0:
						fail_test("reeds on a road at %s, seed %d" % [grown[i], zone_seed])


## Terraces, a palisade with one gate and one hole, and a cliff of three ledges beside it.
func test_the_old_camp_valley() -> void:
	for zone_seed: int in SEEDS:
		var layout: Dictionary = Zone.new().make("oldcamp", zone_seed)
		assert_eq(DataCheck.place("seed %d" % zone_seed, layout), PackedStringArray())
		var foes: int = 0
		for band: Dictionary in layout["bands"]:
			for kind: String in band["foes"]:
				foes += int(band["foes"][kind]) * int(not World.is_extra(band))
		assert_between(foes, 100, 135, "seed %d" % zone_seed)
		var land: Terrain = Terrain.from_layout(layout)
		var reached: Dictionary[Vector2i, float] = _climb(land, Vector2i(Terrain.pair(layout["start"])))
		for band: Dictionary in layout["bands"]:
			if not band.get("high", false) and not band["foes"].has("vet_bow") or band.has("round"):
				_is_reached(reached, Terrain.pair(band["at"]), "%d %s" % [zone_seed, band["foes"]])
			for point: Array in band.get("round", []):
				_is_reached(reached, Terrain.pair(point), "%d on a round" % zone_seed)
		for spot: Dictionary in layout["spots"]:
			_is_reached(reached, Terrain.pair(spot["act"].get("at", spot["at"])), "%d %s" % [zone_seed, spot["piece"]])
		for mark: Dictionary in layout["marks"]:
			_is_reached(reached, Terrain.pair(mark["at"]), mark["name"])
		assert_almost_eq(land.relief(Vector2(0, -64)), 4.05, 0.01)


func test_nobody_leaps_over_the_palisade_from_the_road() -> void:
	var land: Terrain = Terrain.from_layout(Zone.new().make("oldcamp", 1))
	var over: int = 0
	for x: float in range(-62, 63, 2):
		if absf(x) < 8.0:
			continue
		for turn: float in [-0.6, 0.0, 0.6]:
			var from: Vector3 = Vector3(x, 0, 36.6)
			var to: Vector3 = land.landing(from, from + Vector3(sin(turn), 0, -cos(turn)) * 9.0, true)
			over += int(to != Vector3.INF and to.z < 33.0)
	assert_eq(over, 0)
	var ledge: Vector3 = Vector3(-67.0, 7.2, -58)
	assert_eq(land.surface(Vector2(-67, -58), 9.0), 7.2)
	var in_camp: Vector3 = land.landing(ledge, ledge + Vector3(8, 0, 0), true)
	assert_almost_eq(in_camp.y, 4.05, 0.01, "from the highest ledge one gets in")


func _is_reached(reached: Dictionary[Vector2i, float], there: Vector2, what: String) -> void:
	var near: bool = false
	for x: int in range(-3, 4):
		for y: int in range(-3, 4):
			near = near or reached.has(Vector2i(there.round()) + Vector2i(x, y))
	assert_true(near, "no way to %s at %s" % [what, there])


func _climb(land: Terrain, from: Vector2i) -> Dictionary[Vector2i, float]:
	var reached: Dictionary[Vector2i, float] = {from: 0.0}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var here: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var there: Vector2i = here + way
			if reached.has(there) or absf(there.x) >= land.half.x or absf(there.y) >= land.half.y:
				continue
			var y: float = reached[here]
			for i: int in 5:  # step by step
				var p: Vector2 = Vector2(here).lerp(Vector2(there), 0.2 * (i + 1))
				if land.push_out(p, y, 0.35) != p:
					y = INF
					break
				y = land.surface(p, y)
			if y < INF:
				reached[there] = y
				next.append(there)
	return reached


func test_only_the_bridge_leads_across_the_river() -> void:
	for zone_seed: int in SEEDS:
		var layout: Dictionary = Zone.new().make("oldroad", zone_seed)
		assert_true(_open_all(layout), "beating the robbers lays a bridge")
		layout["solids"].pop_back()
		var land: Terrain = Terrain.from_layout(layout)
		var river: Dictionary = land.waters[0]
		var near: float = river["at"].x - river["half"].x
		var far: float = river["at"].x + river["half"].x
		var tried: int = 0
		for y: float in range(-54, 44, 2):
			for x: float in [near - 0.6, near - 2.5]:
				for height: float in [0.0, 3.0, 6.0]:  # from the ground, a rock and a tower
					for turn: float in [-0.9, -0.4, 0.0, 0.4, 0.9]:
						var to: Vector3 = land.landing(Vector3(x, height, y), Vector3(x, height, y) + Vector3(cos(turn), 0, sin(turn)) * 9.0, true)
						tried += 1
						if to != Vector3.INF and (to.x > far - 1.0 or land.over_water(Fighter.flat(to), to.y)):
							fail_test("seed %d: a leap from (%.1f, %.1f) at %s gets to %s" % [zone_seed, x, y, height, to])
							return
		assert_gt(tried, 1000)
		assert_false(_walk(land, Vector2i(Terrain.pair(layout["start"]))).keys().any(func(p: Vector2i) -> bool: return p.x > far))


## As if everybody who keeps a way shut was beaten.
func _open_all(layout: Dictionary) -> bool:
	for spot: Dictionary in layout["spots"]:
		if spot.has("opens"):
			assert_false(spot["bands"].is_empty())
			layout["solids"].append(spot["opens"])
	return layout["solids"][-1]["kind"] == "bridge"


func _look_over(id: String, least: int, most: int, great: int) -> void:
	for zone_seed: int in SEEDS:
		var layout: Dictionary = Zone.new().make(id, zone_seed)
		assert_eq(DataCheck.place("seed %d" % zone_seed, layout), PackedStringArray())
		var foes: int = 0
		for band: Dictionary in layout["bands"]:
			for kind: String in band["foes"]:
				foes += int(band["foes"][kind]) * int(not World.is_extra(band))
		assert_between(foes, least, most, "seed %d" % zone_seed)
		assert_eq(layout["bands"].filter(func(band: Dictionary) -> bool: return band.has("trait")).size(), great, "strong groups, seed %d" % zone_seed)
		var kinds: Array = layout["spots"].map(func(spot: Dictionary) -> String: return spot["piece"])
		assert_gt(kinds.count("high"), 2, "chests on rocks, seed %d" % zone_seed)
		assert_gt(kinds.count("stele"), 2, "steles, seed %d" % zone_seed)
		assert_gt(kinds.count("trap") + kinds.count("thief"), 2, "surprises, seed %d" % zone_seed)
		_open_all(layout)
		var land: Terrain = Terrain.from_layout(layout)
		var reached: Dictionary[Vector2i, bool] = _walk(land, Vector2i(Terrain.pair(layout["start"])))
		var goals: Array = layout["bands"].map(func(band: Dictionary) -> Array: return [band["at"], str(band["foes"])])
		goals.append_array(layout["marks"].map(func(mark: Dictionary) -> Array: return [mark["at"], mark["name"]]))
		goals.append_array(layout["spots"].filter(func(spot: Dictionary) -> bool: return not spot["act"].is_empty()).map(func(spot: Dictionary) -> Array: return [spot["act"]["at"], spot["piece"]]))
		for goal: Array in goals:
			var at: Vector2i = Vector2i(Terrain.pair(goal[0]).round())
			var near: bool = false
			for x: int in range(-4, 5):
				for y: int in range(-4, 5):
					near = near or reached.has(at + Vector2i(x, y))
			assert_true(near, "seed %d: no way to %s at %s" % [zone_seed, goal[1], at])


## Everywhere that somebody gets to on foot, metre by metre.
func _walk(land: Terrain, from: Vector2i) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {from: true}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var here: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var there: Vector2i = here + way
			if not reached.has(there) and absf(there.x) < land.half.x and absf(there.y) < land.half.y and land.push_out(Vector2(there), 0.0, 0.35) == Vector2(there):
				reached[there] = true
				next.append(there)
	return reached


func test_looking_nearby_finds_the_same_as_looking_everywhere() -> void:
	var land: Terrain = Terrain.from_layout(Zone.new().make("shallows", 3))
	assert_gt(land.solids.size(), Terrain.MANY)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	for i: int in 400:
		var p: Vector2 = Vector2(rng.randf_range(-118, 118), rng.randf_range(-88, 88))
		var best: float = 0.0
		for solid: Dictionary in land.solids:
			if Terrain.covers(solid, p, 1.5):
				assert_true(land.near(p).has(solid))
			if Terrain.covers(solid, p):
				best = maxf(best, Terrain.top_of(solid, p))
		assert_eq(land.surface(p), best)


func test_each_stone_lies_in_one_chest() -> void:
	for id: String in ["oldroad", "terraces", "claypits"]:
		for zone_seed: int in [1, 7, 23]:
			var holding: Array = Zone.new().make(id, zone_seed)["spots"].filter(func(spot: Dictionary) -> bool: return spot["act"].get("gives", []).any(func(one: String) -> bool: return one.begins_with("stone:")))
			assert_eq(holding.size(), 1, "%s, seed %d" % [id, zone_seed])
	assert_false(Zone.piece("high")["act"]["gives"].any(func(one: String) -> bool: return one.begins_with("stone:")), "the piece itself stays as it is")
