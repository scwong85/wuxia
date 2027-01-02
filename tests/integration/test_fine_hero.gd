extends GutTest
## The finely drawn man and woman on the pages that show a hero at full size.


func _stand(look: Dictionary, shown: Dictionary = {}, style: String = "") -> HeroStand:
	var made: HeroStand = add_child_autofree(HeroStand.new())
	made.size = Vector2(400, 500)
	made.dress(look, shown, Color.GREEN, style)
	return made


func _seen(stand: HeroStand) -> Array:
	return stand._fine._pieces.keys().filter(func(part: String) -> bool: return stand._fine._pieces[part].visible)


func test_the_two_of_the_portraits_are_finely_drawn_and_nobody_else() -> void:
	for gender: int in 2:
		var stand: HeroStand = _stand(Appearance.hero(gender))
		assert_eq(_seen(stand), ["Head", "Ties", "Wear", "Mid"])
		assert_false(stand.person.body.visible, "the plain body is not inside the fine one")
		stand.dress(Appearance.tidy(Appearance.hero(gender).merged({"face": 2}, true)), {}, Color.GREEN)
		assert_eq(_seen(stand), [], "a face of one's own")
		assert_true(stand.person.body.visible)


func test_it_stands_on_the_same_bones() -> void:
	var stand: HeroStand = _stand(Appearance.hero(0))
	for part: String in stand._fine._pieces:
		var skin: Skin = stand._fine._pieces[part].skin
		for i: int in skin.get_bind_count():
			assert_gte(stand.person.skeleton.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i), 0)
	stand.person.tick(0.1)
	stand._fine.tick(0.1)
	var head: Vector3 = stand.person.skeleton.get_bone_global_pose(stand.person.skeleton.find_bone("DEF-head")).origin
	assert_between(head.y, 1.45, 1.7)
	assert_almost_eq(head.z, 0.0, 0.08, "nobody leans forward")


func test_all_clothes_and_robes_can_be_seen() -> void:
	var looks: Dictionary = StyleData.looks()
	for gender: int in 2:
		var stand: HeroStand = _stand(Appearance.hero(gender))
		for i: int in looks["outfits"].size():
			stand.dress(Appearance.hero(gender).merged({"outfit": i}, true), {}, Color.GREEN)
			assert_eq(_seen(stand), ["Head", "Ties", "Wear"] + FineHero.CUTS[looks["outfits"][i]["part"]])
		for id: String in StyleData.gear()["items"]:
			if StyleData.gear()["items"][id]["slot"] == "robe":
				stand.dress(Appearance.hero(gender), {"robe": [id, 1]}, Color.GREEN)
				assert_eq(_seen(stand), ["Head", "Ties", "Wear"] + FineHero.CUTS[looks["worn"][id]["part"]], id)
		stand.dress(Appearance.hero(gender), {"jade": ["tiger", 1]}, Color.GREEN)
		assert_true(stand.person.body.visible, "the charm hangs at the belt")


func test_it_stays_light_enough_for_a_phone() -> void:
	for gender: int in 2:
		var stand: HeroStand = _stand(Appearance.hero(gender).merged({"outfit": 2}, true))
		var total: int = 0
		for part: String in _seen(stand):
			total += stand._fine._pieces[part].mesh.surface_get_array_index_len(0) / 3
		assert_lte(total, 42000)


func test_weapons_are_held_at_rest() -> void:
	for style: String in ["tingyu", "pozhen", "guiyan", "hanyue", "bingdi"]:
		var stand: HeroStand = _stand(Appearance.hero(1), {}, style)
		assert_has(["idle", "hold_low", "hold_tall"], stand.person.player.current_animation, style)
		assert_eq(stand.person.iron != null and stand.person.iron.visible, style == "hanyue")


func test_a_tap_looks_at_the_face_and_a_drag_turns() -> void:
	var stand: HeroStand = _stand(Appearance.hero(0))
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	var lift: InputEventMouseButton = press.duplicate()
	press.pressed = true
	stand._gui_input(press)
	stand._gui_input(lift)
	assert_true(stand.near)
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(60, 0)
	var before: float = stand._turn
	stand._gui_input(press)
	stand._gui_input(drag)
	stand._gui_input(lift)
	assert_true(stand.near, "a drag is no tap")
	assert_ne(stand._turn, before)
