class_name Visitors
extends SetPiece
## Three men in gray sit at the bed of Old Pole and talk his own story out of him, politely and in turn. One line of it goes with each
## sentence that is finished. The mark is on whoever is about to speak: strike that one, and he swallows it. The other two keep you off.
##   "if", "bed"   "seats": [[x, z], ...]   "says": sentences   "lines": his three lines   "flags": what each of them leaves   "ends": effects

const SPEAKS: float = 3.6  ## seconds that a sentence takes
const PAUSE: float = 0.9
const ENOUGH: int = 6  ## sentences that were stopped
const REACH: float = 3.0
const PUSH_WIDE: float = 1.6
const PUSH_IN: float = 0.75
const HURTS: float = 0.06

var stopped: int = 0
var struck: PackedInt32Array = []  ## which lines are gone
var speaker: int = -1
var held: float = 0.0
var _men: Array[Person] = []
var _hurt_in: PackedFloat32Array = []  ## seconds that each still sways
var _danger: Danger
var _push_at: Vector3 = Vector3.INF
var _pushes: float = 0.0
var _last: int = -1
var _said_count: int = 0
var _begun: bool = false


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


func left() -> int:
	return _about["lines"].size() - struck.size()


func tick(delta: float) -> void:
	if not on():
		if not _men.is_empty():
			leave()
		return
	if _men.is_empty():
		_come()
	for i: int in _men.size():
		_hurt_in[i] = maxf(_hurt_in[i] - delta, 0.0)
		_men[i].tick(delta)
	if not _begun:
		if _game.hero.position.distance_to(place(_about["bed"])) > 7.5:
			return
		_begun = true
		_game.hud.announce("Don't let them finish", "Strike the one who is about to speak.")
	if not _game.hero.alive():
		return
	held += delta
	if speaker < 0:
		if held > PAUSE:
			held = 0.0
			speaker = _who_next()
			_men[speaker].play("talk", 0.15)
			_game.impact.sound.play("charge", -8.0, 1.3)
			_game.hud.caption("", _about["says"][_said_count % _about["says"].size()], true)
			_said_count += 1
	else:
		var way: Vector3 = place(_about["bed"]) - _men[speaker].position
		_men[speaker].face(Vector3(way.x, 0, way.z).normalized())
		if held > SPEAKS - 0.18 * stopped:
			_finish_sentence()
	_keep_off(delta)


## Never the same one twice, and not one who still sways.
func _who_next() -> int:
	var best: int = 0
	for i: int in _men.size():
		if i != _last and _hurt_in[i] <= 0.0 and (best == _last or _hurt_in[best] > 0.0 or _men[i].position.distance_to(_game.hero.position) > _men[best].position.distance_to(_game.hero.position)):
			best = i
	return best


func _finish_sentence() -> void:
	_last = speaker
	speaker = -1
	held = 0.0
	var gone: int = [0, 2, 1][struck.size()]  # the rope is the last thing that his hands forget
	struck.append(gone)
	_game.impact.sound.play("dry", 0.0, 0.5)
	_game.hud.caption("", "Old Pole's lips were moving. Something went out of his face, no bigger than a word.", true)
	if left() == 0:
		_end()


func did(what: String) -> void:
	if not _begun or not on() or not what in ["strike", "strong"] or _men.is_empty():
		return
	for i: int in _men.size():
		if _men[i].position.distance_to(_game.hero.position) > REACH:
			continue
		if i == speaker:
			_men[i].flash_white()
			_men[i].play("broken", 0.08)
			_hurt_in[i] = 2.4
			_game.impact.sound.play("body_heavy", 1.0, 1.0)
			_game.hero.show_art("firm", _men[i].position, _game.hero.facing(), 0.8)
			stopped += 1
			_last = i
			speaker = -1
			held = 0.0
			if stopped >= ENOUGH:
				_end()
			return


## One of the others lays a hand on you, very politely.
func _keep_off(delta: float) -> void:
	_pushes += delta
	if _push_at == Vector3.INF:
		if _pushes > 1.5 and _men.any(func(one: Person) -> bool: return one.position.distance_to(_game.hero.position) < 4.5):
			_push_at = _game.hero.position
			_pushes = 0.0
	elif _pushes > PUSH_IN:
		if _game.hero.position.distance_to(_push_at) < PUSH_WIDE and _game.hero.leap == null:
			var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
			move["damage"] = _game.hero.most_health * HURTS
			move["unparryable"] = true
			HitResolver.settle(_game.hero, _game.hero, move, Vector3(0, 0, 1), true)
		_push_at = Vector3.INF
		_pushes = 0.0
	var shown: Array[Dictionary] = []
	if _push_at != Vector3.INF:
		shown.append({"at": _push_at, "wide": PUSH_WIDE, "share": _pushes / PUSH_IN})
	_danger.show_all(shown)


func _end() -> void:
	var gives: Array = _about["ends"].duplicate()
	for i: int in _about["lines"].size():
		if not struck.has(i):
			gives.push_front("flag:" + str(_about["flags"][i]))
	leave()
	finish({"gives": gives})


func busy() -> bool:
	return on() and _begun


func back() -> float:
	return 1.0


## His story, and what is left of it.
func status() -> String:
	var made: PackedStringArray = []
	for i: int in _about["lines"].size():
		made.append(Words.say(_about.get("short", _about["lines"])[i]) if not struck.has(i) else "—")
	return "   ·   ".join(made)


func trick() -> String:
	return "The mark is on whoever is about to speak. Strike that one, and the line stays."


func signs() -> Array[Dictionary]:
	if speaker < 0 or _men.is_empty():
		return []
	var share: float = held / (SPEAKS - 0.18 * stopped)
	return [{"at": _men[speaker].position + Vector3(0, 2.5, 0), "seal": "说", "ink": PaperTheme.SEAL if share > 0.6 else SignGauge.GOLD, "text": "He is about to say it. Strike him", "always": true}]


func _come() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in _about["seats"].size():
		var one: Person = gray(i)
		_game.scenery.add_child(one)
		one.position = place(_about["seats"][i])
		one.live("sit")
		var way: Vector3 = place(_about["bed"]) - one.position
		one.face(Vector3(way.x, 0, way.z).normalized())
		_men.append(one)
		_hurt_in.append(0.0)


static func gray(i: int) -> Person:
	var one: Person = Person.new("Hero")
	var look: Dictionary = Appearance.stranger(140 + i * 7)
	look["outfit"] = 0
	look["dye"] = -1
	one.dress(look, {}, Color("#6f7275"))
	return one


func leave() -> void:
	for one: Person in _men:
		one.queue_free()
	_men.clear()
	_hurt_in.clear()
	if _danger != null:
		_danger.queue_free()
		_danger = null
	speaker = -1
