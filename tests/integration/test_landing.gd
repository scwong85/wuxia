extends "res://tests/integration/chapter_two.gd"
## The Landing of chapter two: the river that rises, its events, the night with Old Pole, and what comes of it.


func _at(area: String, tasks: Dictionary, flags: Array = [], from: String = "library") -> void:
	for one: String in ["landing", "bluedoor", "crossing", "reeds"]:
		World.grounds[one] = 5
	_chapter_two()
	var story: Story = game.record.story
	story.done.append_array(["rice", "nexttown", "unpaid", "carts", "twoluo"])
	story.flags.append_array(["valley_open", "carts_home", "rice_signed", "in_house"] + flags)
	for id: String in tasks:
		story.tasks[id] = {"step": tasks[id], "count": 0}
	game.walk_to(area, from)
	_run(0.3)


func _clear_all(keep: Callable = func(_band: Band) -> bool: return false) -> void:
	for band: Band in game.bands:
		if not keep.call(band):
			band.gone = true
			band.paid = true
			game.take_away(band.scatter())


func _tide(part: Tides.Part, time: float = 0.0) -> void:
	game.zone.tides._be(part)
	game.zone.tides.time = time


func test_the_river_comes_in_and_goes_out() -> void:
	_at("landing", {"lowwater": 0})
	_clear_all()
	var tides: Tides = game.zone.tides
	assert_not_null(tides)
	_stand(Vector3(-20, 0, 30))
	assert_eq(Fighter.land.surface(Vector2(-20, 30)), 0.0)
	assert_false(tides.under_water(game.hero.position), "the bed is dry at first")
	var health: float = game.hero.health
	var low: Vector2 = tides.boats[0]["solid"]["at"]
	_tide(Tides.Part.BELL)
	_run(9.0)
	assert_eq(tides.part, Tides.Part.RISES)
	_run(10.5)
	assert_eq(tides.part, Tides.Part.HIGH)
	assert_gt(game.hero.position.y, 0.9, "carried to a pier")
	assert_lt(game.hero.health, health + 0.1)
	assert_gt((tides.boats[0]["solid"]["at"] as Vector2).distance_to(low), 10.0, "the boats float")
	assert_true(tides.under_water(Vector3(-20, 0, 30)))
	assert_false(tides.under_water(Vector3(-20, 0, -5)), "the street stays dry")
	assert_true(Fighter.land.surface((tides.boats[0]["solid"]["at"] as Vector2), 1.0) > 0.4, "a boat carries whoever stands on it")
	_tide(Tides.Part.FALLS)
	_run(10.0)
	assert_eq(tides.part, Tides.Part.LOW)
	assert_false(tides.under_water(Vector3(-20, 0, 30)))


func test_the_river_takes_an_enemy_away() -> void:
	_at("landing", {"lowwater": 0})
	var bed: Array = game.bands.filter(func(one: Band) -> bool: return not one.about.has("wave") and one.spot.z > 12.0 and one.spot.y < 0.3 and one.spot.z < 60.0)
	assert_gt(bed.size(), 2, "somebody is out there at low water")
	var one: Band = bed[0]
	_clear_all(func(band: Band) -> bool: return band in bed)
	_stand(one.spot + Vector3(3, 0, 0))
	assert_true(one.here)
	one.mood = Band.Mood.FIGHT
	_tide(Tides.Part.RISES)
	for foe: Foe in one.foes:
		foe.wait()
	_run(11.0)
	assert_true(one.gone or not one.up(), "it took them")
	assert_true(bed[1].gone and not bed[1].paid, "the others climbed out")
	_tide(Tides.Part.FALLS)
	_run(10.0)
	assert_false(bed[1].gone, "and come back at low water")


func test_a_boat_gets_off_the_mud() -> void:
	_at("landing", {"lowwater": 0})
	_clear_all()
	var it: StuckBoat = _play(StuckBoat) as StuckBoat
	for spot: Array in it._about["ropes"]:
		_stand(it.place(spot))
		it.at_hand()["call"].call()
	for i: int in StuckBoat.SACKS:
		_stand(it.place(it._about["ballast"]))
		it.at_hand()["call"].call()
	for i: int in StuckBoat.PUSHES:
		_stand(it.place(it._about["push"]))
		it.at_hand()["call"].call()
	assert_true(it.free)
	assert_true(it.spent())


