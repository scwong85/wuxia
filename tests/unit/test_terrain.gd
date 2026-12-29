extends GutTest
## Heights, walls, water and leaps, as numbers only.

const LAYOUT: Dictionary = {
	"half": [20, 20],
	"solids": [
		{"kind": "house", "at": [5, 0], "size": [6, 4], "top": 3.0, "ridge": 4.5},
		{"kind": "branch", "at": [-6, 0], "size": [3, 3], "round": true, "top": 4.0, "base": 3.8},
		{"kind": "bridge", "at": [0, 8], "size": [2, 6], "top": 0.3},
		{"kind": "house", "at": [-6, 8], "size": [6, 2], "turn": 45, "top": 2.0},
	],
	"water": [{"at": [0, 8], "size": [40, 4]}],
}

var land: Terrain


func before_each() -> void:
	land = Terrain.from_layout(LAYOUT)


func test_roofs_rise_to_the_ridge() -> void:
	assert_almost_eq(land.surface(Vector2(5, 1.99)), 3.0, 0.05)
	assert_almost_eq(land.surface(Vector2(5, 0)), 4.5, 0.01)
	assert_eq(land.surface(Vector2(5, 0), 0.0), 0.0, "from below a roof is no floor")
	assert_eq(land.surface(Vector2(12, 0)), 0.0)


func test_walls_push_out_but_one_walks_under_branches() -> void:
	assert_almost_eq(land.push_out(Vector2(5, 1.8), 0.0, 0.4).y, 2.4, 0.01)
	assert_eq(land.push_out(Vector2(-6, 0), 0.0, 0.4), Vector2(-6, 0))
	assert_eq(land.push_out(Vector2(5, 1), 4.0, 0.4), Vector2(5, 1), "on top nothing pushes")
	assert_eq(land.push_out(Vector2(50, 0), 0.0, 0.4), Vector2(20, 0))
	var out: Vector2 = land.push_out(Vector2(-6, 8), 0.0, 0.4)
	assert_false(Terrain.covers(land.solids[3], out, 0.39), "turned houses too")


func test_water_and_bridge() -> void:
	assert_true(land.wet(Vector2(6, 8), 0.0))
	assert_false(land.wet(Vector2(0, 8), 0.3), "on the bridge")
	assert_false(land.wet(Vector2(6, 8), 3.0), "above it")
	assert_gt(absf(land.push_out(Vector2(6, 9), 0.0, 0.4).y - 8.0), 2.0)


func test_walls_to_run_up() -> void:
	var found: Dictionary = land.wall(Vector2(5, 2.45), 0.0, Vector2(0, -1), 0.4)
	assert_almost_eq((found["out"] as Vector2).y, 1.0, 0.01)
	assert_true(land.wall(Vector2(5, 2.45), 0.0, Vector2(0, 1), 0.4).is_empty(), "not when running away from it")


func test_a_ray_finds_the_roof_before_the_ground() -> void:
	var hit: Vector3 = land.ray(Vector3(5, 14, 9), Vector3(0, -14, -10.0).normalized())
	assert_gt(hit.y, 2.9)
	hit = land.ray(Vector3(12, 14, 10), Vector3(0, -14, -10.0).normalized())
	assert_almost_eq(hit.y, 0.0, 0.01)


func test_the_way_is_clear_or_not() -> void:
	assert_false(land.clear(Vector2(5, 6), Vector2(5, -6), 0.0))
	assert_true(land.clear(Vector2(12, 4), Vector2(12, -6), 0.0))
	assert_true(land.clear(Vector2(0, 4), Vector2(0, 12), 0.0), "over the bridge")
	assert_false(land.clear(Vector2(8, 4), Vector2(8, 12), 0.0), "not through the water")


func test_an_abyss_has_ground_only_on_its_floors() -> void:
	var cliff: Terrain = Terrain.from_layout({"half": [30, 30], "abyss": true, "floors": [{"at": [0, 0], "size": [10, 10]}], "solids": []})
	assert_eq(cliff.surface(Vector2(4, 4)), 0.0)
	assert_eq(cliff.surface(Vector2(9, 0)), Terrain.NOTHING)


func test_leaps() -> void:
	var up: Leap = Leap.between(Vector3.ZERO, Vector3(6, 3, 0))
	var top: float = 0.0
	while not up.over():
		top = maxf(top, up.advance(0.02).y)
	assert_gt(top, 3.5)
	assert_eq(up.at(9.0), Vector3(6, 3, 0))
	assert_lt(Leap.between(Vector3.ZERO, Vector3(2, 0, 0)).seconds, up.seconds)
	var down: Leap = Leap.fall(Vector3(0, 4, 0), 0.0)
	assert_lt(down.at(down.seconds * 0.5).y, 4.0)


