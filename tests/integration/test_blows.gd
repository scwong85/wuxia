extends "res://tests/integration/chapter_two.gd"
## Blows that nobody strikes take the share of health that they say, at any level.


func test_a_blow_without_an_owner_takes_its_share() -> void:
	World.grounds["cellar"] = 5
	_chapter_two()
	game.walk_to("cellar", "oldcamp")
	_run(0.5)
	for level: int in [7, 12]:
		game.record.xp = HeroRecord.xp_for(level)
		game.wear_record()
		_run(1.5)
		game.hero.health = game.hero.most_health
		game.zone.plays[0].strike_hero(Vector3.BACK, 0.08)
		var lost: float = 1.0 - game.hero.health / game.hero.most_health
		assert_between(lost, 0.03, 0.12, "level %d" % level)


func test_no_piece_makes_its_own_share() -> void:
	for file: String in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and file != "set_piece.gd":
			assert_false(FileAccess.get_file_as_string("res://scripts/" + file).contains("] = _game.hero.most_health *"), file)