func test_the_chest_and_the_swaps() -> void:
	_at("landing", {"lowwater": 0})
	_clear_all()
	var it: SwimChest = _play(SwimChest) as SwimChest
	_tide(Tides.Part.HIGH)
	_run(9.0)
	assert_true(it._chest.visible)
	var there: Vector2 = it.spot()
	var pier: Vector3 = game.zone.tides.refuge(Vector3(there.x, 0, there.y))
	game.hero.position = pier
	var got: bool = false
	for i: int in 50:
		_run(0.4)
		there = it.spot()
		for z: float in [44.2, 47.8]:
			game.hero.position = Fighter.land.footing(Vector2(clampf(there.x, -76.0, 76.0), z), 9.0)
			if not it.at_hand().is_empty():
				it.at_hand()["call"].call()
				got = true
				break
		if got:
			break
	assert_true(got, "one reaches it from the long pier")
	for id: String in ["swapkid", "thirdaunt", "rowlock", "swapkid"]:
		await _speak(id)
	assert_true(_flag("swap_done"))


func test_the_bell_calls_three_waves() -> void:
	_at("landing", {"lowwater": 0})
	var it: MudBell = _play(MudBell) as MudBell
	_clear_all(func(band: Band) -> bool: return it.has(band))
	_stand(it.bell() + Vector3(3.2, 0, 0))
	assert_false(it.at_hand().is_empty())
	it.at_hand()["call"].call()
	assert_lt(game.zone.tides.until(), 40.0, "the river has heard it")
	for i: int in 60:
		game.hero.health = game.hero.most_health
		game.hero.position = it.bell() + Vector3(7.4, 1.2, 1.6)
		_run(0.5)
		for foe: Foe in game.foes.duplicate():
			if foe.alive():
				foe.health = 0.0
				foe.fall()
		if it.spent():
			break
	assert_eq(it.wave, 3)
	assert_true(it.spent())


## Runs around in a circle; the shadows do the rest.
func _circle(it: Echoes) -> void:
	for i: int in 1800:
		game.hero.health = game.hero.most_health
		var turn: float = i * 0.032
		var reach: float = 3.0 if it.left() > 1 else 1.0
		game.hero.position = Fighter.land.footing(Fighter.flat(it.place([0, 0])) + Vector2(cos(turn), sin(turn)) * reach, 0.6)
		_run(0.034)
		if it.spent():
			return


func test_the_one_in_the_water() -> void:
	_at("landing", {"lowwater": 0})
	_clear_all()
	var it: Echoes = _play(Echoes) as Echoes
	_stand(it.place([0, 0]))
	it.at_hand()["call"].call()
	_circle(it)
	assert_true(it.spent(), "%d are left" % it.left())


func test_the_dry_well() -> void:
	_at("reeds", {"tell": 0})
	_clear_all()
	await _speak("wellman")
	var it: Echoes = _play(Echoes) as Echoes
	_stand(it.place([0, 0]))
	assert_false(it.at_hand().is_empty())
	it.at_hand()["call"].call()
	_circle(it)
	assert_true(it.spent())
	assert_true(_flag("well_quiet"))


func test_what_did_you_do_that_summer() -> void:
	_at("landing", {"lowwater": 0})
	_clear_all()
	await _speak("netwoman")
	assert_eq(_step("lowwater"), 1)
	await _speak("boatman")
	await _speak("piergirl")
	assert_eq(_step("lowwater"), 2)
	game.walk_to("bluedoor", "landing")
	_run(0.5)
	await _speak("suhe")
	await _listen()
	assert_eq(_step("lowwater"), 3)
	var it: RiverBreath = _play(RiverBreath) as RiverBreath
	assert_false(it.at_hand().is_empty() and it.place(it._about["seat"]).distance_to(game.hero.position) < 2.0)
	_breathe(it, 60.0)
	_run(0.5)
	assert_eq(game.area(), "crossing")
	await _cross()
	assert_eq(game.area(), "bluedoor")
	it = _play(RiverBreath) as RiverBreath
	_run(0.5)
	assert_true(it.sitting)
	assert_true(game.keeps_still())
	_breathe(it, 60.0)
	await _listen()
	assert_false(game.record.art("yangxi").is_empty(), "learned by doing it")
	assert_true(game.record.story.done.has("lowwater"))
	assert_true(game.record.story.tasks.has("points"))
	assert_true(game.record.story.tasks.has("tell"))


