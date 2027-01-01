class_name LimePit
extends SetPiece
## A pit of slaked lime with raiders around it. Nobody walks into it, but whoever is knocked in comes out white from head to foot, sees nothing, and
## strikes at whoever is nearest, and that is one of his own.
##   "wide": radius in metres   "gives", "gear"

const BLIND: float = 8.0
const AGAIN: float = 1.25
const REACH: float = 3.4
const TAKES: float = 0.3  ## of the health of whoever a blind man hits

var whitened: int = 0
var _blind: Dictionary[Foe, float] = {}
var _blow: Dictionary[Foe, float] = {}
var _pit: MeshInstance3D = null


func tick(delta: float) -> void:
	if _pit == null:
		if not _near(place([0, 0]), 45.0):
			return
		_build()
	for foe: Foe in _game.foes.duplicate():
		if not foe.alive() or foe.leap != null:
			continue
		var off: Vector3 = (foe.position - place([0, 0])) * Vector3(1, 0, 1)
		var wide: float = _about["wide"]
		if off.length() > wide:
			continue
		if foe.state in [Fighter.Kind.HURT, Fighter.Kind.BROKEN, Fighter.Kind.HELD] or foe.push.length() > 1.0:
			if not _blind.has(foe):
				_whiten(foe)
		elif not _blind.has(foe):
			foe.position += off.normalized() * (wide - off.length() + 0.1) if off.length() > 0.05 else Vector3(wide, 0, 0)
	for foe: Foe in _blind.keys():
		if not is_instance_valid(foe) or not foe.alive():
			_blind.erase(foe)
			continue
		_blind[foe] -= delta
		foe.hushed = _blind[foe] > 0.0
		foe.glaze(1.0 if _blind[foe] > 0.0 else 0.0)
		if _blind[foe] <= 0.0:
			_blind.erase(foe)
			continue
		_blow[foe] = _blow.get(foe, 0.8) - delta
		if _blow[foe] <= 0.0 and foe.state == Fighter.Kind.FREE:
			_blow[foe] = AGAIN
			_strike_blindly(foe)
	var off: Vector3 = (_game.hero.position - place([0, 0])) * Vector3(1, 0, 1)
	if _game.hero.alive() and _game.hero.leap == null and off.length() < float(_about["wide"]) - 0.3 and _game.hero.position.y < 0.3:
		_game.hero.position += off.normalized() * (float(_about["wide"]) + 0.3 - off.length()) if off.length() > 0.05 else Vector3(float(_about["wide"]), 0, 0)
		strike_hero(off.normalized() if off.length() > 0.05 else Vector3.BACK, 0.03)
		_game.hud.toast("It burns. Get them in there, not yourself.", PaperTheme.SEAL, 4.0)
	if not spent() and bands() > 0 and band().gone and band().paid:
		finish(_about if whitened > 0 else {"gives": _about["gives"]})


func _whiten(foe: Foe) -> void:
	_blind[foe] = BLIND
	_blow[foe] = 0.9
	whitened += 1
	_game.impact.sound.play("splash", 0.0, 0.8)
	_game.hero.show_art("quake", foe.position, Vector3.BACK, 0.7)
	_say("first", "", _about["say"])


func _strike_blindly(foe: Foe) -> void:
	var other: Foe = null
	for one: Foe in _game.foes:
		if one != foe and one.alive() and not one.waiting and one.position.distance_to(foe.position) < REACH * 1.6 and (other == null or one.position.distance_to(foe.position) < other.position.distance_to(foe.position)):
			other = one
	if other == null:
		return
	var way: Vector3 = (other.position - foe.position) * Vector3(1, 0, 1)
	foe.face(way.normalized())
	foe.play("staff_smash", 0.05, 1.4)
	if way.length() > REACH:
		foe.position += way.normalized() * 1.2
		return
	_game.impact.sound.play("contact_iron", -2.0, 0.9)
	other.flash_white()
	if not _game.shared.keeps():
		return
	if other.health > other.most_health * TAKES:
		other.health -= other.most_health * TAKES
		other.reel(900.0)
	else:
		other.health = 0.0
		other.fall()
		Events.felled.emit(other)


func signs() -> Array[Dictionary]:
	if spent() or _pit == null or not fights():
		return []
	return [{"at": place([0, 0]) + Vector3(0, 1.6, 0), "seal": "灰", "ink": PaperTheme.INK, "text": "Knock them in"}]


func trick() -> String:
	return "A heavy blow throws them into the lime."


func _build() -> void:
	var paint: Brushwork = Brushwork.new()
	var wide: float = _about["wide"]
	paint._cone(Vector3.ZERO, wide + 0.35, Vector3(0, 0.16, 0), wide + 0.1, Brushwork.STONE, 20)
	paint._cone(Vector3(0, 0.1, 0), wide, Vector3(0, 0.19, 0), wide - 0.05, Color("fbfaf4"), 20)
	_pit = CellarRoom.made_of(paint)
	_game.scenery.add_child(_pit)
	_pit.position = place([0, 0])


func leave() -> void:
	if _pit != null:
		_pit.queue_free()
		_pit = null
	_blind.clear()
