class_name AnswerDuel
extends SetPiece
## Gu Chi shows with a sword what he has shown sitting. He waits for whoever moves. Only when the hero stands still does he come: a red ring lies
## where the hero stood, out of it, and then he is open and has the gold mark. Three answers, and the lesson is over.
##   "if"   "ends"   "lines": {"hurry", "sees", "good", "rule"}

const TIMES: int = 3
const STILL: float = 1.3
const WARNS: PackedFloat32Array = [1.7, 1.2, 0.95]
const OPEN: float = 2.1
const RESTS: float = 1.0
const WIDE: float = 1.55
const REACH: float = 3.8
const NEAR: float = 9.0
const HURTS: float = 0.04
const PUSHES: float = 6.0

enum Part { WAITS, COMES, OPEN, RESTS }

var good: int = 0
var early: int = 0
var part: Part = Part.WAITS
var _held: float = 0.0
var _still: float = 0.0
var _aim: Vector3
var _from: Vector3
var _man: Person = null
var _danger: Danger


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


func man() -> Person:
	return _man


func tick(delta: float) -> void:
	if not on():
		if _man != null:
			_clear()
		return
	if _man == null:
		_come()
	_man.tick(delta)
	var hero: Fighter = _game.hero
	var way: Vector3 = (hero.position - _man.position) * Vector3(1, 0, 1)
	_held += delta
	if part != Part.COMES and way.length() > 0.3:
		_man.face(way.normalized())
	var shown: Array[Dictionary] = []
	match part:
		Part.WAITS:
			_say("rule", "guchi", _about["lines"]["rule"])
			if way.length() > NEAR or hero.leap != null or hero.wish.length() > 0.2 or hero.state != Fighter.Kind.FREE:
				_still = 0.0
			else:
				_still += delta
			if _still > STILL:
				_aim = hero.position
				_from = _man.position
				_be(Part.COMES)
				_man.play("lamp_idle", 0.1)
				_game.impact.sound.play("charge", -8.0, 1.4)
		Part.COMES:
			var warns: float = WARNS[mini(good, 2)]
			shown.append({"at": _aim, "wide": WIDE, "share": clampf(_held / warns, 0.0, 1.0)})
			if _held > warns - 0.25:
				var near: Vector3 = _aim - (_aim - _from).normalized() * 1.3
				_man.position = _man.position.move_toward(Vector3(near.x, _from.y, near.z), delta * 26.0)
				if not _man.has_meta("cut"):
					_man.set_meta("cut", true)
					_man.play("lamp_idle", 0.0)
					_man.play("lamp_point", 0.04, 1.3)
					_game.impact.sound.play("swing_blade", 0.0, 1.1)
			if _held > warns:
				_man.remove_meta("cut")
				if Fighter.flat(hero.position - _aim).length() < WIDE and hero.leap == null and hero.state != Fighter.Kind.DODGE:
					if hero.health > hero.most_health * 0.2:
						strike_hero(way.normalized(), HURTS)
						hero.push = way.normalized() * PUSHES  # not off the bridge
					_be(Part.RESTS)
				else:
					_be(Part.OPEN)
					_man.play("broken", 0.12, 0.8)
					_game.impact.sound.play("dodge")
					_say("sees", "", _about["lines"]["sees"])
		Part.OPEN:
			if _held > OPEN:
				_be(Part.RESTS)
		Part.RESTS:
			_man.position = _man.position.move_toward(place([0, 0]), delta * 3.0)
			if _held > RESTS:
				_still = 0.0
				_be(Part.WAITS)
				_man.play("lamp_idle", 0.2)
	_danger.show_all(shown)


func _be(next: Part) -> void:
	part = next
	_held = 0.0


func did(what: String) -> void:
	if _man == null or not on() or not what in ["strike", "strong", "ultimate"] or _man.position.distance_to(_game.hero.position) > REACH:
		return
	var way: Vector3 = ((_game.hero.position - _man.position) * Vector3(1, 0, 1)).normalized()
	match part:
		Part.OPEN:
			good += 1
			_man.flash_white()
			_game.impact.sound.play("finisher", 0.0, 1.0 + 0.1 * good)
			_game.camera.kick(Vector3.DOWN, 0.4)
			if good >= TIMES:
				_game.hud.caption(World.person("guchi")["name"], _about["lines"]["good"], true)
				_clear()
				finish({"gives": _about["ends"]})
			else:
				_man.play("stagger", 0.05)
				_game.hud.caption(World.person("guchi")["name"], ["", "That's one.", "That's two."][good], true)
				_be(Part.RESTS)
		Part.WAITS:
			early += 1
			_still = 0.0
			_man.position += way.cross(Vector3.UP) * 0.7
			_game.hero.push = way * 3.0
			_game.impact.sound.play("parry", -3.0, 0.8)
			if early % 3 == 1:
				_game.hud.caption("", _about["lines"]["hurry"], true)
			_be(Part.RESTS)


func busy() -> bool:
	return on() and _man != null and _man.position.distance_to(_game.hero.position) < NEAR + 3.0


func back() -> float:
	return 0.5


func status() -> String:
	return Words.say("Answered: %d of %d") % [good, TIMES] + "   " + Words.say(["Stand still. Let him come", "Out of the red ring!", "Now! Answer!", ""][part])


func trick() -> String:
	return "Stand still until he comes. Step out of the red ring, and strike while he's under the gold."


func signs() -> Array[Dictionary]:
	if _man == null or part != Part.OPEN:
		return []
	return [LeadMark.sign_over(_man.position + Vector3(0, 2.6, 0), "应", "Answer")]


func looks_at(_scene: String) -> Vector3:
	return _man.position if _man != null else Vector3.INF


func _come() -> void:
	_man = Person.new("Hero", "Sword")
	_game.scenery.add_child(_man)
	var who: Dictionary = World.person("guchi")
	_man.dress(Appearance.of_person(who), Appearance.worn_by(who), Color("#8d8a80"))
	_man.position = place([0, 0])
	_man.rotation.y = -PI * 0.5
	_man.play("lamp_idle", 0.0)
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	_be(Part.WAITS)


func _clear() -> void:
	if _man != null:
		_man.queue_free()
		_danger.queue_free()
		_man = null


func leave() -> void:
	_clear()
