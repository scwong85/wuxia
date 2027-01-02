extends "res://tests/integration/chapter_three.gd"
## Four Roofs: the eave that is quiet, and the man who cuts moves out of people.

const BEFORE: Array = ["barefeet", "suspects", "blank", "accused"]
const PLACED: Array = ["tonight_told", "at0_pebble", "at1_mo", "at2_shuang", "at3_zhu"]


func _roofs(step: int, flags: Array = PLACED, school: String = "qingyan") -> void:
	_later(BEFORE, "fourroofs", step, flags, school)
	game.walk_to("rain", "library")
	_run(0.3)


func _until(so: Callable, seconds: float) -> bool:
	for i: int in ceili(seconds / 0.1):
		if so.call():
			return true
		game.hero.health = game.hero.most_health
		game.learned.close()
		_run(0.1)
	return so.call()


func test_who_stands_where() -> void:
	_later(BEFORE, "fourroofs", 0)
	game.walk_to("library", "cliff")
	_stand(Vector3(0, 0, 9), 0.5)
	await _listen(0)
	assert_true(_flag("tonight_told"))
	assert_true(_flag("at0_pebble"))
	assert_true(_flag("at1_mo"), "whoever has a place is not asked again")
	assert_true(_flag("at2_shuang"))
	assert_true(_flag("at3_zhu"))
	_run(0.5)
	assert_eq(game.area(), "rain")


func test_the_hen_teaches_the_rain() -> void:
	_roofs(1, PLACED, "wudeng")
	var roofs: FourRoofs = _play(FourRoofs)
	assert_eq(roofs.part, 0)
	assert_gt(game.hero.position.y, 3.0, "set down on the roof, not in the house")
	assert_true(_until(func() -> bool: return not roofs.signs().is_empty(), 6.0), "a gold ring")
	assert_true(roofs.quiet(10))
	roofs.did("strike")
	assert_eq(roofs.struck, 0, "too far away")
	_stand(roofs.eave(10), 0.1)
	assert_gt(game.hero.position.y, 3.0, "one can stand on an eave")
	roofs.did("strike")
	_run(0.2)
	assert_true(_flag("rain_learned"))
	assert_false(game.record.art("tingyu").is_empty())
	assert_true(_until(func() -> bool: return roofs.part == 1, 6.0))


func test_every_eave_carries_somebody() -> void:
	_roofs(1, PLACED + ["rain_learned"])
	var roofs: FourRoofs = _play(FourRoofs)
	for i: int in 12:
		_stand(roofs.eave(i), 0.3)
		assert_lt(Fighter.flat(game.hero.position).distance_to(Fighter.flat(roofs.eave(i))), 0.8, "eave %d" % i)
		assert_gt(game.hero.position.y, 3.0)


func test_three_watches_if_somebody_listens() -> void:
	_roofs(1, PLACED + ["rain_learned", "luo_asked"])
	var roofs: FourRoofs = _play(FourRoofs)
	for i: int in 3000:
		if roofs.spent():
			break
		for j: int in roofs._there():
			game.hero.position = roofs.eave(roofs._plans[j]["eave"])
			roofs.did("strike")
			break
		for b: int in roofs.bands():
			for foe: Foe in roofs.band(b).foes.duplicate():
				if foe.alive() and foe.leap == null:
					foe.health = 0.0
					foe.fall()
					Events.felled.emit(foe)
		game.hero.health = game.hero.most_health
		_run(0.1)
	assert_true(roofs.spent())
	assert_eq(roofs.lost, 0)
	assert_true(_flag("roofs_whole"))
	assert_true(_flag("roofs_held"))


func test_the_right_pupils_hear_half_of_them() -> void:
	for right: bool in [true, false]:
		_roofs(1, (PLACED if right else ["tonight_told", "at0_mo", "at1_pebble", "at2_zhu", "at3_shuang"]) + ["rain_learned"])
		var roofs: FourRoofs = _play(FourRoofs)
		_until(func() -> bool: return roofs.part == 1, 2.0)
		_until(func() -> bool: return roofs.part == 2, 80.0)
		assert_eq(roofs.caught > 0, right)
		assert_eq(roofs.caught + roofs.lost, FourRoofs.MEN[1])


func _ruler() -> RulerFight:
	_roofs(2, PLACED + ["rain_learned", "roofs_held", "ruler_comes"])
	var fight: RulerFight = _play(RulerFight)
	_stand(fight.place([-3, 1]) + Vector3(0, 7, 0), 0.2)
	_until(func() -> bool: return fight.fights() and fight._tide >= RulerFight.FIRST, 5.0)
	return fight


