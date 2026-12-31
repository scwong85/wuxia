class_name RoofChase
extends SetPiece
## The man in gray on the roofs. He keeps one roof ahead and waits for whoever comes after him, for as long as the moon is over the gate.
## On some of the roofs a Night Walker comes between. He gets away in any case; who was quick enough has made him drop his book.
##   "path": [[x, z], ...] the tops he stands on   "seconds": for all of it   "ends": effects, see Story   "caught": a flag for who was in time
##   A band of the piece with "step" waits at that place of the path.

const NEAR: float = 6.6  ## metres at which he goes on
const LEAPS: float = 0.75  ## seconds
const HIGH: float = 2.6
const GONE: int = 90  ## the tide when time is up
const CAUGHT: int = 91

var step: int = 0
var left: float = 0.0
var _gray: Person = null
var _from: Vector3
var _leap: float = 1.0
var _come: Dictionary[int, bool] = {}
var _over: bool = false


func on() -> bool:
	return not _over and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return _gray != null and not _over


func back() -> float:
	return 4.0


func _spot(i: int) -> Vector3:
	return Fighter.land.footing(Terrain.pair(_about["path"][i]), 20.0)


func roofs_left() -> int:
	return _about["path"].size() - 1 - step


func status() -> String:
	if not busy():
		return ""
	return "%s   ·   %s" % [Words.say("Roofs to go: %d") % roofs_left(), Words.say("%d seconds") % maxi(ceili(left), 0)]


func signs() -> Array[Dictionary]:
	return [{"at": _gray.position + Vector3(0, 2.5, 0), "seal": "灰", "ink": PaperTheme.SEAL, "text": "The man in gray", "always": true}] if busy() else [] as Array[Dictionary]


func tick(delta: float) -> void:
	_hold_back()
	if not on():
		return
	if _gray == null:
		left = float(_about["seconds"])
		_gray = Person.new("Hero")
		_game.scenery.add_child(_gray)
		var look: Dictionary = Appearance.stranger(23)
		look["outfit"] = 0
		look["dye"] = -1
		_gray.dress(look, {}, Color("#77787c"))
		_gray.carry("book")
		_gray.position = _spot(0)
		_from = _gray.position
	if _game.tide != _tide:
		_follow(_game.tide)
		if _over:
			return
	left -= delta
	_move(delta)
	if _game.shared.keeps():
		_keep()


## Each of his friends waits for their own roof.
func _hold_back() -> void:
	for i: int in bands():
		var it: Band = band(i)
		if it.here or it.paid:
			continue
		var due: bool = on() and _gray != null and step >= int(it.about["step"])
		if due and not _come.has(i):
			_come[i] = true
			it.gone = false
		elif not due:
			it.gone = true


func _guarded() -> bool:
	for i: int in bands():
		if int(band(i).about["step"]) == step and not band(i).gone and (not band(i).here or band(i).up()):
			return true
	return false


func _keep() -> void:
	if left <= 0.0:
		_go_to(GONE)
	elif _leap >= 1.0 and not _guarded() and _near(_gray.position, NEAR):
		_go_to(CAUGHT if step == _about["path"].size() - 1 else 1 + step + 1)


func _follow(tide: int) -> void:
	super(tide)
	if tide >= GONE:
		_end(tide == CAUGHT)
	elif tide > 0 and tide - 1 != step:
		step = tide - 1
		_from = _gray.position
		_leap = 0.0
		_gray.play("leap")
		_game.impact.sound.play("dodge")
		for i: int in bands():
			if int(band(i).about["step"]) == step:
				_say("guard%d" % i, "", ["Somebody else got up from behind the ridge. They'd been lying there the whole time.", "Another one. This one bowed first.", "The last one had taken off his shoes, so as not to break the tiles."][mini(i, 2)])


func _move(delta: float) -> void:
	var to: Vector3 = _spot(step)
	if _leap < 1.0:
		_leap = minf(_leap + delta / LEAPS, 1.0)
		_gray.position = _from.lerp(to, _leap) + Vector3(0, HIGH * 4.0 * _leap * (1.0 - _leap), 0)
		_gray.rotation.y = atan2(to.x - _from.x, to.z - _from.z)
		if _leap >= 1.0:
			_gray.play("idle")
	else:
		var way: Vector3 = _game.hero.position - _gray.position
		_gray.rotation.y = lerp_angle(_gray.rotation.y, atan2(way.x, way.z), minf(delta * 5.0, 1.0))
	_gray.tick(delta)


func _end(caught: bool) -> void:
	_over = true
	_gray.queue_free()
	_gray = null
	for i: int in bands():
		if band(i).here:
			_game.take_away(band(i).scatter())
		band(i).gone = true
	_game._after_talk(_game.record.story.act((["flag:" + str(_about["caught"])] if caught else []) + _about["ends"], _game.record))


func leave() -> void:
	if _gray != null:
		_gray.queue_free()
		_gray = null
