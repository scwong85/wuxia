class_name HollowOne
extends SetPiece
## Ten old stalks in a ring. Nine are what they look like, and one answers wrong when it is tapped. Somebody has hidden something in it.
##   "stalks": [[x, z], ...]   "gives", "gear"

const REACH: float = 1.9

var which: int
var wrong: int = 0
var _tapped: int = -1
var _stalks: Array[Node3D] = []
var _falls: float = -1.0
var _shaken: Dictionary[int, float] = {}


func _init(game: Journey, index: int, about: Dictionary) -> void:
	super(game, index, about)
	which = absi(hash(game.record.name + str(game.record.xp))) % (about["stalks"] as Array).size()


func tick(delta: float) -> void:
	if _stalks.is_empty():
		if _near(place([0, 0]), 45.0):
			_build()
		return
	for i: int in _shaken.keys():
		_shaken[i] -= delta
		_stalks[i].rotation.x = sin(_shaken[i] * 40.0) * 0.02 * maxf(_shaken[i], 0.0)
		if _shaken[i] <= 0.0:
			_shaken.erase(i)
	if _falls >= 0.0:
		_falls = minf(_falls + delta, 1.0)
		_stalks[which].rotation.x = -PI * 0.49 * _falls * _falls


func _nearest() -> int:
	var found: int = -1
	var least: float = REACH
	for i: int in _stalks.size():
		var far: float = Fighter.flat(_stalks[i].position - _game.hero.position).length()
		if far < least:
			least = far
			found = i
	return found


func at_hand() -> Dictionary:
	if _stalks.is_empty() or spent() or _falls >= 0.0 or _game.in_fight():
		return {}
	var i: int = _nearest()
	if i < 0:
		return {}
	return {"text": Words.say("Split this one"), "call": _split.bind(i)} if i == _tapped else {"text": Words.say("Tap it"), "call": _tap.bind(i)}


func _tap(i: int) -> void:
	_tapped = i
	_shaken[i] = 0.5
	_game.impact.sound.play("dry" if i == which else "contact_pole", 0.0, 0.6 if i == which else 1.0 + 0.02 * (i % 4))
	_game.hud.caption("", "Tuck." if i == which else "Tock.", true)


func _split(i: int) -> void:
	_tapped = -1
	_shaken[i] = 0.9
	_game.impact.sound.play("contact_pole", 2.0, 0.6)
	if i != which:
		wrong += 1
		_game.hud.caption("", "There was nothing in it but more bamboo.", true)
		return
	_game.impact.sound.play("break", 0.0, 1.0)
	_falls = 0.0
	finish(_about)


func signs() -> Array[Dictionary]:
	if _stalks.is_empty() or spent() or place([0, 0]).distance_to(_game.hero.position) > 12.0:
		return []
	return [{"at": place([0, 0]) + Vector3(0, 1.6, 0), "seal": "听", "ink": PaperTheme.INK, "text": "Ten stalks. Listen"}]


func _build() -> void:
	for i: int in _about["stalks"].size():
		var paint: Brushwork = Brushwork.new()
		var tall: float = 7.4 + 0.5 * (i % 3)
		for k: int in 6:
			paint._cone(Vector3(0, tall * k / 6.0, 0), 0.17 - 0.016 * k, Vector3(0, tall * (k + 1) / 6.0, 0), 0.155 - 0.016 * k, Brushwork.CANE_OLD.lerp(Brushwork.CANE_TOP, k * 0.1).darkened(0.06 * (k % 2)), 7)
			paint._cone(Vector3(0, tall * (k + 1) / 6.0 - 0.04, 0), 0.185 - 0.016 * k, Vector3(0, tall * (k + 1) / 6.0 + 0.04, 0), 0.185 - 0.016 * k, Brushwork.CANE_OLD.darkened(0.3), 7)
		for k: int in 5:
			paint._spray(Vector3(0, tall * (0.6 + 0.1 * k), 0), k * 2.4 + i, 1.3, Brushwork.CANE_LEAF.darkened(0.08 * (k % 3)))
		var node: MeshInstance3D = CellarRoom.made_of(paint)
		node.material_override = Ink.material("canes")
		_game.scenery.add_child(node)
		node.position = place(_about["stalks"][i])
		node.rotation.y = i * 1.3
		_stalks.append(node)
	if spent():
		_stalks[which].rotation.x = -PI * 0.49


func leave() -> void:
	for one: Node3D in _stalks:
		one.queue_free()
	_stalks.clear()
	_falls = -1.0
