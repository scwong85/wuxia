class_name NetWives
extends SetPiece
## Two sisters who mend nets, and throw them. Whoever is under a net when it comes down is caught, whoever that is; so one of them can be caught
## in the net of the other. More nets hang from racks, each on one rope.
##   "racks": [[x, z], ...], in front of each of which its net comes down   "ends": flag   "gives", "gear"

const FIRST: int = 254000  ## the tide counts the throws, two for each: one bit says who throws
const THROWS: int = 200
const RACKS: int = 254500  ## and one bit for each rack that has been cut
const EVERY: float = 5.2
const FLIES: float = 1.2  ## seconds in which one can step away
const WIDE: float = 2.4
const DROPS: float = 0.45
const REACH: float = 2.0
const CAUGHT: float = 5.0  ## seconds that one of the sisters needs to get out
const HELD_MS: float = 2600.0
const SLIPPERY: float = 0.45  ## the share of a blow that they feel, as long as they are free and there are two of them
const TANGLED: float = 2.2
const YARD: Vector2 = Vector2(9, 8)
const STUMBLES: float = 0.4  ## of all her posture that a net takes
const LIES: float = 4.0
const FROM: Array[float] = [3.0, 17.0]  ## metres between her and whom she throws at

var caught: int = 0
var cut: int = 0  ## racks
var _count: int = 0
var _wait: float = 2.0
var _nets: Array[Dictionary] = []  ## {node, from, to, left, all, lies}
var _under: Dictionary[Foe, float] = {}
var _racks: Array[MeshInstance3D] = []
var _danger: Danger
var _mark: Dictionary[Foe, LeadMark] = {}


func sisters() -> Array[Foe]:
	return band().foes.filter(func(foe: Foe) -> bool: return foe.alive() and not foe.waiting)


func is_caught(foe: Foe) -> bool:
	return _under.get(foe, 0.0) > 0.0


func rack(i: int) -> Vector3:
	return place(_about["racks"][i])


func drop(i: int) -> Vector3:
	return place([_about["racks"][i][0], float(_about["racks"][i][1]) + 2.3])


func tick(delta: float) -> void:
	if _racks.is_empty():
		if _near(place([0, 0]), 36.0):
			_build()
		return
	if _game.tide != _tide:
		if _game.tide >= FIRST and _game.tide < RACKS + (1 << _racks.size()):
			_follow(_game.tide)
		_tide = _game.tide
	_let_fly(delta)
	if spent():
		return
	if not _near(place([0, 0]), 26.0) and not fights():
		return
	if fights():
		_say("near", "", "“Is it him?” said the one on the left. “It's never him,” said the one on the right. “Throw it anyway.”")
	_keep_here(band().foes, -YARD, YARD)
	for foe: Foe in sisters():
		_under[foe] = maxf(_under.get(foe, 0.0) - delta, 0.0)
		foe.dull = TANGLED if is_caught(foe) else 1.0 if foe.state == Fighter.Kind.BROKEN or sisters().size() < 2 else SLIPPERY
		foe.hushed = _count == 0
		if is_caught(foe) != _mark.has(foe):
			if is_caught(foe):
				_mark[foe] = LeadMark.over(_game.scenery, foe)
			else:
				_mark[foe].away()
				_mark.erase(foe)
	for foe: Foe in _mark.keys():
		if not foe.alive():
			_mark[foe].away()
			_mark.erase(foe)
	if fights() and _game.shared.keeps():
		_wait -= delta
		if _wait <= 0.0:
			_throw()
	if fallen() > 0:
		_say("plain", "", trick())
	if band().paid:
		_say("over", "", "They sat down where they were, on the nets, one on each side, and began at once to look for the holes.")
		finish(_about)


## One of them who is free throws at the nearest hero, and it is mostly the other one who stands beside them.
func _throw() -> void:
	_wait = 0.4
	var all: Array[Foe] = band().foes
	for turn: int in all.size():
		var i: int = (_count + turn) % all.size()
		var she: Foe = all[i]
		if not she.alive() or is_caught(she) or she.state != Fighter.Kind.FREE and she.state != Fighter.Kind.ATTACK:
			continue
		var at: Fighter = _whom(she)
		if at == null:
			continue
		_wait = EVERY
		_go_to(FIRST + posmod(_count + 1, THROWS) * 2 + i)
		return


