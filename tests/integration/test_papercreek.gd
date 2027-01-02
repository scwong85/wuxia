extends "res://tests/integration/chapter_three.gd"
## Paper Creek: one creek, three ditches, and a sheet with nothing on it.

const THERE: Array = ["mill_told", "wax_seen", "creek_seen"]


func _creek(step: int, flags: Array = []) -> void:
	_later(["barefeet", "suspects"], "blank", step, THERE + flags)
	game.walk_to("papercreek", "library")
	_run(0.3)


func test_the_water_goes_where_somebody_lets_it() -> void:
	_creek(1)
	var ditches: Sluices = game.zone.sluices
	assert_true(ditches.flows("c"))
	assert_true(Fighter.land.swift(Vector2(0, 39.3), 0.0))
	assert_false(Fighter.land.swift(Vector2(60, -50), 0.0))
	_stand(ditches._gates.filter(func(one: Dictionary) -> bool: return one["channel"] == 2)[0]["at"], 0.1)
	(game.nearby()["call"] as Callable).call()
	_run(12.0)
	assert_true(ditches.flows("a"))
	assert_false(Fighter.land.swift(Vector2(0, 39.3), 0.0), "the south ditch is a road now")
	assert_true(Fighter.land.swift(Vector2(60, -50), 0.0))


func test_nobody_is_ever_shut_in() -> void:
	_creek(1)
	var ditches: Sluices = game.zone.sluices
	for c: int in 3:
		var sides: Dictionary = {}
		for gate: Dictionary in ditches._gates:
			if gate["channel"] == c:
				var leg: Dictionary = ditches._channels[c]["legs"][-1]
				sides[signf((Fighter.flat(gate["at"]) - (leg["from"] as Vector2)).dot((leg["way"] as Vector2).orthogonal()))] = true
			assert_false(Fighter.land.wet(Fighter.flat(gate["at"]), 0.0), "a gate stands in the water")
		assert_eq(sides.size(), 2, "gates on both banks")


func test_the_water_takes_those_in_the_bed_and_puts_the_hero_out() -> void:
	_creek(1)
	var camp: Band = null
	for band: Band in game.bands:
		if Fighter.flat(band.spot).distance_to(Vector2(24, -50)) < 3.0:
			camp = band
	_stand(Vector3(28, 0, -38), 0.5)  # out of their sight, or they climb out to fight
	assert_true(camp.here)
	game.zone.sluices._turn(0)
	_run(8.0)
	assert_lt(camp.foes.filter(func(foe: Foe) -> bool: return foe.alive()).size(), 3, "whoever has not climbed out is gone")
	game.zone.sluices._turn(1)
	_run(10.0)
	game.hero.position = Vector3(60, 0, -50)
	game.zone.sluices._turn(0)
	_run(9.0)
	assert_gt(absf(game.hero.position.z + 50.0), 6.0, "on the bank")
	assert_false(Fighter.land.swift(Fighter.flat(game.hero.position), game.hero.position.y))


func test_the_hammers_help_whoever_opens_the_gate() -> void:
	_creek(1)
	_stand(Vector3(11, 0, -29), 0.5)
	game.zone.sluices._turn(0)
	_run(9.0)
	assert_gt(game.zone.sluices.hammered, 0)


func _yard() -> VatFight:
	_creek(4, ["kitchen_told", "sheet_seen", "sheet_cut", "vat_begun"])
	var fight: VatFight = _play(VatFight)
	_stand(fight.place([0, 3]), 0.6)
	_run(1.0)
	return fight


func test_the_great_sheet_is_cut_and_the_fight_begins() -> void:
	_creek(2, ["kitchen_told"])
	_stand(Vector3(98, 0, -18), 0.5)
	await _listen()
	assert_true(_flag("sheet_seen"))
	var fight: VatFight = _play(VatFight)
	_stand(fight.place([0, 0.6]), 0.3)
	assert_false(fight.fights())
	game.hero.press("light", game.now)
	fight.did("strike")
	_run(0.4)
	await _listen()
	assert_true(_flag("sheet_cut"))
	_run(1.5)
	assert_true(fight.fights(), "he comes as soon as it is cut")
	assert_true(fight.busy())


