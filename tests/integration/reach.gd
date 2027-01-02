extends GutTest
## Can one walk or leap to everybody, and to every way out? What test_reach_1 to 6 have in common: it takes long, so they share the lands.


## Every sixth land, beginning with this one.
func _everybody_can_be_reached(first: int) -> void:
	var all: Array = StyleData.world()["areas"].keys()
	for number: int in range(first, all.size(), 6):
		var id: String = all[number]
		var land: Terrain = Terrain.from_layout(StyleData.place(World.area(id)["place"]))
		for spot: Dictionary in StyleData.place(World.area(id)["place"]).get("spots", []) if World.is_zone(id) else []:
			if spot.has("opens"):
				land.add(spot["opens"])  # as if whoever keeps that way shut was beaten
		for one: Dictionary in StyleData.zones()["zones"][World.area(id)["zone"]]["fixed"] if World.is_zone(id) else []:
			var play: Dictionary = Zone.piece(one["piece"]).get("play", {})
			if play.has("gap"):  # as if the planks were laid
				var bridge: Dictionary = play["gap"]["solid"].duplicate()
				bridge["at"] = [bridge["at"][0] + one["at"][0], bridge["at"][1] + one["at"][1]]
				land.add(bridge)
		for one: Dictionary in StyleData.place(World.area(id)["place"]).get("crossings", []):  # as if an old stalk had fallen over every gully
			land.add(Stalks.floor_of(one, one["stalks"][1]))
			land.sort_again()
		land.canes.clear()  # and everybody cut their way
		var spots: Array = World.area(id)["exits"].map(func(one: Dictionary) -> Array: return one["at"])
		spots.append_array(World.area(id).get("gates", []).map(func(one: Dictionary) -> Array: return one["at"]))
		for who: String in StyleData.world()["people"]:
			if World.person(who)["area"] == id and not World.person(who).get("high", false):  # up on a bookcase, spoken to from below
				spots.append(World.person(who)["at"])
		for other: String in StyleData.world()["areas"]:
			if World.area(other)["exits"].any(func(one: Dictionary) -> bool: return one["to"] == id):
				var at: Vector2 = World.arrival({"area": id, "from": other})
				spots.append([at.x, at.y])
		var start: Array = StyleData.place(World.area(id)["place"])["start"]
		var reached: Array[Vector3] = [land.footing(Terrain.pair(start), land.low)]
		var known: Dictionary[Vector2i, bool] = {}
		var next: int = 0
		var wanted: Array = spots.map(func(spot: Array) -> Vector3: return land.footing(Terrain.pair(spot), land.low))
		while next < reached.size() and not wanted.is_empty():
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
						for one: Vector3 in wanted:
							if one.distance_to(there) < 4.0 and _walks(land, there, one):
								reached.append(one)
						wanted = wanted.filter(func(one: Vector3) -> bool: return one.distance_to(there) >= 1.8 and not reached.has(one))
		for spot: Array in spots:
			var stand: Vector3 = land.footing(Terrain.pair(spot), land.low)
			assert_lt(Vector2(stand.x - spot[0], stand.z - spot[1]).length(), 0.8, "%s: nobody can stand at %s" % [id, spot])
			assert_true(reached.any(func(one: Vector3) -> bool: return one.distance_to(stand) < 1.8), "%s: %s cannot be reached on ground %d, %.1f m away at best" % [id, spot, World.grounds.get(id, -1), reached.map(func(one: Vector3) -> float: return one.distance_to(stand)).min()])


## On foot and straight ahead. The long steps above are leaps, and whoever leaps at somebody under a canopy comes down on top of it.
func _walks(land: Terrain, from: Vector3, to: Vector3) -> bool:
	var steps: int = ceili(from.distance_to(to) / 0.2)
	var high: float = from.y
	for i: int in range(1, steps + 1):
		var p: Vector2 = Fighter.flat(from.lerp(to, float(i) / steps))
		var ground: float = land.surface(p, high + Terrain.STEP)
		if ground < high - Terrain.STEP or land.wet(p, ground) or land.push_out(p, ground, 0.35) != p:
			return false
		high = ground
	return absf(high - to.y) < 0.1
