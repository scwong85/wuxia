extends GutTest


func test_only_messages_that_fit() -> void:
	assert_true(Wire.fits(["keep", 3]))
	assert_true(Wire.fits(["act", "dodge", "", Vector3.ZERO, Vector3.ONE, 0, 0.0]))
	for wrong: Array in [[], [7], ["nothing"], ["keep"], ["keep", 3, 4], ["keep", "3"], ["act", "dodge", "", Vector3(NAN, 0, 0), Vector3.ONE, 0, 0.0],
			["move", 1, PackedFloat32Array([1, 2])], ["snap", 1, 1, false, PackedFloat32Array([INF])]]:
		assert_false(Wire.fits(wrong), str(wrong))


func test_about_a_friend_is_tidied() -> void:
	var clean: Dictionary = Party.tidy({"name": "  Ann\u0007 with a very long name", "look": 77, "direct": "yes", "more": 1}, 2)
	assert_eq(clean["name"], "Ann with a ve")
	assert_eq(clean["look"], 9)
	assert_false(clean["direct"])
	assert_false(clean.has("more"))
	assert_eq(Party.tidy({"name": 5}, 3)["name"], "Player 3")
