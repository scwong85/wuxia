class_name LuoFight
extends SetPiece
## Big Luo before his tent, with his men in a ring around the two of them. They do nothing until he orders it, and before every order the flag goes up.
##   盾  six shields come between, and he feels a fifth of every blow
##   箭  the archers shoot at the ground where the hero stands
##   围  the ring closes, and whoever is not near the middle gets a spear in the back
## Whoever strikes down the one with the flag in time turns the order round: they all do the wrong thing, and Luo stands open.
## When he has little left the flag lies in the grass. Whoever picks it up gives the last order.
##   "yard": metres from the middle to the ring   "scene", "met": how it begins   "cliff": a flag; then the first order goes wrong by itself
##   "soup": a flag; without it somebody brings him a bowl of soup

enum Part { QUIET, FLAG, OBEY, WRONG }
enum Order { SHIELDS, ARROWS, CLOSE }

const ORDERS: Array[Order] = [Order.SHIELDS, Order.ARROWS, Order.CLOSE, Order.ARROWS, Order.SHIELDS, Order.CLOSE]
const SEALS: PackedStringArray = ["盾", "箭", "围"]
const MEN: int = 20
const SHIELDS: int = 6
const QUIET_FOR: float = 4.2
const FLAG_FOR: float = 5.4
const FIRST_FLAG: float = 10.0  ## he is still talking
const OBEY_FOR: PackedFloat32Array = [9.0, 7.2, 7.5]
const WRONG_FOR: float = 3.2
const FLOORS: PackedFloat32Array = [0.78, 0.56, 0.35, 0.15]
const BEHIND_SHIELDS: float = 0.2
const TOUGH: float = 0.55  ## the share of a blow that he feels as long as nothing has gone wrong
const VOLLEY: float = 1.05
const FALLS_IN: float = 1.0  ## seconds from the shadow to the arrows
const ARROWS_WIDE: float = 2.0
const CLOSED: float = 5.6
const PRICKS: float = 0.9
const FLAG_REACH: float = 2.6
const STANDS_FOR: float = 9.0
const LAST: int = 100001
const STAND: int = 100002
const DONE: int = 100003
const COMES: float = 9.5  ## metres from the middle at which it begins
const PACE: float = 4.6

var part: Part = Part.QUIET
var number: int = 0  ## of the order
var step: int = 0  ## in FLOORS
var last: bool = false
var standing: bool = false
var over: bool = false
var held: float = 0.0  ## seconds in this part
var turned_round: int = 0  ## orders that went wrong
var _men: Array[Person] = []
var _spots: Array[Vector3] = []
var _flag: Node3D
var _mark: LeadMark = null
var _danger: Danger
var _falling: Array[Dictionary] = []
var _next_volley: float = 0.0
var _pricked: float = 0.0
var _asked: bool = false
var _lies: Vector3
var _soup: bool = false


func centre() -> Vector3:
	return place([0, 0])


func yard() -> float:
	return float(_about["yard"])


func order() -> Order:
	return ORDERS[number % ORDERS.size()]


func luo() -> Foe:
	return _kind("luo")


func bearer() -> Foe:
	return _kind("flagman")


func _kind(id: String) -> Foe:
	for foe: Foe in band().foes:
		if foe.about.get("id", "") == id:
			return foe
	return null


func on() -> bool:
	return not over and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return on() and fights()


func back() -> float:
	return 3.5


func status() -> String:
	if not busy():
		return ""
	if standing:
		return Words.say("Now! Strike him!")
	if last:
		return Words.say("The flag lies in the grass. Pick it up")
	match part:
		Part.FLAG:
			return Words.say("The flag is up! Strike the one who carries it: %d") % maxi(ceili(_flag_for() - held), 0)
		Part.OBEY:
			return Words.say(["Shields! He hardly feels a thing", "Arrows! Don't stand still", "The ring closes! Stay near the middle"][int(order())])
		Part.WRONG:
			return Words.say("The wrong order! He stands open")
	return Words.say("Watch the flag")


func trick() -> String:
	return "When the flag goes up, strike down the one who carries it. The order goes wrong, and Big Luo stands open." if not last else "Pick up the flag, and give the order yourself."