func test_he_cuts_moves_out_and_they_come_back() -> void:
	var fight: RulerFight = _ruler()
	assert_true(fight.busy())
	var hero: Fighter = game.hero
	assert_true(_until(func() -> bool: return fight.now == RulerFight.Now.MEASURES, 6.0))
	assert_false(fight._on_line(hero.position), "the first one goes past")
	_until(func() -> bool: return fight.turn > 1 and fight.now == RulerFight.Now.MEASURES, 12.0)
	var line: Dictionary = fight._lines[0]
	_until(func() -> bool:
		hero.position = Vector3(line["at"].x, hero.position.y, line["at"].y)
		return fight.now == RulerFight.Now.CUTS, 3.0)
	assert_eq(Array(hero.cut), ["strong"])
	hero.press("strong", game.now)
	assert_true(hero.buffer.is_empty(), "the button is blank")
	hero.press("light", game.now)
	assert_false(hero.buffer.is_empty(), "never the plain attack")
	_until(func() -> bool:
		if not fight._lines.is_empty() and fight.now == RulerFight.Now.MEASURES:
			hero.position = Vector3(fight.middle().x - 9.0, hero.position.y, fight.middle().y)
			if fight._on_line(hero.position):
				hero.position.z += 3.0
		return fight.now == RulerFight.Now.GOLD, 30.0)
	assert_eq(fight.now, RulerFight.Now.GOLD)
	hero.position = fight.man().position + Vector3(-1.2, 0, 0)
	fight.did("strike")
	_run(0.1)
	assert_true(hero.cut.is_empty())
	assert_eq(fight.now, RulerFight.Now.OPEN)
	assert_eq(fight.man().state, Fighter.Kind.BROKEN)


func test_the_far_end_of_the_roof_belongs_to_the_fight() -> void:
	var fight: RulerFight = _ruler()
	var last: int = 0
	var began_anew: int = 0
	for i: int in 130:
		game.hero.position = Vector3(fight.middle().x - 10.5, game.hero.position.y, fight.middle().y)
		_run(0.1)
		began_anew += int(fight.turn < last or not fight.fights())
		last = fight.turn
	assert_gt(last, 0)
	assert_eq(began_anew, 0, "he neither gives up nor starts anew")


func test_a_lost_move_comes_back_by_itself() -> void:
	var fight: RulerFight = _ruler()
	game.hero.cut.append("ultimate")
	fight._left["ultimate"] = 1.0
	_run(1.3)
	assert_true(game.hero.cut.is_empty())
	game.hero.cut.append("swap")
	game.walk_to("library", "rain")
	_run(0.3)
	assert_true(game.hero.cut.is_empty(), "nobody takes that home")


func test_he_is_a_young_man_again() -> void:
	var fight: RulerFight = _ruler()
	for i: int in 3:
		var he: Foe = fight.man()
		fight._go_to(fight._code(fight.stage, fight.turn, RulerFight.Now.GOLD))
		game.hero.position = he.position + Vector3(-1.2, 0, 0)
		fight.did("strike")
		_run(0.2)
		he.receive(game.hero, StyleData.find_move("foe_axe.split").merged({"finisher": true}, true), Vector3.BACK)
		_run(0.4)
		assert_eq(fight.stage, mini(i + 1, 2))
	assert_true(fight.over)
	await _listen()
	assert_true(_flag("ruler_down"))
	_run(0.5)
	assert_eq(game.area(), "library")
	_stand(Vector3(0, 0, 9), 0.5)
	await _listen()
	assert_true(_flag("dujian_home"))
	assert_true(game.record.story.done.has("fourroofs"))
	assert_true((game.record.gear + game.record.worn.values()).any(func(one: Dictionary) -> bool: return one.get("base", "") == "hush"))


func test_hush() -> void:
	_roofs(1)
	var made: Power = Power.unpack(PackedFloat32Array([1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4]))
	assert_eq(made.hush, 4.0)
	assert_eq(made.pack().size(), 14)
	var foe: Foe = Foe.make("cutter", 1, 1)
	game.add_foe(foe)
	foe.position = game.hero.position + Vector3(0, 0, 1.5)
	foe.face(Vector3.BACK)
	foe.meets(game.hero, StyleData.find_move("foe_axe.split"), made)
	assert_gt(foe.muted, 3.0, "from behind")
	foe.muted = 0.0
	foe.face(Vector3.FORWARD)
	foe.meets(game.hero, StyleData.find_move("foe_axe.split"), made)
	assert_eq(foe.muted, 0.0)
