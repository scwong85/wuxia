class_name VatFight
extends JumpingLead
## The paper mill. First one great sheet hangs over the yard, and everybody stares at it until somebody cuts it. Then the vatman lifts sheet after
## sheet out of his vat, and each clean one takes hold of a group of his people. He holds his screen before him and hardly feels a blow.
## Whoever turns the gates so that the muddy water runs into his vat ruins the sheet: everybody wakes, and he stands there and can't believe it.
## He has three vats, and each time the water has to come another way.   "sheet": [x, z] of the great one   "vats": [[x, z], ...]   "lines": [[x, z], ...] where the sheets hang
##   "gates": [[x, z, what it is], ...]   "ways": for each of the five parts the gates that have to be turned   "seen", "cut": flags   "who": the companion

const FIRST: int = 243000
const VAT_OF: PackedInt32Array = [0, 0, 1, 1, 2]  ## at which of the vats he stands in each of the five parts
const CYCLE: float = 10.0  ## seconds from one sheet to the next
const QUICK: float = 1.6  ## when the mud has just come
const OPEN: float = 7.5  ## seconds that he stands there amazed
const SCREEN: float = 1.0  ## the share of a blow that he feels behind it: his people are in the way, and that is enough
const AMAZED: float = 0.5
const HANDS: int = 3  ## people to a sheet
const SAFE: float = 9.0
const GATE: float = 2.3
const CUTS: float = 3.0
const PAPER: Color = Color("f7f4ea")
const MUD: Color = Color("8a6a3c")
const GROUPS: int = 3

var stage: int = 0
var mask: int = 0
var held_by: int = 0  ## which groups look at a sheet, one bit for each
var amazed: bool = false
var _time: float = 0.0
var _dip: float = 1.2
var _open_for: float = 0.0
var _great: MeshInstance3D = null
var _sheets: Array[MeshInstance3D] = []
var _torn: PackedInt32Array = [0, 0, 0]
var _brown: MeshInstance3D = null
var _vats: Array[MeshInstance3D] = []
var _gates: Array[Node3D] = []
var _pour: MeshInstance3D = null
var _screen: MeshInstance3D = null
var _built: bool = false
var _next_group: int = 0
var _hits: int = 0


func times() -> int:
	return SEATS


func man() -> Foe:
	for foe: Foe in band().foes:
		if foe.about.get("id", "") == "vatman":
			return foe
	return null


func _group(g: int) -> Array[Foe]:
	return band().foes.filter(func(foe: Foe) -> bool: return foe.about.get("id", "") == "millhand" and (foe.number - band().first - 1) / HANDS % GROUPS == g)


## A clean sheet hangs there, so there is something to be spoilt.
func _clean() -> bool:
	return busy() and not amazed and held_by != 0


func _way() -> Array:
	return _about["ways"][stage]


func _full() -> int:
	return (1 << _way().size()) - 1


func busy() -> bool:
	return not over and fights()


func back() -> float:
	return 4.5


func status() -> String:
	if not busy():
		return ""
	if amazed:
		return Words.say("The sheet is brown! Now!")
	return Words.say("Muddy water into his vat: %d of %d gates") % [_turned(), _way().size()]


func _turned() -> int:
	var count: int = 0
	for i: int in _way().size():
		count += int(mask & (1 << i) != 0)
	return count


func trick() -> String:
	return "Turn the gates with the gold on them. The muddy water spoils his paper, everybody wakes, and he stands open."


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if _great_hangs():
		if place(_about["sheet"]).distance_to(_game.hero.position) < 16.0 and _game.record.story.flags.has(str(_about["seen"])):
			made.append({"at": place(_about["sheet"]) + Vector3(0, 2.6, 0.6), "seal": "裁", "ink": PaperTheme.SEAL, "text": "Cut it", "always": true})
		return made
	if not _clean():
		return made
	for i: int in _way().size():
		if mask & (1 << i) == 0:
			made.append(LeadMark.sign_over(_gate(i) + Vector3(0, 2.7, 0), "闸", _about["gates"][int(_way()[i])][2]))
	return made


func _gate(i: int) -> Vector3:
	return place(_about["gates"][int(_way()[i])])


func _great_hangs() -> bool:
	return not _game.record.story.flags.has(str(_about["cut"]))