func signs() -> Array[Dictionary]:
	if not busy():
		return []
	if last and not standing:
		return [LeadMark.sign_over(_lies + Vector3(0, 1.4, 0), "旗", "Pick up the flag")]
	var one: Foe = bearer()
	if part == Part.FLAG and one != null and one.alive():
		return [LeadMark.sign_over(one.position + Vector3(0, 3.4, 0), "旗", "The flag")]
	return []


func looks_at(scene: String) -> Vector3:
	return centre() if scene == _about["scene"] else Vector3.INF


func _flag_for() -> float:
	return FIRST_FLAG if number == 0 else FLAG_FOR


# --- Every frame

func tick(delta: float) -> void:
	if not on() or not _near(centre(), 34.0):
		if not _men.is_empty() and not over:
			leave()
		return
	_empty_the_terrace()
	if _men.is_empty():
		_line_up()
	_move_men(delta)
	if not _game.record.story.flags.has(str(_about["met"])):
		_meet()
		return
	var he: Foe = luo()
	if not fights() or he == null or bearer() == null:
		if _tide > 0:
			_begin_anew()
		return
	if _game.tide != _tide:
		if _game.tide <= DONE:
			_follow(_game.tide)
		elif _tide == 0 and _game.shared.keeps():  # from something else that went on in the valley
			_game.set_tide(0)
	if _tide == 0 and _game.shared.keeps():
		_go_to(_code(0, Part.QUIET))
	held += delta
	_hold_the_flag(he, delta)
	_rain(delta, he)
	if part == Part.OBEY and order() == Order.CLOSE and held > 1.6 and not last:
		_prick(he, delta)
	_danger.show_all(_what_comes())
	he.keeps = 0.0 if last else FLOORS[step]
	he.dull = 1.0 if standing or he.state == Fighter.Kind.BROKEN else BEHIND_SHIELDS if last or part == Part.OBEY and order() == Order.SHIELDS else TOUGH
	he.hushed = standing or number == 0 and part != Part.OBEY and turned_round == 0
	if fallen() > 0:
		_say("plain", "", trick())
	if standing and he.alive() and held < STANDS_FOR and he.state != Fighter.Kind.BROKEN:
		he.break_open()  # with the axe over his head, until he remembers who he is
	if _game.shared.keeps():
		_keep(he, delta)


func _keep(he: Foe, _delta: float) -> void:
	if not he.alive():
		_go_to(DONE)
		return
	if he.worn:
		he.worn = false
		if step + 1 < FLOORS.size():
			step += 1
			if step == 2 and not _soup and not _game.record.story.flags.has(str(_about["soup"])):
				_soup = true
				he.heal(he.most_health * 0.12)
				_say("soup", "", "Somebody in the ring held out a bowl, and Big Luo drank it off in one go and gave it back. “Bean's,” he told you. He looked a good deal better for it.")
		else:
			_go_to(LAST)
			return
	if standing:
		if held > STANDS_FOR:
			_go_to(LAST)
		return
	if last:
		if _game.shared.allies.values().any(func(one: Ally) -> bool: return one.alive() and one.position.distance_to(_lies) < 1.0 and one.heading().length() < 0.2) and Party.together():
			_go_to(STAND)
		return
	match part:
		Part.QUIET:
			if held > QUIET_FOR:
				_go_to(_code(number, Part.FLAG))
		Part.FLAG:
			var one: Foe = bearer()
			if one.health < one.most_health or number == 0 and _game.record.story.flags.has(str(_about["cliff"])) and held > 3.0:
				one.health = one.most_health
				_go_to(_code(number, Part.WRONG))
			elif held > _flag_for():
				_go_to(_code(number, Part.OBEY))
		Part.OBEY:
			if held > OBEY_FOR[int(order())]:
				_go_to(_code(number + 1, Part.QUIET))
		Part.WRONG:
			if held > WRONG_FOR:
				_go_to(_code(number + 1, Part.QUIET))


static func _code(which: int, next: Part) -> int:
	return 1 + which * 4 + int(next)


# --- What everybody works out

