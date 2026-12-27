extends GutTest
## Bamboo, jars and crates: what a blow breaks, how the pieces come to rest, and that they do not pile up.

const STEP: float = 1.0 / 60.0

var place: Place
var hero: Fighter
var things: Breakables
var told: Array[String] = []


func before_each() -> void:
	place = Place.new({"half": [20, 20], "solids": [{"kind": "deck", "at": [0.0, 6.0], "size": [8.0, 4.0], "top": 1.0}], "props": [
		{"kind": "Bamboo", "at": [0.0, 1.5]}, {"kind": "Bamboo", "at": [0.0, -8.0]}, {"kind": "Jar", "at": [6.0, 0.0]}, {"kind": "Crate", "at": [-6.0, 0.0]}, {"kind": "StoneLamp", "at": [12.0, 0.0]}]})
	add_child_autofree(place)
	things = place.things
	Fighter.land = place.terrain
	hero = Fighter.new("Hero", ["tingyu", "hanyue"], "Sword", 200.0, 16)
	add_child_autofree(hero)
	told.clear()
	Events.thing_struck.connect(_hear)


func after_each() -> void:
	Events.thing_struck.disconnect(_hear)
	Fighter.land = Terrain.new()


func _hear(kind: String, _at: Vector3, _way: Vector3, _from: Fighter, broke: bool) -> void:
	told.append(kind + ("!" if broke else ""))


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		things.tick(STEP, [])


func _blow(heavy: bool = false) -> Dictionary:
	return {"move": {"shape": {"type": "arc", "radius": 2.0, "degrees": 120.0}, "heavy": heavy}}


func test_the_data_is_sound() -> void:
	assert_eq(things.whole(), 5)
	assert_eq(StyleData.problems, PackedStringArray())
	assert_eq(DataCheck.breakables("f", {"Moon": {"how": "melt", "reach": 1.0, "dust": "x", "sound": "x"}}).size(), 4)


func test_a_blow_cuts_what_it_reaches_and_no_more() -> void:
	things.sweep(hero, _blow())
	_run(0.1)
	assert_eq(told, ["Bamboo!"])
	assert_eq(things.whole(), 4)
	things.sweep(hero, _blow())
	_run(0.1)
	assert_eq(told.size(), 1, "only once")


func test_a_stalk_falls_away_from_the_blow_and_lies_on_what_is_there() -> void:
	things.sweep(hero, _blow())
	_run(0.05)
	var top: Debris.Piece = things._pools["Bamboo"][0].pieces[0]
	assert_true(top.moving)
	_run(5.0)
	assert_false(top.moving, "at rest")
	var way: Vector3 = top.turn * Vector3.UP
	assert_gt(way.z, 0.5, "away from the hero")
	var over_deck: float = top.at.y + way.y * top.long * 0.55
	assert_gt(over_deck, 0.9, "on the deck, not in it")


func test_shards_come_to_rest_on_the_ground_and_go() -> void:
	hero.position = Vector3(6, 0, -1.2)
	things.sweep(hero, _blow())
	_run(4.0)
	assert_eq(told, ["Jar!"])
	assert_gt(things.debris.count(), 4)
	assert_eq(things.debris.moving(), 0)
	for pool: Debris.Pool in things.debris.pools:
		for piece: Debris.Piece in pool.pieces:
			assert_almost_eq(piece.at.y, piece.low, 0.02)
	things.debris.kick(hero.position + Vector3(0, 0, 1.2), 3.0, Vector3.BACK)
	assert_gt(things.debris.moving(), 0, "and can be kicked about")
	_run(10.0)
	assert_eq(things.debris.count(), 0)


func test_stone_takes_three_blows_or_a_heavy_one() -> void:
	hero.position = Vector3(12, 0, -1.2)
	for i: int in 3:
		things.sweep(hero, _blow())
		_run(0.05)
	assert_eq(told, ["StoneLamp", "StoneLamp", "StoneLamp!"])


func test_missiles_cut_on_their_way() -> void:
	things.pierce(Vector3(0, 1.1, -8), Vector3.FORWARD, hero)
	_run(0.1)
	assert_eq(told, ["Bamboo!"])


func test_a_whole_forest_does_not_pile_up() -> void:
	var many: Array = []
	for i: int in 300:
		many.append({"kind": "Bamboo", "at": [float(i % 20) * 0.5 - 5.0, float(i / 20) * 0.5 - 4.0]})
	var forest: Place = Place.new({"half": [20, 20], "props": many})
	add_child_autofree(forest)
	forest.things.sweep(hero, {"move": {"shape": {"type": "circle", "radius": 30.0}, "heavy": true}})
	forest.things.tick(STEP, [])
	assert_eq(forest.things.broken, Breakables.AT_ONCE, "a few in each frame")
	for i: int in 120:
		forest.things.tick(STEP, [])
	assert_eq(forest.things.whole(), 0)
	assert_lte(forest.things.debris.count(), Breakables.TOPS + 140)


func test_cut_meshes_are_whole() -> void:
	var box: BoxMesh = BoxMesh.new()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.create_from(box, 0)
	var from: Array = tool.commit().surface_get_arrays(0)
	var paints: PackedColorArray = []
	paints.resize(from[Mesh.ARRAY_VERTEX].size())
	from[Mesh.ARRAY_COLOR] = paints
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, from)
	var sum: float = 0.0
	for part: Array in MeshCutter.shatter(mesh, 7, Color.WHITE):
		var points: PackedVector3Array = part[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i: int in range(0, points.size(), 3):
			sum -= points[i].dot(points[i + 1].cross(points[i + 2])) / 6.0
	assert_almost_eq(sum, 1.0, 0.01, "the pieces together fill the box")