func test_mud_spoils_his_paper() -> void:
	var fight: VatFight = _yard()
	assert_eq(fight.stage, 0)
	for i: int in VatFight.VAT_OF.size():
		_until(func() -> bool: return fight._clean(), 12.0)
		for gate: int in fight._way().size():
			_stand(fight._gate(gate), 0.05)
			var turn: Dictionary = fight.at_hand()
			# Failed once on GitHub and never here (2027-01-02): this tells what it was.
			assert_false(turn.is_empty(), "round %d, stage %d, gate %d, turned %d, held %d, amazed %s, fights %s, hero %s at %.1f m" % [i, fight.stage, gate, fight.mask, fight.held_by, fight.amazed, fight.fights(), game.hero.health, fight._gate(gate).distance_to(game.hero.position)])
			if turn.is_empty():
				return
			(turn["call"] as Callable).call()
		_until(func() -> bool: return fight.amazed, 4.0)
		assert_true(fight.amazed, "the sheet is brown")
		assert_eq(fight.held_by, 0, "everybody wakes")
		var he: Foe = fight.man()
		he.receive(game.hero, StyleData.find_move("foe_axe.split").merged({"finisher": true}, true), Vector3.BACK)
		_run(0.3)
		assert_eq(fight.stage, mini(i + 1, 4))
	_run(0.5)
	assert_true(fight.over)
	await _listen()
	assert_true(_flag("vat_clean"))


func _until(so: Callable, seconds: float) -> void:
	for i: int in ceili(seconds / 0.1):
		if so.call():
			return
		game.hero.health = game.hero.most_health
		_run(0.1)


func test_the_mill_tells_what_it_knows() -> void:
	_creek(1)
	await _speak("millgirl", -1)
	assert_true(_flag("kitchen_told"))
	_creek(5, ["kitchen_told", "sheet_seen", "sheet_cut", "vat_begun", "vat_clean"])
	await _speak("vatman", -1)
	assert_true(_flag("mill_asked"))
	await _speak("millgirl", 0)
	assert_true(_flag("girl_cat"))


func test_shadows_on_paper() -> void:
	_creek(1)
	var yard: DryingYard = _play(DryingYard)
	_stand(yard.place([0, 8]), 0.4)
	_stand(yard._at(2) + Vector3(0, 0, 2.8), 0.05)
	game.hero._heading = Vector3.FORWARD
	game.hero.face(Vector3.FORWARD)
	yard.did("strike")
	assert_eq(yard.found, 1)
	_run(0.2)
	assert_true(yard.band(0).here)
	_stand(yard._at(9) + Vector3(0, 0, 1.2), 0.2)
	assert_eq(yard.jumped, 1)


func test_lime_blinds_them() -> void:
	_creek(1)
	var pit: LimePit = _play(LimePit)
	_stand(pit.place([0, 9]), 0.5)
	pit.band().notice()
	_run(0.3)
	var foe: Foe = pit.band().foes[0]
	foe.position = pit.place([0.5, 0])
	foe.reel(600.0)
	_run(0.1)
	assert_eq(pit.whitened, 1)
	assert_true(foe.hushed)


func test_the_raft_goes_where_the_water_goes() -> void:
	_creek(1)
	var raft: BambooRaft = _play(BambooRaft)
	_stand(raft.place([-31, 24]), 0.3)
	game.hero.position = raft._raft.position * Vector3(1, 0, 1) + Vector3(0, BambooRaft.TOP, 0)
	_run(1.0)
	assert_eq(raft.part, BambooRaft.Part.GOES)
	_run(22.0)
	assert_eq(raft.part, BambooRaft.Part.THERE)
	assert_lt(game.hero.position.distance_to(raft.place([102.4, 44])), 5.0)
	(game.nearby()["call"] as Callable).call()
	_run(6.0)
	assert_lt(game.hero.position.distance_to(raft.place([108, 56.6])), 6.0)


func test_the_bucket_lifts_the_door() -> void:
	_creek(1)
	game.zone.sluices._turn(0)
	_run(14.0)
	var house: BucketDoor = _play(BucketDoor)
	_stand(house.place([0, 7]), 0.3)
	for i: int in [0, 1, 2, 3]:
		house._turn(i)
	assert_eq(house.level(), 2, "one of them leads past it")
	house._turn(1)
	_run(0.3)
	assert_true(house.spent())


func test_words_in_the_beds() -> void:
	_creek(7, ["kitchen_told", "vat_clean", "mill_asked", "books_seen"])
	game.record.story.act(["start:words"], game.record)
	_run(0.2)
	assert_false(Fighter.land.wet(Vector2(36, -49), 0.0))
	_stand(Vector3(36, 0, -47.8), 0.3)
	assert_false(game.nearby().is_empty())
	(game.nearby()["call"] as Callable).call()
	await _listen()
	assert_true(_flag("scrap_1"))


func test_home_with_the_news() -> void:
	_later(["barefeet", "suspects"], "blank", 7, THERE + ["kitchen_told", "vat_clean", "mill_asked", "books_seen"])
	_stand(Vector3(0, 0.4, 8), 0.5)
	await _listen()
	assert_true(_flag("paper_told"))
	assert_true(game.record.story.done.has("blank"))
	assert_true(game.record.story.tasks.has("accused"))