func _follow(tide: int) -> void:
	super(tide)
	held = 0.0
	if tide <= 0:
		_begin_anew()
		return
	var he: Foe = luo()
	var one: Foe = bearer()
	_unmark()
	if tide >= LAST:
		match tide:
			LAST:
				last = true
				standing = false
				part = Part.QUIET
				_falling.clear()
				one.far_off = true
				one.play("broken", 0.2)
				_lies = Fighter.land.footing(Fighter.flat(centre().lerp(one.position, 0.7)), centre().y)
				_game.hud.announce("The last flag", "It lies in the grass. Pick it up.")
				_say("boy", "", "The boy who'd carried it was sixty if he was a day. He'd let go of the flag, and he looked at you as if you ought to know what to do with it.")
			STAND:
				last = true
				standing = true
				_game.hud.announce("STAND!", "")
				_game.impact.sound.play("finisher", 2.0, 0.6)
				_game.camera.kick(Vector3.DOWN, 1.2)
				_game.hero.show_art("quake", _game.hero.position, _game.hero.facing(), 2.6)
				he.break_open()
				_say("stand", "", "It didn't come out loud. It was a voice that had never in its life been told no, and you'd never heard it before, and it had come out of you. All around the ring their heels clicked.")
			DONE:
				_end()
		return
	number = (tide - 1) / 4
	part = ((tide - 1) % 4) as Part
	match part:
		Part.FLAG:
			one.health = one.most_health
			_mark = LeadMark.over(_game, one)
			_game.impact.sound.play("dodge", 2.0, 0.7)
			_say("flag%d" % mini(number, 6), "", ["Behind him a flag went up. He'd told them what to do, and they hadn't done it yet. They were waiting for the flag to come down.", "The flag went up again.", "", "", "", "", ""][mini(number, 6)] if number < 2 else "")
		Part.OBEY:
			_say("order%d" % number, "luo", ["Shields!", "Archers! On the ground there, where the kid's standing!", "Close up! Close UP!"][int(order())])
			_game.impact.sound.play("body_heavy", 1.0, 0.7)
			_next_volley = 0.0
			_pricked = 0.0
		Part.WRONG:
			turned_round += 1
			one.break_open()
			he.break_open()
			_game.hero.heal(_game.hero.most_health * 0.08)
			_game.impact.sound.play("parry", 3.0)
			_game.camera.kick(Vector3.DOWN, 0.8)
			_game.hud.announce("The wrong order", ["The shields all turn left. There isn't anything on the left.", "They shoot at the empty ring.", "The ring opens, and two of them fall over each other."][int(order())])
			_say("wrong%d" % mini(turned_round, 3), "luo", ["Who gave that order?", "Left? I never said LEFT!", "Not THERE! Oh, for…"][mini(turned_round, 3) - 1])
			_next_volley = 0.0


func _say(key: String, who: String, text: String) -> void:
	if text != "":
		super(key, who, text)


func _begin_anew() -> void:
	_unmark()
	part = Part.QUIET
	number = 0
	step = 0
	last = false
	standing = false
	held = 0.0
	turned_round = 0
	_soup = false
	_falling.clear()
	_danger.show_all([])
	_tide = 0
	_said.clear()
	for foe: Foe in band().foes:
		foe.keeps = 0.0
		foe.worn = false
		foe.dull = 1.0
		foe.hushed = false
		foe.far_off = false
	if band().here:
		band().restore()
	if _game.shared.keeps() and _game.tide != 0:
		_game.set_tide(0)


func _end() -> void:
	over = true
	last = false
	standing = false
	_falling.clear()
	_danger.show_all([])
	var one: Foe = bearer()
	if one != null and one.alive():
		one.sung = false
		one.far_off = false
		one.fall()
		one.play("broken", 0.2)
	_flag.visible = false
	var he: Foe = luo()
	if he != null and he.alive():
		he.keeps = 0.0
		he.fall()
	_game._on_band_beaten(band())
	_send_the_camp_home()


## The camp is empty from now on.
func _send_the_camp_home() -> void:
	for one: Band in _game.bands:
		if one.about.get("camp", false) and one != band():
			one.gone = true
			one.absent = false
			_game.take_away(one.scatter())
	if _game.zone.watch != null:
		_game.zone.watch.truce = false


# --- How it begins

## Those of this terrace are the ring, so nobody else is about.
func _empty_the_terrace() -> void:
	if _game.zone.watch != null:
		_game.zone.watch.truce = _near(centre(), yard() + 5.0)
	for one: Band in _game.bands:
		if one.about.get("ringmen", false):
			if _near(centre(), yard() + 5.0) or _game.record.story.flags.has(str(_about["met"])):
				if one.here:
					_game.take_away(one.scatter())
				one.absent = true
			else:
				one.absent = false


