extends "res://tests/integration/chapter_two.gd"
## What happens in the White Reeds beside the main story.


func test_the_scarecrow_that_breathes() -> void:
	for right: bool in [true, false]:
		_in_the_reeds()
		var play: Scarecrows = _play(Scarecrows)
		_stand(play.place([0, 0]), 0.5)
		assert_false(play.band().here, "they lie in wait")
		var which: int = play._breathes if right else (play._breathes + 1) % 7
		var there: PackedInt32Array = game.things().near("Scarecrow", play.place(play._about["spots"][which]), 0.6)
		assert_eq(there.size(), 1)
		var silver: int = game.record.silver
		game.things().strike(there[0], game.hero, Vector3.RIGHT, true)
		_run(3.0)
		assert_true(play.spent())
		assert_eq(play.band().here, not right)
		if right:
			assert_gt(game.record.silver, silver)
		World.forget(game.record.name)


func test_hide_and_seek() -> void:
	_in_the_reeds()
	_clear_the_land()
	var play: HideAndSeek = _play(HideAndSeek)
	for i: int in 3:
		assert_false(play.spent())
		_stand(play.place(play._about["spots"][i]) + Vector3(0.5, 0, 0), 3.0)
	assert_true(play.spent())


func test_the_fourth_mallet() -> void:
	_in_the_reeds()
	_clear_the_land()
	var play: MatBeat = _play(MatBeat)
	_stand(play.place([0, 1.9]), 0.5)
	assert_ne(play.at_hand(), {})
	play.at_hand()["call"].call()
	for i: int in 200:  # whoever only strikes gets nowhere
		play.did("strike")
		_run(0.1)
	assert_false(play.spent())
	for i: int in 3000:
		if play.spent():
			break
		if play.off() < 0.04:
			play.did("strike")
		_run(1.0 / 60.0)
	assert_true(play.spent())


func test_a_gap_stops_the_fire() -> void:
	for cut: bool in [false, true]:
		_in_the_reeds()
		_clear_the_land()
		var play: ReedFire = _play(ReedFire)
		_stand(play.place([0, 3]), 0.3)
		assert_true(play.busy())
		if cut:
			for i: int in play._all:
				if absf(game.things().spot(i).z - play.place([0, 3]).z) < 1.5:
					game.things().strike(i, game.hero, Vector3.RIGHT, true)
		var silver: int = game.record.silver
		game.hero.position = play.place([10, 8])
		for i: int in 200:
			if play.spent():
				break
			_run(0.25)
		assert_true(play.spent())
		assert_eq(play._lost, not cut)
		assert_eq(game.record.silver > silver, cut)
		World.forget(game.record.name)


func test_the_peddler_with_clean_shoes() -> void:
	_in_the_reeds()
	assert_true(game._people.has("clean_man"))
	game.record.story.flags.append("clean_robbed")
	game._after_talk([])
	assert_false(game._people.has("clean_man"))
