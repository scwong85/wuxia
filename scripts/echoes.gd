class_name Echoes
extends SetPiece
## Copies of the hero come out of a well, or up from a pool that nobody moves. Each does what the hero did, some breaths later: it goes the
## same way, and strikes where the hero has just been. No blow of yours means anything to them. But they mean something to each other:
## whoever stands where another one strikes is gone. So keep moving, and cross your own path.
##   "count": how many   "wide": metres within which it goes on   "again": seconds between their blows   "lines": {begin, hint, end}   "gives", "gear"
##   "needs": conditions   "hand": the words on the button, "mark" and "sign"

const LATE: float = 0.95  ## seconds after the hero that the first one comes
const APART: float = 0.62
const WARNS: float = 0.62
const WIDE: float = 1.75  ## metres that a blow of theirs reaches
const HURTS: float = 0.09  ## of all health
const REACH: float = 2.8

var going: bool = false
var broken: int = 0
var _copies: Array[Person] = []
var _alive: Array[bool] = []
var _next: PackedFloat32Array = []  ## seconds until each strikes
var _aims: Array[Vector3] = []  ## where it strikes, or INF
var _trail: Array[Dictionary] = []  ## {time, at, turn}
var _time: float = 0.0
var _danger: Danger
var _ended: float = -1.0
var _vain: int = 0


func count() -> int:
	return int(_about["count"])


func left() -> int:
	return count() - broken


func _open() -> bool:
	return not spent() and Story.all_hold(_about.get("needs", []), _game.record)


func tick(delta: float) -> void:
	if not _open() and _copies.is_empty():
		return
	if not going:
		if _near(place([0, 0]), 9.0) and _open():
			_say("near", "", _about["lines"]["near"])
		return
	_time += delta
	var hero: Fighter = _game.hero
	_trail.push_front({"time": _time, "at": hero.position, "turn": hero.facing()})
	while _trail.size() > 2 and _trail[-1]["time"] < _time - LATE - APART * count() - 0.5:
		_trail.pop_back()
	if not hero.alive() or hero.position.distance_to(place([0, 0])) > float(_about["wide"]):
		_stop()
		return
	var shown: Array[Dictionary] = []
	for i: int in _copies.size():
		if not _alive[i]:
			_copies[i].glaze(1.0)
			_copies[i].position.y -= delta * 1.6
			_copies[i].tick(delta)
			_copies[i].visible = _copies[i].position.y > -2.0
			continue
		_follow_the_hero(i, delta)
		_next[i] -= delta
		if _next[i] <= 0.0:
			_aims[i] = _copies[i].position + _copies[i].facing() * 0.9 if left() > 1 else hero.position
			_next[i] = float(_about["again"])
			_copies[i].play("staff_smash", 0.05, 1.4)
		elif _aims[i] != Vector3.INF:
			var share: float = 1.0 - (_next[i] - float(_about["again"]) + WARNS) / WARNS
			shown.append({"at": _aims[i], "wide": WIDE, "share": clampf(share, 0.0, 1.0)})
			if share >= 1.0:
				_strike(i)
	_danger.show_all(shown)
	if broken >= count():
		_end()


func _follow_the_hero(i: int, delta: float) -> void:
	var then: float = _time - LATE - APART * i
	var step: Dictionary = _trail[-1]
	for one: Dictionary in _trail:
		if one["time"] <= then:
			step = one
			break
	var before: Vector3 = _copies[i].position
	var goal: Vector3 = step["at"]
	if _aims[i] == Vector3.INF or before.distance_to(goal) > 4.0:
		_copies[i].position = before.lerp(goal, minf(delta * 12.0, 1.0))
		_copies[i].face(step["turn"])
		var moves: bool = before.distance_to(_copies[i].position) > delta * 1.2
		var clip: String = "run" if moves else "idle"
		if _copies[i].player.assigned_animation != clip:
			_copies[i].play(clip, 0.1)
	_copies[i].tick(delta)


func _strike(i: int) -> void:
	var at: Vector3 = _aims[i]
	_aims[i] = Vector3.INF
	_game.impact.sound.play("swing_pole_heavy", -4.0, 0.7)
	for j: int in _copies.size():
		if j != i and _alive[j] and _copies[j].position.distance_to(at) < WIDE + 0.35:
			_alive[j] = false
			_aims[j] = Vector3.INF
			broken += 1
			_vain = 0
			_game.impact.sound.play("shatter", 0.0, 0.8 + 0.1 * broken)
			_game.camera.kick(Vector3.DOWN, 0.5)
			_say("first", "", _about["lines"]["first"])
	if left() == 1 and count() > 1 and broken > 0:  # the last one has only itself, and the hero who leads it back to where it came from
		for j: int in _copies.size():
			if _alive[j] and at.distance_to(place([0, 0])) < 3.2:
				_alive[j] = false
				broken += 1
				_game.impact.sound.play("shatter", 2.0, 1.4)
	if _game.hero.position.distance_to(at) < WIDE and _game.hero.alive():
		_hurt((_game.hero.position - at).normalized())


func _hurt(way: Vector3) -> void:
	var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
	move["damage"] = _game.hero.most_health * HURTS
	move["unparryable"] = true
	HitResolver.settle(_game.hero, _game.hero, move, way, true)


func did(what: String) -> void:
	if going and what in ["strike", "strong"]:
		_vain += 1
		if _vain == 6:
			_game.hud.caption("", _about["lines"]["hint"], true)


func at_hand() -> Dictionary:
	if going or not _open() or _game.in_fight() or place([0, 0]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say(_about["hand"]), "call": _begin}


func _begin() -> void:
	going = true
	broken = 0
	_time = 0.0
	_vain = 0
	_trail = [{"time": 0.0, "at": place([0, 0]), "turn": Vector3.BACK}]
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in count():
		var one: Person = Person.new("Hero")
		_game.scenery.add_child(one)
		one.dress(Appearance.stranger(5 + i), {}, Color("#23262c"))
		one.glaze(0.85)
		one.position = place([0, 0])
		one.play("idle")
		_copies.append(one)
		_alive.append(true)
		_aims.append(Vector3.INF)
		_next.append(2.2 + 0.75 * i)
	_game.impact.sound.play("charge", 0.0, 0.6)
	_game.hud.announce(_about["title"], _about["rule"])


func _stop() -> void:
	going = false
	_clear()
	if _game.hero.alive():
		_game.hud.toast("You've gone too far away. It is quiet again.", PaperTheme.INK, 4.0)


func _end() -> void:
	going = false
	_danger.show_all([] as Array[Dictionary])
	_game.hud.caption("", _about["lines"]["end"], true)
	finish(_about)


func _clear() -> void:
	for one: Person in _copies:
		one.queue_free()
	_copies.clear()
	_alive.clear()
	_aims.clear()
	_next.clear()
	if _danger != null:
		_danger.queue_free()
		_danger = null


func busy() -> bool:
	return going


func back() -> float:
	return 3.0


func status() -> String:
	return Words.say("The last one. Lead it back to where it came from") if left() == 1 and broken > 0 else Words.say("Echoes left: %d of %d") % [left(), count()]


func trick() -> String:
	return "They strike where you were. Run in a circle and cross your own path, and they hit each other."


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not going and _open() and place([0, 0]).distance_to(_game.hero.position) < 16.0:
		made.append(LeadMark.sign_over(place([0, 0]) + Vector3(0, 2.4, 0), _about["mark"], _about["sign"]))
	return made


func leave() -> void:
	going = false
	_clear()