func _meet() -> void:
	if _asked or not band().here or band().mood != Band.Mood.CALM or not _near(centre(), COMES) or _game.in_fight():
		return
	_asked = true
	for i: int in MEN:  # they come up from all sides
		_men[i].position = _on_ring(i, yard() + 5.0)
	if _game.shared.keeps() or not Party.together():
		_game._after_talk(_game.record.story.act(["scene:" + str(_about["scene"])], _game.record))


func breathe(delta: float) -> void:
	if not _men.is_empty() and not over:
		_move_men(delta)


# --- The men

func _on_ring(i: int, far: float) -> Vector3:
	var turn: float = TAU * (i + 0.5) / MEN
	var at: Vector2 = Fighter.flat(centre()) + Vector2(sin(turn), cos(turn)) * far
	return Vector3(at.x, centre().y, at.y)


func _line_up() -> void:
	for i: int in MEN:
		var shield: bool = i % 3 == 0
		var one: Person = Person.new("Shieldman" if shield else "Soldier", "Sabre" if shield else "Spear")
		_game.scenery.add_child(one)
		one.position = _on_ring(i, yard())
		one.play("hold_low" if shield else "hold_tall", 0.0)
		_men.append(one)
		_spots.append(one.position)
	_flag = _make_flag()
	_game.add_child(_flag)
	_flag.visible = false
	_danger = Danger.new()
	_game.add_child(_danger)


## Where each belongs now.
func _spot_of(i: int) -> Vector3:
	var he: Foe = luo()
	if part == Part.OBEY and not last and he != null:
		if order() == Order.SHIELDS and i % 3 == 0 and i / 3 < SHIELDS:
			var turn: float = TAU * (i / 3) / SHIELDS
			return he.position + Vector3(sin(turn), 0, cos(turn)) * 2.0
		if order() == Order.CLOSE:
			return _on_ring(i, CLOSED)
	if part == Part.WRONG and not last:
		if order() == Order.SHIELDS and i % 3 == 0 and i / 3 < SHIELDS:
			return centre() + Vector3(-yard() * 0.62, 0, (i / 3 - 2.5) * 1.1)
		if order() == Order.CLOSE:
			return _on_ring(i, yard() + 1.8)
	return _on_ring(i, yard())


func _move_men(delta: float) -> void:
	var he: Foe = luo()
	for i: int in _men.size():
		var one: Person = _men[i]
		var goal: Vector3 = _spot_of(i)
		goal.y = Fighter.land.surface(Fighter.flat(goal), centre().y)
		var way: Vector3 = goal - one.position
		var runs: bool = way.length() > 0.12 and not standing
		var trips: bool = part == Part.WRONG and order() == Order.CLOSE and i in [4, 5] and not last
		var clip: String = "broken" if trips else "run" if runs else "spear_idle" if part == Part.OBEY and order() == Order.CLOSE and not last else "hold_low" if i % 3 == 0 else "hold_tall"
		if one.player.assigned_animation != clip:
			one.play(clip, 0.15)
		if runs and not trips:
			one.position = one.position.move_toward(goal, PACE * delta)
			one.rotation.y = lerp_angle(one.rotation.y, atan2(way.x, way.z), minf(delta * 12.0, 1.0))
		else:
			var look: Vector3 = centre() - one.position
			if i % 3 == 0 and part in [Part.OBEY, Part.WRONG] and order() == Order.SHIELDS and not last and he != null:
				look = Vector3.LEFT if part == Part.WRONG else one.position - he.position
			one.rotation.y = lerp_angle(one.rotation.y, atan2(look.x, look.z), minf(delta * 10.0, 1.0))
		one.tick(delta)


# --- The flag

