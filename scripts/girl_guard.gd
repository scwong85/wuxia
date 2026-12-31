class_name GirlGuard
extends SetPiece
## The girl from the pier drags an oar that is twice as long as she is, and two men in gray offer to carry it. One of them keeps you busy,
## the other goes around you and reaches for it. Stay between them and the girl, and strike the hand that reaches.
##   "if"   "girl": [x, z]   "says": [[who, text], ...]   "ends": effects

const ROUND: float = 5.2
const REPELS: int = 7
const REACHES: float = 1.35  ## metres from her at which he has it in his hand
const TUGS: float = 1.7  ## seconds until it slips
const PACE: float = 2.9
const HIT: float = 2.9
const PUSH_WIDE: float = 1.7
const PUSH_IN: float = 0.8

var repelled: int = 0
var grip: int = 3
var begun: bool = false
var _girl: Person
var _oar: MeshInstance3D
var _men: Array[Person] = []
var _sways: PackedFloat32Array = [0.0, 0.0]
var _turns: PackedFloat32Array = [0.6, 3.6]
var _taker: int = 0
var _tug: float = 0.0
var _change: float = 0.0
var _push_at: Vector3 = Vector3.INF
var _pushes: float = 0.0
var _danger: Danger


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


func her() -> Vector3:
	return place(_about["girl"])


func tick(delta: float) -> void:
	if not on():
		if _girl != null:
			leave()
		return
	if _girl == null:
		if not _near(her(), 45.0):
			return
		_come()
	_girl.tick(delta)
	for i: int in 2:
		_men[i].tick(delta)
	if not begun:
		if _near(her(), 8.0):
			begun = true
			for line: Array in _about["before"]:
				_game.hud.caption(World.person(line[0])["name"] if line[0] != "" else "", line[1])
			_game.hud.announce("Keep them off the oar", "Stay between them and the girl. Strike the hand that reaches.")
		return
	if not _game.hero.alive():
		return
	_change += delta
	for i: int in 2:
		_sways[i] = maxf(_sways[i] - delta, 0.0)
		var one: Person = _men[i]
		if _sways[i] > 0.0:
			var out: Vector3 = (one.position - her()).normalized()
			one.position += Vector3(out.x, 0, out.z) * delta * 2.4
			continue
		var goal: Vector3
		if i == _taker and _change > 1.1:
			goal = her()
			if _in_the_way(one.position):  # around you
				var side: Vector3 = (her() - one.position).normalized().cross(Vector3.UP)
				goal = one.position + side * 2.0 + (her() - one.position).normalized() * 0.4
		else:
			_turns[i] += delta * (0.7 if i == 0 else -0.6)
			goal = her() + Vector3(cos(_turns[i]), 0, sin(_turns[i]) * 0.62) * ROUND
		var way: Vector3 = goal - one.position
		way.y = 0.0
		var near_her: bool = one.position.distance_to(her()) < REACHES
		if way.length() > 0.15 and not near_her:
			var next: Vector2 = Fighter.land.push_out(Fighter.flat(one.position + way.limit_length(PACE * delta)), 0.6, 0.3)
			one.position = Fighter.land.footing(next, 0.9)
		var clip: String = "talk" if near_her else "walk"
		if one.player.assigned_animation != clip:
			one.live(clip, 0.15)
		var look: Vector3 = her() - one.position
		one.face(Vector3(look.x, 0, look.z).normalized())
		if near_her and i == _taker:
			_tug += delta
			if _tug > TUGS:
				_tug = 0.0
				grip -= 1
				_game.impact.sound.play("contact_pole", 0.0, 0.7)
				_send_off(i)
				if grip <= 0:
					grip = 3
					repelled = maxi(repelled - 3, 0)
					_game.hud.caption("", "He almost had it. She sat down on it with her whole weight and bit him in the hand.", true)
	_push(delta)


func _in_the_way(from: Vector3) -> bool:
	var line: Vector3 = her() - from
	var along: float = clampf((_game.hero.position - from).dot(line) / maxf(line.length_squared(), 0.01), 0.0, 1.0)
	return along > 0.05 and (from + line * along).distance_to(_game.hero.position) < 1.3


