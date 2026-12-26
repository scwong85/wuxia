extends GutTest

var proof: Proof


func before_each() -> void:
	proof = (load("res://scenes/proof.tscn") as PackedScene).instantiate()
	add_child_autofree(proof)
	await wait_process_frames(Proof.WARM_FRAMES + 4)


func test_warm_up_ends_and_leaves_nothing_behind() -> void:
	assert_true(proof.ready_to_play)
	assert_eq(proof.bandits.size(), 30)
	for stroke: RibbonStroke in proof.hero.strokes:
		assert_false(stroke.visible)
	assert_lt(proof.first_hit_ms, 0.0, "the warm-up is not a hit")


func test_slider_changes_the_crowd() -> void:
	for count: int in [60, 0, 12]:
		proof.hud.slider.value = count
		assert_eq(proof.bandits.size(), count)
	await wait_process_frames(3)
	var there: int = 0
	for child: Node in proof.get_children():
		there += int(child is Bandit)
	assert_eq(there, 12, "the others are really gone")


func test_a_form_hits_who_stands_in_front_once() -> void:
	proof.set_crowd(2)
	await wait_process_frames(2)
	for bandit: Bandit in proof.bandits:
		bandit.ring = 2.0
	proof.bandits[0].slot = 0.0
	proof.bandits[1].slot = PI
	proof.bandits[0].position = Vector3(0, 0, 2)
	proof.bandits[1].position = Vector3(0, 0, -2)
	assert_true(proof.hero.start("tingyu.3", Vector3(0, 0, 1)))
	assert_false(proof.hero.start("tingyu.light1", Vector3(0, 0, 1)), "not before the cancel time")
	await wait_seconds(0.3)
	assert_eq(proof.bandits[0].health, Bandit.HEALTH - 1)
	assert_eq(proof.bandits[1].health, Bandit.HEALTH)
	assert_gt(proof.hero.position.z, 2.0, "the form dashes")
	assert_gte(proof.first_hit_ms, 0.0)
	assert_true(proof.hero.start("tingyu.light1", Vector3(0, 0, 1)), "after the cancel time")


func test_the_test_reports_its_numbers() -> void:
	proof.start_test(0.05)
	assert_true(proof.testing())
	await wait_until(func() -> bool: return not proof.testing(), 5.0)
	assert_eq(proof.last_result["enemies"], 30)
	assert_gt(proof.last_result["fps"], 0.0)


func test_fighting_alone_fells_bandits_and_they_return() -> void:
	proof.auto_play = true
	var fell: Array[bool] = [false]
	await wait_until(func() -> bool:
		for bandit: Bandit in proof.bandits:
			fell[0] = fell[0] or not bandit.alive()
		return fell[0], 20.0)
	assert_true(fell[0])
	proof.auto_play = false
	await wait_seconds(Bandit.FALL_TIME + 0.5)
	for bandit: Bandit in proof.bandits:
		assert_true(bandit.alive())