func _breathe(it: RiverBreath, seconds: float) -> void:
	if not it.sitting:
		it._sit()
	for i: int in int(seconds / 0.1):
		Settings.touch_light = it.rises()
		_run(0.1)
		if not it.sitting:
			break
	Settings.touch_light = false


func _cross() -> void:
	var it: Crossing = _play(Crossing) as Crossing
	assert_eq(it._men.size(), Crossing.COUNT)
	game.hero.press("light", game.now)
	_run(0.3)
	assert_false(it._men[0].visible, "nobody is there for whoever strikes")
	_run(4.5)
	assert_true(it._men[0].visible)
	for i: int in 200:
		if game.area() != "crossing":
			break
		game.hero.position.z += 1.0
		_run(0.25)
	await _listen()


func test_three_points() -> void:
	_at("bluedoor", {"points": 0}, ["pole_told", "pole_watch", "pole_sleeps", "crossed"], "landing")
	await _speak("suhe")
	assert_eq(_step("points"), 1)
	var it: ThreePoints = _play(ThreePoints) as ThreePoints
	for i: int in 200:
		game.hero.health = game.hero.most_health
		_run(0.1)
		if it._man == null:
			break
		if it.part == ThreePoints.Part.OPEN:
			game.hero.position = it._man.position + Vector3(1.4, 0, 0)
			if not it.at_hand().is_empty():
				it.at_hand()["call"].call()
		else:
			game.hero.position = it._man.position + Vector3(4.4, 0, 0)
	await _listen()
	assert_eq(_step("points"), 2)
	_run(1.0)
	assert_eq(it.band().foes.size(), 6)
	assert_true(game.record.lent.has("wenmai"))
	it.band().mood = Band.Mood.FIGHT
	_run(0.5)
	for foe: Foe in it.band().foes.duplicate():
		foe.health = 0.0
		foe.fall()
		Events.felled.emit(foe)
	_run(3.0)
	await _listen()
	assert_true(game.record.story.done.has("points"))
	assert_false(game.record.art("wenmai").is_empty())
	assert_true(game.record.lent.is_empty())


func test_three_visitors() -> void:
	_at("bluedoor", {"visit": 1}, ["pole_told", "pole_sleeps", "crossed", "told_mender"], "landing")
	var it: Visitors = _play(Visitors) as Visitors
	_stand(it.place([3.4, 0.8]))
	assert_true(it.busy())
	var let: bool = true
	for i: int in 700:
		game.hero.health = game.hero.most_health
		_run(0.1)
		if it.spent():
			break
		if it.speaker >= 0:
			if let and it.struck.is_empty():
				continue  # one sentence is finished
			let = false
			game.hero.position = it._men[it.speaker].position + Vector3(1.2, 0, 0)
			it.did("strike")
	await _listen()
	assert_true(_flag("saved_rope"))
	assert_false(_flag("saved_boots"), "that one was finished")
	assert_eq(game.area(), "library")
	assert_eq(_step("visit"), 3)


func test_the_girl_with_the_oar_and_the_end() -> void:
	_at("library", {"visit": 2}, ["pole_told", "pole_sleeps", "crossed", "mender_asked"], "landing")
	var it: GirlGuard = _play(GirlGuard) as GirlGuard
	_stand(it.her() + Vector3(1.0, 0, 0))
	assert_true(it.begun)
	for i: int in 900:
		game.hero.health = game.hero.most_health
		_run(0.1)
		if it.spent():
			break
		game.hero.position = it.her() + Vector3(0.4, 0, 0)
		if not it.signs().is_empty():
			it.did("strike")
	await _listen()
	assert_true(_flag("visit_over"))
	_stand(Vector3(-18, 0, -26))
	await _listen()
	assert_true(game.record.story.done.has("visit"), "the chapter is over")


func test_what_the_mender_hears_and_the_shoes() -> void:
	_at("library", {"tell": 0, "shoes": 1}, ["pole_told", "pole_sleeps", "crossed"], "landing")
	game.record.story.items["shoes"] = 1
	_stand(Vector3(0, 0, 14))
	await _listen()
	assert_eq(_step("tell"), 1)
	await _speak("yan")
	_run(2.0)  # a hop off her desk
	assert_eq(_step("tell"), 2)
	await _speak("mender", 0)
	assert_true(_flag("told_mender"))
	assert_true(game.record.story.done.has("tell"))
	await _speak("shu")
	assert_true(game.record.story.done.has("shoes"))
	_stand(Vector3(0, 0.5, 57), 1.0)
	await _listen()
	assert_eq(_step("visit"), 1)
