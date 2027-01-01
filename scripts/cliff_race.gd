class_name CliffRace
extends SetPiece
## A girl who runs up the cliff faster than anybody. Whoever has lost to her once has seen where she goes, and there is a wind there that nobody else knows.
##   "path": [[x, z], ...] in the land   "seen": the flag for her way   "gives", "gear"   "who"

const PACE: float = 6.3
const FLIES: float = 1.5
const WON: float = 4.5

var running: bool = false
var lost: int = 0
var _girl: Person = null
var _next: int = 0
var _flight: float = -1.0
var _from: Vector3


func _spot(i: int) -> Vector3:
	return Fighter.land.footing(Terrain.pair(_about["path"][i]), 0.6)


func busy() -> bool:
	return running


func back() -> float:
	return 2.0


func status() -> String:
	return Words.say("To the flat stone up there, before her!")


func signs() -> Array[Dictionary]:
	if _girl == null or spent():
		return []
	if running:
		return [{"at": _spot(_about["path"].size() - 1) + Vector3(0, 2.5, 0), "seal": "终", "ink": PaperTheme.SEAL, "text": "Here", "always": true}]
	return [{"at": _girl.position + Vector3(0, 2.1, 0), "seal": "赛", "ink": PaperTheme.INK, "text": "The girl who runs"}] if _girl.position.distance_to(_game.hero.position) < 16.0 else [] as Array[Dictionary]


func at_hand() -> Dictionary:
	if _girl == null or running or spent() or _game.in_fight() or _girl.position.distance_to(_game.hero.position) > 2.4:
		return {}
	return {"text": Words.say("Race her"), "call": _go}


func _go() -> void:
	running = true
	_next = 1
	_flight = -1.0
	_say("go", "", _about["say"])
	_girl.play("run", 0.1, 1.3)


func tick(delta: float) -> void:
	if _girl == null:
		if spent() or not _near(_spot(0), 45.0):
			return
		_girl = Person.new("Hero")
		_game.scenery.add_child(_girl)
		_girl.dress(Appearance.stranger(31), {}, Color("#b4563f"))
		_girl.scale = Vector3.ONE * 0.84
		_girl.position = _spot(0)
		_girl.play("idle")
	_girl.tick(delta)
	if not running:
		return
	var goal: Vector3 = _spot(_about["path"].size() - 1)
	if not _game.hero.alive():
		_stop()
		return
	if _game.hero.position.distance_to(goal) < 2.6 and _game.hero.leap == null:
		running = false
		_girl.position = goal + Vector3(1.6, 0, 0)
		_girl.play("idle", 0.2)
		_game.hud.announce("You're first", "\"Nobody's ever done that,\" she said. She sounded pleased about it.")
		finish(_about)
		return
	_move(delta)


func _move(delta: float) -> void:
	var to: Vector3 = _spot(_next)
	if _flight >= 0.0:
		_flight += delta / FLIES
		_girl.position = _from.lerp(to, minf(_flight, 1.0)) + Vector3(0, 9.0 * _flight * (1.0 - _flight), 0)
		if _flight >= 1.0:
			_flight = -1.0
			_girl.play("run", 0.1, 1.3)
			_arrive()
		return
	if absf(to.y - _girl.position.y) > 3.0:
		_from = _girl.position
		_flight = 0.0
		_girl.play("leap", 0.05)
		return
	var way: Vector3 = (to - _girl.position) * Vector3(1, 0, 1)
	_girl.rotation.y = atan2(way.x, way.z)
	_girl.position += way.limit_length(PACE * delta)
	_girl.position.y = Fighter.land.surface(Fighter.flat(_girl.position), _girl.position.y + 0.3)
	if way.length() < PACE * delta + 0.05:
		_arrive()


func _arrive() -> void:
	_next += 1
	if _next < _about["path"].size():
		return
	lost += 1
	_game.hud.announce("She was first", "But you saw where she went. There's a wind there that isn't on anybody's map.")
	if not _game.record.story.flags.has(str(_about["seen"])):
		_game.record.story.act(["flag:" + str(_about["seen"])], _game.record)
	_stop()


func _stop() -> void:
	running = false
	_said.erase("go")
	_girl.position = _spot(0)
	_girl.play("idle", 0.2)


func leave() -> void:
	_girl = null