func did(what: String) -> void:
	if not what in ["strike", "strong", "ultimate", "chain"]:
		return
	if _great_hangs():
		if _game.record.story.flags.has(str(_about["seen"])) and place(_about["sheet"]).distance_to(_game.hero.position) < 6.5 and absf(_game.hero.position.z - place(_about["sheet"]).z) < 3.4:
			_cut_the_great()
		return
	if not busy():
		return
	for g: int in GROUPS:
		if held_by & (1 << g) != 0 and place(_about["lines"][g]).distance_to(_game.hero.position) < CUTS:
			_torn[g] += 1
			_game.impact.sound.play("swing_blade", -2.0, 1.5)
			if _torn[g] >= 3:
				_go_to(_sign(stage, mask, held_by & ~(1 << g), false))
			return


func _cut_the_great() -> void:
	_game.impact.sound.play("shatter", 0.0, 0.6)
	_game.camera.kick(Vector3.DOWN, 0.7)
	if _great != null:
		var fall: Tween = _great.create_tween()
		fall.tween_property(_great, "scale", Vector3(1.0, 0.03, 1.0), 0.5).set_ease(Tween.EASE_IN)
	_game._after_talk(_game.record.story.act(["flag:" + str(_about["cut"]), "scene:" + str(_about["cut"])], _game.record))


func at_hand() -> Dictionary:
	if not _clean() or not _game.hero.alive():
		return {}
	for i: int in _way().size():
		if mask & (1 << i) == 0 and _gate(i).distance_to(_game.hero.position) < GATE:
			return {"text": Words.say("Turn the gate"), "call": func() -> void: _go_to(_sign(stage, mask | (1 << i), held_by, false))}
	return {}


# --- Every frame

func tick(delta: float) -> void:
	if over and not _built:
		return
	if not _built and _near(place([0, 0]), 42.0):
		_build()
	var yan: Follower = companion(_about["who"])
	if yan != null:
		yan.kneels = place([float(_about["sheet"][0]) + 1.6, float(_about["sheet"][1]) + 5.0]) if _great_hangs() and _game.record.story.flags.has(str(_about["seen"])) else Vector3.INF
	if over:
		return
	var he: Foe = man()
	if not fights() or he == null:
		if _tide >= FIRST:
			_begin_anew()
		return
	if _game.tide != _tide and _game.tide >= FIRST and _game.tide < FIRST + 1000:
		_follow(_game.tide)
	if _tide < FIRST and _game.shared.keeps():
		_game.hud.announce("Forty years at the same vat", "The muddy water spoils his paper. Turn the gate with the gold on it.")
		_go_to(_sign(0, 0, 0, false))
	_time += delta
	he.sung = true
	he.keeps = 1.0 - float(stage + 1) / VAT_OF.size()
	he.dull = AMAZED if amazed else SCREEN
	he.ground = Rect2(middle() + Vector2(-14.0, -10.0), Vector2(28.0, 22.0))
	he.hushed = _time < SAFE
	for g: int in GROUPS:
		_keep_here(_group(g), Vector2(-15.5, -11.5), Vector2(15.5, 13.0))
		for foe: Foe in _group(g):
			foe.sung = true
			foe.hushed = _time < SAFE
			if held_by & (1 << g) == 0 and foe.alive():
				foe.fall()
	if amazed and he.alive() and not he.worn and he.state != Fighter.Kind.BROKEN:
		he.break_open()
	if _screen == null:
		_give_screen(he)
	if fallen() > 0:
		_say("plain", _about["who"], "The vat! Make it dirty!")
	_comment()
	if _game.shared.keeps():
		_lead(he, delta)


func _comment() -> void:
	_say("first", "", _about["say"]["first"])
	if _time > 13.0:
		_say("eyes", _about["who"], _about["say"]["eyes"])
	var he: Foe = man()
	if he != null and not amazed and he.scratches >= 10:
		_say("screen", "", _about["say"]["screen"])
	if he != null and he.scratches >= 34:
		_say("dirty", _about["who"], "The vat! Make it dirty!")


