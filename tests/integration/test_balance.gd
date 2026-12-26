extends GutTest
## Runs every form of every style with every 内功 and stops anything extreme. tools/balance.gd prints the whole table.


func test_every_form_with_every_inner_art() -> void:
	var ground: ProvingGround = add_child_autofree(ProvingGround.new())
	var inners: PackedStringArray = [""]
	inners.append_array(PackedStringArray(StyleData.inners().keys()))
	for tier: int in [0, Build.TOP]:
		var rows: Array[Dictionary] = ground.table(StyleData.player_styles(), inners, tier)
		assert_eq(ProvingGround.extremes(rows), PackedStringArray(), "tier %d" % tier)
		for row: Dictionary in rows:
			if row["damage"] <= 0.0:
				fail_test("%s with %s hits nothing" % [row["move"], row["inner"]])
	assert_eq(StyleData.problems, PackedStringArray())