## The one who does not reach keeps you busy.
func _push(delta: float) -> void:
	_pushes += delta
	if _push_at == Vector3.INF:
		if _pushes > 2.0 and _men[1 - _taker].position.distance_to(_game.hero.position) < 6.0 and _sways[1 - _taker] <= 0.0:
			_push_at = _game.hero.position
			_pushes = 0.0
	elif _pushes > PUSH_IN:
		if _game.hero.position.distance_to(_push_at) < PUSH_WIDE and _game.hero.leap == null:
			var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
			move["damage"] = _game.hero.most_health * 0.06
			move["unparryable"] = true
			HitResolver.settle(_game.hero, _game.hero, move, (_game.hero.position - _men[1 - _taker].position).normalized(), true)
		_push_at = Vector3.INF
		_pushes = 0.0
	var shown: Array[Dictionary] = []
	if _push_at != Vector3.INF:
		shown.append({"at": _push_at, "wide": PUSH_WIDE, "share": _pushes / PUSH_IN})
	_danger.show_all(shown)


func _send_off(i: int) -> void:
	_sways[i] = 1.5
	_tug = 0.0
	_change = 0.0
	_taker = 1 - i
	_men[i].play("broken", 0.08)


func did(what: String) -> void:
	if not begun or not on() or _girl == null or not what in ["strike", "strong"]:
		return
	var one: Person = _men[_taker]
	if _sways[_taker] > 0.0 or one.position.distance_to(_game.hero.position) > HIT or one.position.distance_to(her()) > ROUND - 0.4:
		return
	one.flash_white()
	_game.impact.sound.play("body_heavy", 0.0, 1.0)
	repelled += 1
	_send_off(_taker)
	var lines: Array = _about["says"]
	if repelled % 2 == 1 and (repelled - 1) / 2 < lines.size():
		var line: Array = lines[(repelled - 1) / 2]
		_game.hud.caption(World.person(line[0])["name"] if line[0] != "" else "", line[1], true)
	if repelled >= REPELS:
		var ends: Array = _about["ends"]
		leave()
		finish({"gives": ends})


func busy() -> bool:
	return on() and begun


func back() -> float:
	return 2.0


func status() -> String:
	return Words.say("Kept off: %d of %d   ·   Her grip: %d") % [repelled, REPELS, grip]


func trick() -> String:
	return "The mark is on the one who reaches for it. Stand in his way, and strike him when he comes."


func signs() -> Array[Dictionary]:
	if _girl == null or not on():
		return []
	if not begun:
		return [LeadMark.sign_over(her() + Vector3(0, 2.0, 0), "桨", "The girl from the pier")]
	var made: Array[Dictionary] = []
	if _sways[_taker] <= 0.0 and _change > 0.9:
		made.append({"at": _men[_taker].position + Vector3(0, 2.5, 0), "seal": "取", "ink": PaperTheme.SEAL, "text": "He reaches for the oar. Strike him", "always": true})
	return made


func _come() -> void:
	_girl = Person.new("Hero")
	_game.scenery.add_child(_girl)
	_girl.dress(Appearance.stranger(int(World.person("piergirl")["look"])), {}, Color("#8d8a80"))
	_girl.scale = Vector3.ONE * 0.7
	_girl.position = her()
	_girl.live("hold_low")
	_oar = make_oar()
	_game.scenery.add_child(_oar)
	_oar.position = her() + Vector3(0.35, 0.5, -0.9)
	_oar.rotation = Vector3(0.32, 0.1, 0)
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in 2:
		var one: Person = Visitors.gray(i)
		_game.scenery.add_child(one)
		one.position = her() + Vector3(1.5 if i == 0 else -1.5, 0, 0.3)
		one.live("hands_sleeves")
		_men.append(one)


static func make_oar() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.045, -0.045, -1.7), Vector3(0.045, 0.045, 1.0), Brushwork.WOOD, 0.9)
	paint.box(Vector3(-0.15, -0.025, -2.7), Vector3(0.15, 0.025, -1.6), Brushwork.PLANK, 0.9)
	return Carts._mesh_of(paint)


func leave() -> void:
	for one: Node3D in _men + ([_girl, _oar, _danger] if _girl != null else []):
		one.queue_free()
	_men.clear()
	_girl = null
	_danger = null