func _lead(he: Foe, delta: float) -> void:
	if not he.alive():
		_go_to(FIRST + 999)
		return
	if he.worn:
		he.worn = false
		if stage < VAT_OF.size() - 1:
			_go_to(_sign(stage + 1, 0, 0, false))
			return
	if amazed:
		_open_for -= delta
		if _open_for <= 0.0:
			_dip = 2.5
			_go_to(_sign(stage, 0, held_by, false))
		return
	_dip -= delta
	if _dip > 0.0:
		return
	_dip = CYCLE
	if mask == _full():
		_open_for = OPEN
		_go_to(_sign(stage, mask, 0, true))
		return
	for i: int in GROUPS:
		var g: int = (_next_group + i) % GROUPS
		if held_by & (1 << g) == 0:
			_next_group = g + 1
			_go_to(_sign(stage, mask, held_by | (1 << g), false))
			return
	for g: int in GROUPS:  # whoever of them has been struck down gets up again
		_take_hold(g)


func _sign(at_stage: int, gates: int, groups: int, open: bool) -> int:
	return FIRST + 1 + ((at_stage * 8 + gates) * 8 + groups) * 2 + int(open)


func _follow(tide: int) -> void:
	_tide = tide
	if tide == FIRST + 999:
		_wake(band())
		return
	var code: int = tide - FIRST - 1
	var open: bool = code % 2 == 1
	var groups: int = code / 2 % 8
	var gates: int = code / 16 % 8
	var next: int = code / 128
	if next != stage:
		var moves_on: bool = VAT_OF[next] != VAT_OF[stage]
		stage = next
		if man() != null:
			man()._since_broken = INF  # one great blow is one part, and no more
		if moves_on:
			_game.hud.announce("He goes to the next vat", "This one is fed another way. Look for the gold.")
		else:
			_say("anew", "", _about["say"]["anew"])
		_dip = 3.0
		_game.impact.sound.play("splash", 0.0, 0.5)
	if gates != mask:
		if gates > mask:
			_game.impact.sound.play("swap", 2.0, 0.6)
			_game.impact.sound.play("splash", -2.0, 0.5)
			_game.hero.show_art("quake", _game.hero.position, Vector3.BACK, 0.5)
		mask = gates
		if mask == _full():
			_dip = minf(_dip, QUICK)
			_say("mud", "", _about["say"]["mud"])
	if open and not amazed:
		amazed = true
		_brown.visible = true
		_brown.position = place(_about["vats"][VAT_OF[stage]]) + Vector3(0, 0, 0.9)
		_game.impact.sound.play("finisher")
		_say("amazed", "vatman", _about["say"]["amazed"])
		_game.hud.announce("The sheet is brown", "There's nothing on it. He can't believe it. Strike him now!")
		_reel()
		man().scratches = 0
	elif not open:
		if amazed:
			_say("anew", "", _about["say"]["anew"])
		amazed = false
		_brown.visible = false
	for g: int in GROUPS:
		var was: bool = held_by & (1 << g) != 0
		var now: bool = groups & (1 << g) != 0
		if now and not was:
			_take_hold(g)
		elif was and not now:
			_let_go(g)
	held_by = groups
	_show()


func _take_hold(g: int) -> void:
	_torn[g] = 0
	_game.impact.sound.play("splash", -3.0, 1.3)
	for foe: Foe in _group(g):
		if not foe.alive():
			foe.rise()
			band().fallen.erase(foe.number - band().first)


func _let_go(g: int) -> void:
	_game.impact.sound.play("parry", -2.0, 1.2)
	for foe: Foe in _group(g):
		if foe.alive():
			foe.fall()


func _wake(all: Band) -> void:
	_clear_sheets()
	super(all)


func _begin_anew() -> void:
	stage = 0
	mask = 0
	held_by = 0
	amazed = false
	_time = 0.0
	_dip = 1.2
	_next_group = 0
	_torn = [0, 0, 0]
	super()
	var he: Foe = man()
	if he != null:
		he.keeps = 0.0
		he.worn = false
	if _built:
		_show()


# --- How it looks

func _show() -> void:
	for g: int in GROUPS:
		_sheets[g].visible = held_by & (1 << g) != 0 and not over
	_pour.visible = mask == _full() and not over
	_pour.position = place(_about["vats"][VAT_OF[stage]]) + Vector3(0, 0, -1.5)
	for i: int in _gates.size():
		var board: Node3D = _gates[i].get_child(0)
		var place_in: int = _way().map(func(one: Variant) -> int: return int(one)).find(i)
		board.position.y = 0.95 if place_in >= 0 and mask & (1 << place_in) != 0 else 0.0


