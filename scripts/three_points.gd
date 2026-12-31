class_name ThreePoints
extends SetPiece
## The half-awake brickmaker has torn himself loose. He throws himself about, and after each time he stands there for a moment with his
## breath gone: then one of three doors in his body can be closed with two fingers. A blow only opens one of them again.
## "if": when it goes on   "ends": effects   "points": what they are called

const THRASH: float = 1.0  ## seconds of warning
const OPEN: float = 2.3
const RESTS: float = 0.8
const WIDE: float = 3.3
const REACH: float = 2.4
const COUNT: int = 3

enum Part { RESTS, WINDS, OPEN }

var closed: int = 0
var part: Part = Part.RESTS
var held: float = 0.0
var _man: Person
var _danger: Danger
var _pressed: bool = false
var _goal: Vector3


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


func tick(delta: float) -> void:
	if not on():
		if _man != null:
			_clear()
		return
	if _man == null:
		_man = Person.new("Hero")
		_game.scenery.add_child(_man)
		_man.dress(Appearance.stranger(55), {}, Color("#8d8a80"))
		_man.scale = Vector3.ONE * 1.14
		_man.position = place([0, 0])
		_man.play("idle")
		_goal = _man.position
		_danger = Danger.new()
		_game.scenery.add_child(_danger)
	held += delta
	var way: Vector3 = _game.hero.position - _man.position
	way.y = 0.0
	match part:
		Part.RESTS:
			_man.position = _man.position.move_toward(_goal, delta * 2.4)
			if way.length() > 0.2:
				_man.face(way.normalized())
			if held > RESTS:
				_be(Part.WINDS)
				_man.play("staff_smash", 0.1, 0.9)
				_say("was", "brickmaker", "It was a, it was a, it was a…")
		Part.WINDS:
			if held > THRASH:
				_be(Part.OPEN)
				_pressed = false
				_game.camera.kick(Vector3.DOWN, 0.7)
				_game.impact.sound.play("body_heavy", 1.0, 0.6)
				if way.length() < WIDE and _game.hero.leap == null:
					_hurt(way.normalized())
				_man.play("broken", 0.15)
		Part.OPEN:
			if held > OPEN:
				_be(Part.RESTS)
				var turn: float = _game.now * 0.001
				_goal = place([cos(turn) * 1.6, sin(turn * 1.3) * 1.0])
				_man.play("run", 0.1)
	_man.tick(delta)
	var shown: Array[Dictionary] = []
	if part == Part.WINDS:
		shown.append({"at": _man.position, "wide": WIDE, "share": held / THRASH})
	_danger.show_all(shown)


func _be(next: Part) -> void:
	part = next
	held = 0.0


func _hurt(way: Vector3) -> void:
	var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
	move["damage"] = _game.hero.most_health * 0.05
	move["unparryable"] = true
	HitResolver.settle(_game.hero, _game.hero, move, way, true)


func at_hand() -> Dictionary:
	if _man == null or part != Part.OPEN or _pressed or not on() or not _game.hero.alive() or _man.position.distance_to(_game.hero.position) > REACH + 0.5:
		return {}
	return {"text": Words.say(_about["points"][closed]), "call": _close}


func _close() -> void:
	_pressed = true
	closed += 1
	_game.hero.show_art("firm", _man.position, _game.hero.facing(), 0.7)
	_game.impact.sound.play("parry", -2.0, 0.9 + closed * 0.12)
	_game.hud.caption("", ["One.", "Two.", "Three."][closed - 1], true)
	if closed >= COUNT:
		_clear()
		finish({"gives": _about["ends"]})


func did(what: String) -> void:
	if _man == null or not on() or not what in ["strike", "strong"] or _man.position.distance_to(_game.hero.position) > 3.4:
		return
	if closed > 0:
		closed -= 1
	_man.flash_white()
	_game.hud.caption(World.person("suhe")["name"], "Not like that! He's had enough people hurt him.", true)


func busy() -> bool:
	return on() and _man != null


func back() -> float:
	return 0.5


func status() -> String:
	return Words.say("Points closed: %d of %d") % [closed, COUNT]


func trick() -> String:
	return "Don't strike him. Step back while he throws himself about, then step in and close a point."


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if _man != null and part == Part.OPEN and not _pressed and closed < COUNT:
		made.append({"at": _man.position + Vector3(0, 2.7, 0), "seal": "穴", "ink": SignGauge.GOLD, "text": _about["points"][closed], "always": true})
	return made


func _clear() -> void:
	if _man != null:
		_man.queue_free()
		_danger.queue_free()
		_man = null


func leave() -> void:
	_clear()