func _whom(she: Foe) -> Fighter:
	var found: Fighter = null
	for who: Fighter in _heroes():
		var far: float = who.position.distance_to(she.position)
		if far > FROM[0] and far < FROM[1] and (found == null or far < found.position.distance_to(she.position)):
			found = who
	return found


func _follow(tide: int) -> void:
	super(tide)
	if tide >= RACKS:
		for i: int in _racks.size():
			if (tide - RACKS) & (1 << i) != 0 and cut & (1 << i) == 0:
				cut |= 1 << i
				_fall(i)
		return
	_count = maxi((tide - FIRST) / 2, 1)
	var who: int = (tide - FIRST) % 2
	if who >= band().foes.size():
		return
	var she: Foe = band().foes[who]
	var at: Fighter = _whom(she)
	if at == null:
		return
	she.face(at.position - she.position)
	if she.mine and she.state == Fighter.Kind.FREE:
		she.play("spear_sweep", 0.1)
	_game.impact.sound.play("swap", 1.0, 0.8)
	_fly(she.position + Vector3(0, 1.6, 0), at.position, FLIES)


func _fall(i: int) -> void:
	_racks[i].get_child(0).queue_free()
	_game.impact.sound.play("swap", 2.0, 0.6)
	_fly(rack(i) + Vector3(0, 2.6, 0), drop(i), DROPS)


func _fly(from: Vector3, to: Vector3, takes: float) -> void:
	var node: MeshInstance3D = CellarRoom.made_of(_net())
	_game.scenery.add_child(node)
	node.position = from
	node.scale = Vector3.ONE * 0.25
	_nets.append({"node": node, "from": from, "to": to, "left": takes, "all": takes, "lies": LIES})


func _let_fly(delta: float) -> void:
	var shown: Array[Dictionary] = []
	for one: Dictionary in _nets.duplicate():
		var node: MeshInstance3D = one["node"]
		if float(one["left"]) > 0.0:
			one["left"] = float(one["left"]) - delta
			var share: float = clampf(1.0 - float(one["left"]) / float(one["all"]), 0.0, 1.0)
			node.position = (one["from"] as Vector3).lerp(one["to"], share) + Vector3(0, sin(share * PI) * 2.4, 0)
			node.scale = Vector3.ONE * lerpf(0.25, 1.0, share)
			node.rotation.y += delta * 3.0
			shown.append({"at": one["to"], "wide": WIDE, "share": share})
			if float(one["left"]) <= 0.0:
				node.position = one["to"]
				_come_down(one["to"])
		else:
			one["lies"] = float(one["lies"]) - delta
			if float(one["lies"]) <= 0.0:
				node.queue_free()
				_nets.erase(one)
	_danger.show_all(shown)


func _come_down(at: Vector3) -> void:
	_game.impact.sound.play("body_heavy", 0.0, 1.3)
	for foe: Foe in sisters():
		if Fighter.flat(foe.position - at).length() < WIDE + 0.4:
			caught += 1
			_under[foe] = CAUGHT
			if _game.shared.keeps():
				if foe.posture.add(foe.posture.most * STUMBLES):
					foe.break_open()
				else:
					foe.be_held(Power.Hold.THREAD, CAUGHT * 1000.0)
			_say("caught%d" % mini(caught, 2), "", ["“That's me!” said the net. “That's me in here, you silly goose!”", "“You did that on purpose,” said the net. “I did not,” said her sister. “Last week you did.”"][mini(caught, 2) - 1])
	var hero: Fighter = _game.hero
	if hero.alive() and hero.leap == null and Fighter.flat(hero.position - at).length() < WIDE - 0.2 and hero.state != Fighter.Kind.DODGE:
		hero.be_held(Power.Hold.THREAD, HELD_MS * (0.5 if not _said.has("held") else 1.0))
		_say("held", "", "It came down over you like cold wet hair, and it had weights in it. The more you pulled, the more of it there was.")


