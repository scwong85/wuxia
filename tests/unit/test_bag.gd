extends GutTest
## Sorting and comparing equipment.


func _item(base: String, grade: int, tier: int, traits: Array = []) -> Dictionary:
	return {"base": base, "grade": grade, "tier": tier, "traits": traits}


func test_sorting() -> void:
	var gear: Array[Dictionary] = [_item("cold_iron", 1, 2), _item("bead", 3, 1), _item("hemp", 0, 5), _item("tassel", 3, 4)]
	assert_eq(Loot.sorted(gear, "new"), [3, 2, 1, 0] as Array[int])
	assert_eq(Loot.sorted(gear, "grade"), [3, 1, 0, 2] as Array[int])
	assert_eq(Loot.sorted(gear, "tier"), [2, 3, 0, 1] as Array[int])
	assert_eq(Loot.sorted(gear, "kind"), [3, 0, 2, 1] as Array[int])
	assert_eq(Loot.sorted(gear, "new", "weapon"), [3, 0] as Array[int])


func test_every_number_has_a_word() -> void:
	for id: String in StyleData.gear()["traits"]:
		assert_ne(Loot.word_for(StyleData.gear()["traits"][id]["key"]), "", id)
	for id: String in StyleData.gear()["items"]:
		for key: String in StyleData.gear()["items"][id]["stats"]:
			assert_ne(Loot.word_for(key), "", key)


func test_better_and_worse() -> void:
	var good: Dictionary = {}
	for one: Dictionary in Loot.compare(_item("quilted", 2, 1), _item("hemp", 0, 1)):
		good[one["word"]] = one["good"]
	assert_eq(good, {"Damage taken": 1, "Health": -1}, "less damage taken is better")
	for one: Dictionary in Loot.compare(_item("hemp", 1, 1), _item("hemp", 1, 1)):
		assert_eq(one["good"], 0)
	assert_eq(Loot.compare(_item("bead", 0, 1), {})[0]["value"], "+12 ms")