## Every river and pond: a step from dry ground, in any direction and as far as a dash goes in one frame, never ends in the
## water nor beyond it. Bridges carry from bank to bank.
func test_water_is_a_border_everywhere() -> void:
	var found: int = 0
	for file: String in DirAccess.get_files_at("res://data/places"):
		var layout: Dictionary = StyleData.place(file.get_basename())
		if layout.get("water", []).is_empty():
			continue
		found += 1
		var place: Terrain = Terrain.from_layout(layout)
		var wrong: PackedVector2Array = []
		for x: int in range(-int(place.half.x), int(place.half.x) + 1):
			for z: int in range(-int(place.half.y), int(place.half.y) + 1):
				var from: Vector2 = Vector2(x, z)
				var top: float = place.surface(from)
				if place.over_water(from, top) or not place.over_water(from, 0.0, 2.6):  # far from any
					continue
				for i: int in 12:
					var at: Vector2 = from
					var y: float = top
					for step: int in 10:
						at = place.ashore(at, at + Vector2.RIGHT.rotated(TAU * i / 12.0) * 0.25, y)
						y = place.surface(at, y)
						if place.over_water(at, y):
							wrong.append(at)
							break
		assert_eq(wrong.size(), 0, "%s: %s" % [file, wrong.slice(0, 4)])
		for bridge: Dictionary in layout["solids"].filter(func(one: Dictionary) -> bool: return one["kind"] == "bridge"):
			var middle: Vector2 = Terrain.pair(bridge["at"])
			var along: Vector2 = Vector2.UP.rotated(-deg_to_rad(float(bridge.get("turn", 0.0))))
			for way: Vector2 in [along, -along] as Array[Vector2]:
				var at: Vector2 = middle
				for step: int in 60:
					at = place.ashore(at, at + way * 0.1, place.surface(at, 0.4))
				assert_gt(at.distance_to(middle), 5.0, "%s: over the bridge" % file)
	assert_gt(found, 7)


## Rooms with a thin wall, a high house and a roof on posts.
const WALLS: Dictionary = {
	"half": [40, 40],
	"solids": [
		{"kind": "wall", "at": [0, 0], "size": [12, 0.4], "top": 1.5},
		{"kind": "panel", "at": [20, 0], "size": [12, 0.4], "top": 2.7},
		{"kind": "canopy", "at": [20, 0], "size": [12, 10], "top": 3.4, "ridge": 4.6, "base": 3.1},
		{"kind": "house", "at": [-20, 0], "size": [10, 6], "top": 3.0, "ridge": 4.5},
		{"kind": "column", "at": [0, 20], "size": [0.5, 0.5], "top": 3.0, "round": true},
	],
}


## The arc never passes through a wall.
func _is_free(there: Terrain, from: Vector3, to: Vector3) -> bool:
	var way: Leap = there.bound(from, to)
	for i: int in range(1, 40):
		var at: Vector3 = way.at(way.seconds * i / 40.0)
		for solid: Dictionary in there.solids:
			var p: Vector2 = Vector2(at.x, at.z)
			if Terrain.covers(solid, p) and at.y < Terrain.top_of(solid, p) - 0.6 and at.y + 1.0 > float(solid["base"]) and not Terrain.covers(solid, Vector2(to.x, to.z)):
				return false
	return true


func test_a_leap_goes_over_a_wall_and_not_through_it() -> void:
	var there: Terrain = Terrain.from_layout(WALLS)
	var over: Vector3 = there.landing(Vector3(0, 0, 3), Vector3(0, 0, -4))
	assert_almost_eq(over.z, -4.0, 0.01, "a garden wall is leapt over")
	assert_gt(there.bound(Vector3(0, 0, 3), over).at(0.0).y + there.bound(Vector3(0, 0, 3), over).high, 1.5)
	for x: float in [0.0, 20.0, -20.0]:
		for z: float in [0.6, 1.5, 3.2, 5.0]:
			for far: float in [2.0, 4.0, 6.0, 8.5]:
				var from: Vector3 = Vector3(x, 0, z)
				if there.push_out(Vector2(x, z), 0.0, 0.3) != Vector2(x, z):
					continue
				var to: Vector3 = there.landing(from, from + Vector3(0, 0, -far), true)
				assert_true(_is_free(there, from, to), "from %s to %s" % [from, to])
				if x == 20.0:
					assert_gt(to.z, 0.0, "under a roof nobody gets past the wall: %s to %s" % [from, to])
					assert_lt(to.y, 2.0, "nor up through the roof")


func test_no_blow_through_a_wall() -> void:
	var there: Terrain = Terrain.from_layout(WALLS)
	assert_true(there.parts(Vector3(0, 0, 1), Vector3(0, 0, -1)))
	assert_false(there.parts(Vector3(0, 0, 1), Vector3(3, 0, 1)))
	assert_false(there.parts(Vector3(0, 1.5, 0), Vector3(0, 1.5, -1)), "from the top of it")
	assert_false(there.parts(Vector3(-1, 0, 20), Vector3(1, 0, 20)), "a post is in nobody's way")
	assert_false(there.parts(Vector3(20, 0, 1), Vector3(24, 0, 1)), "nor is a roof")
