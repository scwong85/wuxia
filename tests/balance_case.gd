class_name BalanceCase
extends GutTest
## Runs every form of every style with some 内功 and stops anything extreme. tools/balance.gd prints the whole table.
## It is shared out over four files, which run side by side.


func look(tier: int, wandering: bool) -> void:
	seed(19)  # the same 会心 in every run
	var ground: ProvingGround = add_child_autofree(ProvingGround.new())
	var inners: PackedStringArray = [""]
	inners.append_array(PackedStringArray(StyleData.inners().keys().filter(func(id: String) -> bool: return HeroRecord.wanders(id) == wandering)))
	var rows: Array[Dictionary] = ground.table(StyleData.player_styles(), inners, tier)
	assert_eq(ProvingGround.extremes(rows), PackedStringArray(), "tier %d" % tier)
	for row: Dictionary in rows:
		if row["damage"] <= 0.0:
			fail_test("%s with %s hits nothing" % [row["move"], row["inner"]])
	assert_eq(StyleData.problems, PackedStringArray())
