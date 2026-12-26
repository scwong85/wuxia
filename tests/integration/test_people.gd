extends GutTest
## The models from art/blender must keep what the game relies on.


func _triangles(person: Person) -> int:
	var total: int = 0
	for i: int in person.body.mesh.get_surface_count():
		total += person.body.mesh.surface_get_array_index_len(i) / 3
	return total


func test_bodies() -> void:
	for kind: String in ["Hero", "Bandit"]:
		var person: Person = add_child_autofree(Person.new(kind))
		assert_eq(person.body.mesh.get_surface_count(), 1, "one draw call for %s" % kind)
		assert_lte(person.skeleton.get_bone_count(), 26, "few bones keep the crowd cheap")
		assert_lte(_triangles(person), 5000 if kind == "Hero" else 2000)
		assert_ne(person.skeleton.find_bone("weapon.R"), -1)
		assert_ne(person.body.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR, 0, "ink tones are vertex colours")
		for clip: String in ["idle", "sword_idle", "run", "sword_slash", "sword_dash_thrust", "hit", "death"]:
			assert_true(person.player.has_animation(clip), clip)


func test_the_thrust_reaches_forward_in_its_hit_window() -> void:
	var hero: Swordsman = add_child_autofree(Swordsman.new("tingyu"))
	hero.play("sword_dash_thrust", 0.0)
	hero.tick(0.0)
	var ready: Vector3 = hero.weapon_line()[0]
	hero.tick(0.150)
	var line: PackedVector3Array = hero.weapon_line()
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