func _hold_the_flag(he: Foe, delta: float) -> void:
	var one: Foe = bearer()
	one.hushed = true
	one.sung = true
	one.far_off = last or part != Part.FLAG
	_flag.visible = true
	if last:
		_flag.position = _lies + Vector3(0, 0.12, 0)
		_flag.rotation = Vector3(PI * 0.5, 0.6, 0)
		if standing:
			_flag.position = _game.hero.position + Vector3(0.35, 0.5, 0)
			_flag.rotation = Vector3.ZERO
		return
	var up: bool = part == Part.FLAG
	_flag.position = one.position + one.facing().cross(Vector3.UP) * 0.35 + Vector3(0, 0.9 if up else 0.05, 0)
	_flag.rotation = Vector3(0, 0, sin(held * 7.0) * 0.22 if up else 0.5 if part == Part.WRONG else 0.12)
	if up and he.state == Fighter.Kind.FREE and held < 0.6:
		he.face(one.position - he.position)
	if delta > 0.0 and part == Part.WRONG and held < WRONG_FOR - 0.6 and one.state == Fighter.Kind.FREE:
		one.break_open()


static func _make_flag() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.035, 0, -0.035), Vector3(0.035, 2.7, 0.035), Brushwork.WOOD, 0.8)
	paint.box(Vector3(0.03, 1.75, -0.015), Vector3(1.15, 2.6, 0.015), Color("b3402e"), 0.8)
	paint.box(Vector3(0.36, 2.0, -0.02), Vector3(0.8, 2.36, 0.02), Brushwork.WALL, 0.5)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = Ink.material("scenery")
	return made


func at_hand() -> Dictionary:
	if last and not standing and busy() and _game.hero.alive() and _game.hero.position.distance_to(_lies) < FLAG_REACH:
		return {"text": Words.say("Pick up the flag"), "call": _pick_up}
	return {}


func _pick_up() -> void:
	if _game.shared.keeps():
		_go_to(STAND)


func _unmark() -> void:
	if is_instance_valid(_mark):
		_mark.away()
	_mark = null


# --- The archers and the spears

func _rain(delta: float, he: Foe) -> void:
	var now: bool = part in [Part.OBEY, Part.WRONG] and order() == Order.ARROWS and not last
	_next_volley -= delta
	if now and _next_volley <= 0.0 and held < OBEY_FOR[1] - FALLS_IN:
		_next_volley = VOLLEY
		if part == Part.OBEY:
			_falling.append({"at": _game.hero.position, "wide": ARROWS_WIDE, "left": FALLS_IN})
		else:
			_falling.append({"at": _on_ring(randi() % MEN, yard() - 2.0), "wide": ARROWS_WIDE, "left": FALLS_IN})
	for one: Dictionary in _falling.duplicate():
		one["left"] -= delta
		if one["left"] > 0.0:
			continue
		_falling.erase(one)
		_game.impact.sound.play("contact_pole", -2.0, 1.4)
		_game.hero.show_art("firm", one["at"], Vector3.BACK, 0.9)
		if _game.hero.alive() and _game.hero.position.distance_to(one["at"]) < ARROWS_WIDE and _game.hero.leap == null:
			_hurt(he, "foe_bow.shoot", 0.75, (_game.hero.position - (one["at"] as Vector3)).normalized())


## Whoever is too near the ring gets a spear.
func _prick(he: Foe, delta: float) -> void:
	_pricked -= delta
	var way: Vector3 = _game.hero.position - centre()
	way.y = 0.0
	if _pricked <= 0.0 and way.length() > CLOSED - 0.9 and way.length() < yard() + 2.0 and _game.hero.alive() and _game.hero.leap == null:
		_pricked = PRICKS
		_hurt(he, "foe_spear.thrust", 0.55, -way.normalized())


func _hurt(from: Foe, id: String, share: float, way: Vector3) -> void:
	var move: Dictionary = StyleData.find_move(id).duplicate()
	move["damage"] = float(move["damage"]) * share
	move["unparryable"] = true
	HitResolver.settle(from, _game.hero, move, way, true)


func _what_comes() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for one: Dictionary in _falling:
		made.append({"at": one["at"], "wide": one["wide"], "share": 1.0 - float(one["left"]) / FALLS_IN})
	if part == Part.OBEY and order() == Order.CLOSE and not last:
		made.append({"at": centre(), "wide": yard() + 1.0, "inner": CLOSED - 0.9, "share": clampf(held / 1.6, 0.0, 1.0)})
	return made


func leave() -> void:
	_unmark()
	for one: Person in _men:
		one.queue_free()
	_men.clear()
	_spots.clear()
	if is_instance_valid(_flag):
		_flag.queue_free()
	if is_instance_valid(_danger):
		_danger.queue_free()