func _build() -> void:
	_built = true
	var frame: Callable = func(wide: float, high: float, paint: Color) -> Brushwork:
		var made: Brushwork = Brushwork.new()
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(side * (wide + 0.12) - 0.07, 0, -0.07), Vector3(side * (wide + 0.12) + 0.07, high + 0.25, 0.07), Brushwork.WOOD)
		made.box(Vector3(-wide - 0.2, high + 0.1, -0.05), Vector3(wide + 0.2, high + 0.2, 0.05), Brushwork.WOOD)
		made.box(Vector3(-wide, 0.35, -0.02), Vector3(wide, high + 0.1, 0.02), paint)
		return made
	if _great_hangs():
		_great = _node((frame.call(3.6, 5.2, PAPER) as Brushwork))
		_great.position = place(_about["sheet"])
	for g: int in GROUPS:
		var sheet: MeshInstance3D = _node((frame.call(1.3, 2.3, PAPER) as Brushwork))
		sheet.position = place(_about["lines"][g])
		sheet.visible = false
		_sheets.append(sheet)
	_brown = _node((frame.call(1.1, 1.9, MUD.lightened(0.15)) as Brushwork))
	_brown.visible = false
	for one: Array in _about["vats"]:
		var vat: Brushwork = Brushwork.new()
		vat.box(Vector3(-1.5, 0, -0.9), Vector3(1.5, 0.95, 0.9), Brushwork.PLANK)
		vat.box(Vector3(-1.32, 0.95, -0.72), Vector3(1.32, 0.97, 0.72), Color("dfe4dc"), 0.3)
		var node: MeshInstance3D = _node(vat)
		node.position = place(one)
		_vats.append(node)
	var mud: Brushwork = Brushwork.new()
	mud.box(Vector3(-0.3, 0.9, -2.4), Vector3(0.3, 1.05, 0.9), MUD, 0.4)
	mud.box(Vector3(-1.3, 0.98, 0.85), Vector3(1.3, 1.0, 2.2), MUD, 0.2)
	_pour = _node(mud)
	_pour.visible = false
	for one: Array in _about["gates"]:
		var gate: MeshInstance3D = _node(Sluices._gate_paint())
		gate.position = place(one)
		var plank: Brushwork = Brushwork.new()
		plank.box(Vector3(-0.72, 0.1, -0.06), Vector3(0.72, 1.15, 0.06), Brushwork.PLANK)
		gate.add_child(CellarRoom.made_of(plank))
		_gates.append(gate)


func _node(paint: Brushwork) -> MeshInstance3D:
	var made: MeshInstance3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(made)
	return made


## The screen takes the place of a weapon in his hands.
func _give_screen(he: Foe) -> void:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.62, -0.5, 0.0), Vector3(0.62, 0.5, 0.05), Color("cdbd86"))
	for side: float in [-1.0, 1.0]:
		paint.box(Vector3(side * 0.66 - 0.05, -0.56, -0.03), Vector3(side * 0.66 + 0.05, 0.56, 0.08), Brushwork.WOOD)
	for i: int in 7:
		paint.box(Vector3(-0.62, -0.45 + i * 0.14, 0.05), Vector3(0.62, -0.43 + i * 0.14, 0.06), Brushwork.PLANK, 0.0)
	_screen = CellarRoom.made_of(paint)
	he.add_child(_screen)
	if he.held != null:
		he.held.visible = false
	_screen.position = Vector3(0, 1.15, 0.62)


func _clear_sheets() -> void:
	for one: MeshInstance3D in _sheets:
		one.visible = false
	if _brown != null:
		_brown.visible = false
		_pour.visible = false
	if is_instance_valid(_screen):
		_screen.visible = false


func leave() -> void:
	super()
	for one: Node3D in _sheets + _vats + _gates + [_great, _brown, _pour]:
		if is_instance_valid(one):
			one.queue_free()
	_sheets.clear()
	_vats.clear()
	_gates.clear()
	_built = false
	_screen = null
	_great = null
