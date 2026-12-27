extends GutTest
## The models from art/blender must keep what the game relies on.


func _triangles(person: Person) -> int:
	var total: int = 0
	for i: int in person.body.mesh.get_surface_count():
		total += person.body.mesh.surface_get_array_index_len(i) / 3
	return total


func test_bodies() -> void:
	for kind: String in ["Hero", "Bandit", "Monk", "Lady", "Brute"]:
		var person: Person = add_child_autofree(Person.new(kind))
		assert_eq(person.body.mesh.get_surface_count(), 1, "one draw call for %s" % kind)
		assert_lte(person.skeleton.get_bone_count(), 26, "few bones keep the crowd cheap")
		assert_lte(_triangles(person), 2100 if kind == "Bandit" else 5700)
		assert_ne(person.skeleton.find_bone("weapon.R"), -1)
		assert_ne(person.body.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR, 0, "ink tones are vertex colours")
		for clip: String in ["idle", "run", "hit", "stagger", "broken", "death", "dodge", "sword_idle", "cloud_idle", "fist_idle"]:
			assert_has(person.player.get_animation_list(), clip)


func test_the_thrust_reaches_forward_in_its_hit_window() -> void:
	var hero: Person = add_child_autofree(Person.new("Hero", "Sword"))
	hero.play("sword_dash_thrust", 0.0)
	hero.tick(0.0)
	var ready: Vector3 = hero.line_of("weapon")[0]
	hero.tick(0.150)
	var line: PackedVector3Array = hero.line_of("weapon")
	assert_gt(line[0].z, ready.z + 0.8, "the point goes forward")
	assert_gt((line[0] - line[1]).normalized().z, 0.95, "the blade points at the target")
	assert_between(line[0].y, 0.9, 1.6)


func test_calm_animation_waits() -> void:
	var person: Person = add_child_autofree(Person.new("Bandit"))
	person.step = 0.1
	person.play("run", 0.0)
	person.tick(0.0)
	person.tick(0.05)
	assert_almost_eq(person.player.current_animation_position, 0.0, 0.001)
	person.tick(0.06)
	assert_almost_eq(person.player.current_animation_position, 0.11, 0.001)


func test_changing_clothes_keeps_the_pose() -> void:
	var person: Person = add_child_autofree(Person.new("Hero", "Sword"))
	person.play("run", 0.0)
	person.tick(0.3)
	var hero_mesh: Mesh = person.body.mesh
	person.wear("Lady")
	assert_ne(person.body.mesh, hero_mesh)
	assert_eq(person.player.current_animation, "run")
	assert_not_null(person.held)


func test_every_look_and_robe_fits_together() -> void:
	var person: Person = add_child_autofree(Person.new("Hero", "Sword"))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	var looks: Array[Dictionary] = [Appearance.usual(0), Appearance.usual(1), Appearance.usual(2)]
	for i: int in 20:
		looks.append(Appearance.by_chance(rng))
	for look: Dictionary in looks:
		person.dress(look, {}, Color.WHITE)
		assert_lte(_triangles(person), 6500)
		assert_eq(person.body.mesh.get_surface_count(), 1)
	for id: String in StyleData.gear()["items"]:
		assert_has(StyleData.looks()["worn"], id, "%s can be seen" % id)
		var before: Mesh = person.body.mesh
		var slot: String = StyleData.gear()["items"][id]["slot"]
		person.dress(looks[0], {slot: [id, 2]}, Color.WHITE)
		if slot == "weapon":
			assert_ne(person.held.mesh, Person.weapon_mesh("Sword"), id)
		else:
			assert_ne(person.body.mesh, before, id)
	assert_eq(Outfit.mesh(looks[0], {}, Color.WHITE), Outfit.mesh(looks[0].duplicate(), {}, Color.WHITE), "the same look is joined once")
