extends "res://tests/integration/chapter_two.gd"
## The buffalo of the White Reeds, the kennel of the Old Camp Valley and the two sisters with their nets at the Landing.


func _in(land: String, flags: Array = []) -> void:
	for one: String in ["oldcamp", "reeds", "landing"]:
		World.grounds[one] = 5
	_chapter_two()
	game.record.story.done.append_array(["rice", "nexttown", "unpaid"])
	game.record.story.flags.append_array(["valley_open", "luo_heard"] + flags)
	game.walk_to(land, "library")
	_run(0.4)


func test_the_herd_runs_from_noise_and_over_the_camp() -> void:
	_in("reeds")
	var piece: Herd = _play(Herd)
	var others: Array = game.bands.filter(func(band: Band) -> bool: return band != piece.band())
	for band: Band in others:
		band.gone = true
		game.take_away(band.scatter())
	var away: Vector3 = (piece.home() - piece.place([14, -1])).normalized()
	_stand(piece.home() + away * 6.0, 1.5)
	assert_true(piece.calm())
	assert_eq(piece.band().foes.size(), 10)
	assert_gt(piece.in_the_lane(), 4)
	assert_eq(piece.signs()[0]["ink"], SignGauge.GOLD)
	var hurt: float = game.hero.health
	(piece.at_hand()["call"] as Callable).call()
	_run(0.2)
	assert_eq(piece.now, Herd.Now.ALARM)
	_run(3.4)
	assert_gt(piece.hit, 4, "over the pots and over the raiders")
	assert_eq(game.hero.health, hurt, "nobody stands behind a buffalo by accident")
	assert_lt(piece.home().distance_to(piece.herd()), Herd.LEASH + 1.0)
	piece.hit = 5
	for foe: Foe in piece.band().foes:
		if foe.alive():
			foe.fall()
	_all_beaten(piece.band())
	_run(3.0)
	assert_true(piece.spent())
	_run(24.0)
	assert_eq(piece.now, Herd.Now.GRAZE, "and home again")
	assert_lt(piece.home().distance_to(piece.herd()), 1.0)
	_stand(piece.herd() + Vector3(0, 0, 2.2), 0.2)
	(piece.at_hand()["call"] as Callable).call()
	for i: int in 3:
		game.talk.cancel()
		_run(0.1)
	assert_true(_flag("herd_horns"))


func test_whoever_stands_before_the_herd_is_run_over() -> void:
	_in("reeds")
	var piece: Herd = _play(Herd)
	_stand(piece.home() + Vector3(-7, 0, 0), 1.0)
	piece._shout()
	game.hero.position = piece.herd() + piece.way * 8.0
	var before: float = game.hero.health
	var least: float = before
	for i: int in 100:
		game._process(STEP)
		least = minf(least, game.hero.health)
	assert_lt(least, before)
	assert_gt(least, before - game.hero.most_health * 0.35)


func test_the_dogs_follow_whoever_lets_them_out() -> void:
	_in("oldcamp")
	var piece: Kennel = _play(Kennel)
	_clear_but(piece)
	_stand(piece.gate() + Vector3(0, 0, 1.0), 0.6)
	assert_eq(piece.band(1).foes.size(), 0, "they are still in the cage")
	(piece.at_hand()["call"] as Callable).call()
	_run(0.5)
	assert_true(piece.friends())
	assert_eq(piece._dogs.size(), 3)
	piece.band().alarm = 5.0
	piece.band()._be(Band.Mood.FIGHT)
	_run(6.0)
	assert_gt(piece.held, 0, "by the sleeve")
	for foe: Foe in piece.band().foes:
		if foe.alive():
			foe.fall()
	_all_beaten(piece.band())
	_run(3.5)
	assert_true(piece.spent())
	assert_true(_flag("kennel_open"))
	assert_true(piece.friends(), "and they stay a while")
	piece.left = 0.1
	_run(6.0)
	assert_eq(piece._dogs.size(), 0)
	_stand(piece.gate() + Vector3(0, 0, 1.0), 0.2)
	(piece.at_hand()["call"] as Callable).call()
	for i: int in 3:
		game.talk.cancel()
		_run(0.1)
	assert_true(_flag("kennel_straw"))


func test_their_master_whistles_when_he_is_near() -> void:
	_in("oldcamp")
	var piece: Kennel = _play(Kennel)
	_clear_but(piece)
	_stand(piece.gate() + Vector3(0, 0, 3.0), 0.5)
	for i: int in 14:
		for foe: Foe in piece.band().foes:
			foe.position = piece.gate() + Vector3(1.5 * foe.number - 1.5 * piece.band().first, 0, 5.0)
		piece.band().alarm = 5.0
		game.hero.health = game.hero.most_health
		_run(0.35)
	assert_eq(piece.opened, 2)
	_run(1.0)
	assert_eq(piece.band(1).foes.size(), 3)
	assert_eq(piece.band(1).kinds[0], "mastiff")


func test_whoever_is_held_tears_free_with_every_press() -> void:
	_in("landing")
	game.hero.be_held(Power.Hold.THREAD, 2000.0)
	assert_eq(game.hero.state, Fighter.Kind.HELD)
	for i: int in 9:
		game.act("attack")
	_run(0.1)
	assert_ne(game.hero.state, Fighter.Kind.HELD)


func test_a_net_catches_whoever_is_under_it() -> void:
	_in("landing")
	var piece: NetWives = _play(NetWives)
	_clear_but(piece)
	_stand(piece.place([0, 1.5]), 1.0)
	assert_true(piece.fights())
	assert_eq(piece.sisters().size(), 2)
	var she: Foe = piece.sisters()[0]
	assert_almost_eq(she.dull, NetWives.SLIPPERY, 0.01)
	she.position = piece.drop(0)
	assert_true(piece._below(0))
	piece._go_to(NetWives.RACKS + 1)
	for i: int in 8:
		she.position = piece.drop(0)
		_run(0.1)
	assert_gt(piece.caught, 0)
	assert_eq(she.state, Fighter.Kind.HELD)
	assert_almost_eq(she.dull, NetWives.TANGLED, 0.01)
	assert_true(piece.signs().any(func(one: Dictionary) -> bool: return one["seal"] == "网" and one["ink"] == SignGauge.GOLD))
	game.hero.health = game.hero.most_health
	piece._fly(game.hero.position, game.hero.position, 0.05)
	_run(0.1)
	assert_eq(game.hero.state, Fighter.Kind.HELD, "and the hero as well")
	for foe: Foe in piece.band().foes:
		foe.fall()
	_all_beaten(piece.band())
	_run(3.5)
	assert_true(piece.spent())
	assert_true(_flag("nets_done"))


func test_bean_cooks_something_else_each_time() -> void:
	var hero: HeroRecord = HeroRecord.begin("Reed", 0, "qingyan")
	hero.story.flags.append_array(["luo_down", "bean_kitchen"])
	var heard: Dictionary[String, bool] = {}
	for i: int in 7:
		hero.story.happened("visit", "library", hero)
		heard[str(World.words_of("bean", hero)["text"])] = true
	assert_eq(heard.size(), 7)
	assert_eq(Story.from_data(hero.story.to_data()).visits, 7)


func _clear_but(piece: SetPiece) -> void:
	for band: Band in game.bands:
		if not piece.has(band):
			band.gone = true
			game.take_away(band.scatter())


## As if each of them had fallen to a blow.
func _all_beaten(band: Band) -> void:
	for i: int in band.kinds.size():
		band.lose(band.first + i)
	band.gone = true
	game._on_band_beaten(band)
