class_name KeepStep
extends SetPiece
## A thief in bare feet whom nobody sees: every step is a ring on the floor. Whoever walks only while the thief walks is not heard.
## It cannot be lost. Whoever is heard too often finds the window open a little sooner, and has one trace less.
##   "path": [[x, z], ...] from shelf to shelf   "boards": [[x, z], ...] that creak   "ladder": the corner of the path where it goes up
##   "ends": effects   "kept": effects for whoever was hardly heard   "lines": what is told on the way

const PACE: float = 2.3
const WALKS: float = 1.7  ## seconds
const STOPS: float = 1.5
const LISTENS: float = 2.4  ## after a noise
const STRIDE: float = 0.52  ## seconds between two steps
const LATE: float = 0.5  ## seconds into a stop in which a step still passes for the thief's own
const LOUD: float = 0.35  ## seconds of walking that are heard
const MOVES: float = 0.7  ## metres a second
const MOST_HEARD: int = 4
const RINGS: Color = Color(0.86, 0.90, 0.98, 0.9)

var walking: bool = false
var heard: int = 0
var gone: bool = false
var _at: Vector3
var _next: int = 1
var _phase: float = 0.0
var _noise: float = 0.0
var _strides: float = 0.0
var _hero_was: Vector3
var _boards: Array[MeshInstance3D] = []
var _trodden: Dictionary[int, bool] = {}
var _steps: int = 0
var _left: float = 1.6  ## seconds from the rush at the window until it is over


func on() -> bool:
	return not spent() and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return on() and not _boards.is_empty()


func back() -> float:
	return -0.5


func status() -> String:
	return Words.say("Steps. Walk") if walking else Words.say("It's quiet. Stand still")


func signs() -> Array[Dictionary]:
	return [{"at": _at + Vector3(0, 1.3, 0), "seal": "听", "ink": PaperTheme.INK, "text": "Bare feet", "always": true}] if busy() and walking and not gone else [] as Array[Dictionary]


func tick(delta: float) -> void:
	if not on():
		if not _boards.is_empty():
			leave()
		return
	if _boards.is_empty():
		_begin()
	if gone:
		_left -= delta
		if _left <= 0.0:
			leave()
			finish({"gives": _about["ends"] + (_about["kept"] if heard < 2 else [])})
		return
	_phase -= delta
	if _phase <= 0.0:
		walking = not walking
		_phase = WALKS if walking else STOPS
		_noise = 0.0
		_strides = 0.0
		if not walking:
			_game.impact.sound.play("swap", -14.0, 0.5)  # a book comes out of its row
	if walking:
		_walk(delta)
	_listen(delta)


func _begin() -> void:
	_at = place(_about["path"][0])
	_hero_was = _game.hero.position
	_phase = 1.8
	for spot: Array in _about["boards"]:
		var paint: Brushwork = Brushwork.new()
		for i: int in 3:
			paint.box(Vector3(-0.75, 0.0, -0.42 + 0.29 * i), Vector3(0.75, 0.05 + 0.03 * (i % 2), -0.16 + 0.29 * i), Brushwork.PLANK.lightened(0.28))
		var board: MeshInstance3D = CellarRoom.made_of(paint)
		_game.scenery.add_child(board)
		board.position = place(spot)
		board.rotation.y = 0.12
		_boards.append(board)


func _walk(delta: float) -> void:
	var goal: Vector3 = place(_about["path"][_next])
	_at = _at.move_toward(goal, PACE * delta)
	_strides -= delta
	if _strides <= 0.0:
		_strides = STRIDE
		_steps += 1
		_game.marks.stain(_at, 1.5, _game.now, RINGS, InkMarks.Mark.RING)
		_game.impact.sound.play("body", -16.0, 1.5)
	if _steps == 3:
		_tell("steps")
	if _at.distance_to(goal) < 0.05:
		if _next == int(_about["ladder"]):
			_tell("ladder")
		_next += 1
		if _next == _about["path"].size():
			_rush()


func _listen(delta: float) -> void:
	var hero: Vector3 = _game.hero.position
	var moves: bool = Vector2(hero.x - _hero_was.x, hero.z - _hero_was.z).length() > MOVES * delta and _game.hero.alive()
	_hero_was = hero
	for i: int in _about["boards"].size():
		if moves and not _trodden.has(i) and place(_about["boards"][i]).distance_to(hero) < 0.8:
			_trodden[i] = true
			_game.impact.sound.play("break", -6.0, 0.7)
			_tell("board")
			_notice()
			return
	if walking or STOPS - _phase < LATE and _phase <= STOPS:
		return
	if moves:
		_noise += delta
	if _noise > LOUD:
		_notice()


func _notice() -> void:
	heard += 1
	walking = false
	_phase = LISTENS
	_noise = -LATE  # whoever stands still now is not heard a second time
	_game.marks.stain(_game.hero.position, 2.2, _game.now, PaperTheme.SEAL, InkMarks.Mark.RING)
	if heard == 1:
		_game.hud.toast("They heard you. Walk only while the rings appear.", PaperTheme.SEAL, 5.0)
	if heard >= MOST_HEARD and not gone:
		_rush()


func _rush() -> void:
	gone = true
	walking = false
	_game.impact.sound.play("dodge")
	var to: Vector3 = place(_about["path"][-1])
	for i: int in 5:
		_game.marks.stain(_at.lerp(to, i / 4.0), 1.3, _game.now, RINGS, InkMarks.Mark.RING)


func _tell(key: String) -> void:
	_say(key, "", _about["lines"][key])


## Darker than the night outside, as long as they listen to each other.
func shade() -> Color:
	return Color(0.50, 0.55, 0.72) if on() else Color.WHITE


func leave() -> void:
	for one: MeshInstance3D in _boards:
		one.queue_free()
	_boards.clear()
