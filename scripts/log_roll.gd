class_name LogRoll
extends SetPiece
## Logs at the edge of a terrace, held by one rope. They are meant for whoever comes up the road. Whoever cuts the rope sends them down on
## whatever is below at that moment.
##   "lanes": [x, ...] of the piece   "from", "to": z where they start and where they stop   "catch": so many have to be hit
##   "gives", "gear"

const FIRST: int = 150000  ## the tide of the first load, see SetPiece.MOST
const PACE: float = 11.0
const WIDE: float = 1.5  ## half the length of a log
const DAMAGE: float = 7.0
const REACH: float = 2.6
const LOADS: int = 2
const AGAIN: float = 6.0
const WAIT: float = 0.8

var loads: int = LOADS
var hit: int = 0
var _logs: Array[Dictionary] = []  ## {node, at, struck}
var _pile: Array[Node3D] = []
var _rests: float = 0.0
var _stands: float = 0.0


func tick(delta: float) -> void:
	_rests = maxf(_rests - delta, 0.0)
	if _pile.is_empty() and loads > 0 and not spent() and _near(place([0, 0]), 40.0):
		_stack()
	if _game.tide != _tide:
		if _game.tide > FIRST and _game.tide <= FIRST + LOADS:
			_follow(_game.tide)
		_tide = _game.tide
	if _game.shared.keeps() and Party.together() and loads > 0 and _rests <= 0.0:
		var there: bool = _game.shared.allies.values().any(func(one: Ally) -> bool: return one.alive() and one.position.distance_to(place([0, 0])) < 1.4 and one.heading().length() < 0.2)
		_stands = _stands + delta if there else 0.0
		if _stands > WAIT:
			_let_go()
	for one: Dictionary in _logs.duplicate():
		_roll(one, delta)


func _roll(one: Dictionary, delta: float) -> void:
	var at: Vector3 = one["at"]
	at.z += PACE * delta
	at.y = move_toward(at.y, Fighter.land.surface(Fighter.flat(at), at.y), delta * 9.0)
	one["at"] = at
	var node: Node3D = one["node"]
	node.position = at + Vector3(0, 0.34, 0)
	node.rotation.x += PACE / 0.34 * delta
	for who: Fighter in _game.everyone:
		if one["struck"].has(who) or who is Follower or not who.alive() or absf(who.position.x - at.x) > WIDE + 0.3 or absf(who.position.z - at.z) > 0.8 or absf(who.position.y - at.y) > 1.0 or who.leap != null:
			continue
		one["struck"][who] = true
		var foe: Foe = who as Foe
		if foe == null and who != _game.hero:
			continue
		if foe != null:
			hit += 1
			if not _game.shared.keeps():
				continue
		var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
		move["damage"] = DAMAGE if foe != null else 1.0
		move["posture"] = 90.0
		move["heavy"] = true
		move["unparryable"] = true
		HitResolver.settle(_game.hero if foe != null else _nobody(who), who, move, Vector3.BACK, true)
		_game.impact.sound.play("contact_pole", 2.0, 0.6)
	if at.z > place([0, 0]).z - float(_about["from"]) + float(_about["to"]):
		_logs.erase(one)
		_game.hero.show_art("quake", at, Vector3.BACK, 0.8)
		var gone: Tween = node.create_tween()
		gone.tween_interval(6.0)
		gone.tween_callback(node.queue_free)
		if _logs.is_empty():
			_count()


## A log has no owner; the nearest enemy lends it their name.
func _nobody(who: Fighter) -> Fighter:
	return _game.foes[0] if not _game.foes.is_empty() else who


func _count() -> void:
	if spent():
		return
	if hit >= int(_about["catch"]):
		_say("done", "", "It was very quiet for a moment. Then, down on the road, somebody said, “Who the hell is on logs?”")
		finish(_about)
	elif loads > 0:
		_say("few", "", "The logs went down to the road and lay there. There was one more load. It might be worth waiting until somebody was under it.")
	else:
		finish()


func busy() -> bool:
	return false


func signs() -> Array[Dictionary]:
	if spent() or loads < 1 or place([0, 0]).distance_to(_game.hero.position) > 15.0:
		return []
	return [{"at": place([0, 0]) + Vector3(0, 2.0, 0), "seal": "木", "ink": PaperTheme.SEAL, "text": Words.say("%d under the logs") % under() if under() > 0 else "Logs, and one rope"}]


## How many of them would be hit now.
func under() -> int:
	var count: int = 0
	var start: float = place([0, 0]).z
	for foe: Foe in _game.foes:
		var ahead: float = foe.position.z - start
		if foe.alive() and ahead > 0.0 and ahead < float(_about["to"]) - float(_about["from"]) and _about["lanes"].any(func(x: float) -> bool: return absf(middle().x + x * _side() - foe.position.x) < WIDE + 0.3):
			count += 1
	return count


func at_hand() -> Dictionary:
	if spent() or loads < 1 or _rests > 0.0 or place([0, 0]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Cut the rope") if under() == 0 else Words.say("Cut the rope   ·   %d under the logs") % under(), "call": _cut}


func _cut() -> void:
	if _game.shared.keeps():
		_let_go()


func _let_go() -> void:
	_go_to(FIRST + LOADS - loads + 1)


func _follow(tide: int) -> void:
	super(tide)
	if tide != FIRST + LOADS - loads + 1 or loads < 1:
		return
	loads -= 1
	_rests = AGAIN
	hit = 0
	_game.impact.sound.play("break", 1.0, 0.7)
	_game.camera.kick(Vector3.DOWN, 0.6)
	for x: float in _about["lanes"]:
		var node: MeshInstance3D = _log()
		_game.scenery.add_child(node)
		var at: Vector3 = place([0, 0]) + Vector3(x * _side(), 0, 0.6)
		node.position = at
		_logs.append({"node": node, "at": at, "struck": {}})
	for one: Node3D in _pile:
		one.visible = loads > 0


func _stack() -> void:
	for x: float in _about["lanes"]:
		for i: int in 3:
			var node: MeshInstance3D = _log()
			_game.scenery.add_child(node)
			node.position = place([0, 0]) + Vector3(x * _side(), 0.34 + 0.58 * (i / 2), -0.5 * (i % 2) - 0.3 * (i / 2))
			_pile.append(node)


static func _log() -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	var paint: Brushwork = Brushwork.new()
	paint._cone(Vector3(-WIDE, 0, 0), 0.34, Vector3(WIDE, 0, 0), 0.31, Brushwork.WOOD, 9)
	for side: float in [-1.0, 1.0]:  # where it has been sawn
		paint._cone(Vector3(side * WIDE, 0, 0), 0.27, Vector3(side * (WIDE + 0.03), 0, 0), 0.26, Brushwork.PLANK, 9)
	made.mesh = paint.mesh()
	made.material_override = Ink.material("ink")
	return made


func leave() -> void:
	for one: Node3D in _pile:
		one.queue_free()
	for one: Dictionary in _logs:
		(one["node"] as Node3D).queue_free()
	_pile.clear()
	_logs.clear()