func at_hand() -> Dictionary:
	if spent() or _racks.is_empty() or not _game.hero.alive():
		return {}
	for i: int in _racks.size():
		if cut & (1 << i) == 0 and rack(i).distance_to(_game.hero.position) < REACH:
			return {"text": Words.say("Cut the net loose   ·   she's under it" if _below(i) else "Cut the net loose"), "call": func() -> void: _go_to(RACKS + (cut | 1 << i))}
	return {}


func _below(i: int) -> bool:
	return sisters().any(func(foe: Foe) -> bool: return Fighter.flat(foe.position - drop(i)).length() < WIDE)


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if spent() or _racks.is_empty() or not fights():
		return made
	for foe: Foe in sisters():
		if is_caught(foe):
			made.append(LeadMark.sign_over(foe.position + Vector3(0, 2.4, 0), "网", "In the net! Strike her!"))
	for i: int in _racks.size():
		if cut & (1 << i) == 0:
			made.append(LeadMark.sign_over(rack(i) + Vector3(0, 3.0, 0), "割", "Now!") if _below(i) else {"at": rack(i) + Vector3(0, 3.0, 0), "seal": "网", "ink": PaperTheme.INK, "text": ""})
	return made


func busy() -> bool:
	return not spent() and fights()


func status() -> String:
	return Words.say("Caught in their own nets: %d") % caught


func trick() -> String:
	return "A net catches whoever is under it. Stay close to one of them, and step away when the other one throws. If you're caught, keep pressing attack."


func back() -> float:
	return 3.0


## A round net with weights along its edge.
static func _net() -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	var line: Color = Color("5d6f6a")
	for i: int in 9:
		var off: float = -WIDE + 0.25 + i * (WIDE * 2.0 - 0.5) / 8.0
		var half: float = sqrt(maxf(WIDE * WIDE - off * off, 0.0))
		paint.box(Vector3(off - 0.025, 0.05, -half), Vector3(off + 0.025, 0.09, half), line, 0.0)
		paint.box(Vector3(-half, 0.06, off - 0.025), Vector3(half, 0.10, off + 0.025), line, 0.0)
	for i: int in 14:
		var turn: float = TAU * i / 14.0
		paint.box(Vector3(cos(turn) * WIDE - 0.08, 0, sin(turn) * WIDE - 0.08), Vector3(cos(turn) * WIDE + 0.08, 0.15, sin(turn) * WIDE + 0.08), Brushwork.DARK, 0.0)
	return paint


func _build() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in _about["racks"].size():
		var paint: Brushwork = Brushwork.new()
		for side: float in [-1.7, 1.7]:
			paint._cone(Vector3(side, 0, 0), 0.09, Vector3(side * 0.94, 2.8, 0), 0.07, Brushwork.WOOD, 6)
		paint._cone(Vector3(-1.9, 2.7, 0), 0.06, Vector3(1.9, 2.7, 0), 0.06, Brushwork.PLANK, 6)
		_racks.append(CellarRoom.made_of(paint))
		_game.scenery.add_child(_racks[i])
		_racks[i].position = rack(i)
		var hung: Brushwork = Brushwork.new()
		for k: int in 11:
			hung.box(Vector3(-1.5 + k * 0.3 - 0.02, 0.5 + 0.35 * absf(sin(k * 1.3)), -0.03), Vector3(-1.5 + k * 0.3 + 0.02, 2.68, 0.03), Color("5d6f6a"), 0.0)
		for k: int in 7:
			hung.box(Vector3(-1.55, 0.85 + k * 0.28, -0.025), Vector3(1.55, 0.89 + k * 0.28, 0.025), Color("5d6f6a"), 0.0)
		_racks[i].add_child(CellarRoom.made_of(hung))


func leave() -> void:
	for one: Dictionary in _nets:
		(one["node"] as Node3D).queue_free()
	for one: LeadMark in _mark.values():
		one.away()
	for one: Node3D in _racks + ([_danger] if _danger != null else []):
		one.queue_free()
	_nets.clear()
	_mark.clear()
	_racks.clear()
	_under.clear()
	_danger = null
	cut = 0
	_count = 0
	_tide = 0
