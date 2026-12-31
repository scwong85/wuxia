class_name RationScale
extends CellarRoom
## The first room: a scale as large as a gate, and sacks with days written on them. The door opens for a man's whole ration, no more and no less.
##   "days": [[x, z, how many days], ...]   "wanted": how many it must be   "scale": [x, z]

const REACH: float = 1.9
const SAYS_SO: int = 6  ## moves after which the trick is said plainly

var on_it: int = 0  ## one bit for each sack
var moves: int = 0
var _sacks: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _frame: MeshInstance3D
var _pans: Array[MeshInstance3D] = []
var _tilt: float = 0.0


func first() -> int:
	return 250000


func total() -> int:
	var sum: int = 0
	for i: int in _about["days"].size():
		sum += int(_about["days"][i][2]) if on_it & (1 << i) != 0 else 0
	return sum


func at_scale() -> Vector3:
	return place(_about["scale"])


func at_sack(i: int) -> Vector3:
	return place([_about["days"][i][0], _about["days"][i][1]])


func room(delta: float) -> void:
	if _frame == null:
		if inside():
			_build()
		return
	var wanted: float = clampf((total() - int(_about["wanted"])) * 0.02, -0.18, 0.18)
	_tilt = move_toward(_tilt, 0.0 if spent() else wanted, delta * 0.5)
	_beam.rotation.z = _tilt
	for side: int in 2:
		_pans[side].position = _beam.position + Vector3(-1.7 if side == 0 else 1.7, _tilt * (-1.7 if side == 0 else 1.7), 0)
	var high: int = 0
	for i: int in _sacks.size():
		var there: Vector3 = at_sack(i)
		if spent() or on_it & (1 << i) != 0:
			there = at_scale() + Vector3(-1.95 + 0.5 * (high % 2), 0.5 - _tilt * 1.7 + 0.48 * (high / 2), -0.05 + 0.1 * (high % 3))
			high += 1
		_sacks[i].position = _sacks[i].position.move_toward(there, delta * 9.0)
	if not spent() and total() == int(_about["wanted"]) and absf(_tilt) < 0.01:
		win()
	if moves >= SAYS_SO and not spent():
		_say("plain", "", trick())


func trick() -> String:
	return "A man's ration is nineteen days. Put sacks on the scale until they make nineteen."


func busy() -> bool:
	return not spent() and _frame != null and inside() and not _game.in_fight()


func status() -> String:
	return Words.say("On the scale: %d days") % total() + ("   ·   " + Words.say(trick()) if moves >= SAYS_SO else "")


func at_hand() -> Dictionary:
	if spent() or _frame == null or _game.in_fight():
		return {}
	for i: int in _sacks.size():
		if at_sack(i).distance_to(_game.hero.position) < REACH:
			return {"text": Words.say("Take it off again: %d days" if on_it & (1 << i) != 0 else "Put it on the scale: %d days") % int(_about["days"][i][2]), "call": func() -> void: _go_to(first() + 1 + (on_it ^ (1 << i)))}
	return {}


func _follow(tide: int) -> void:
	super(tide)
	if tide < over():
		var next: int = tide - first() - 1
		if next != on_it:
			moves += 1
			_game.impact.sound.play("land", 1.0, 0.7)
		on_it = next


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if spent() or _frame == null or not inside():
		return made
	for i: int in _sacks.size():
		made.append({"at": _sacks[i].position + Vector3(0, 1.0, 0), "seal": str(int(_about["days"][i][2])), "ink": PaperTheme.INK, "text": "", "always": true})
	return made


func _build() -> void:
	for one: Array in _about["days"]:
		var node: MeshInstance3D = sack(0.7 + 0.035 * float(one[2]))
		_game.scenery.add_child(node)
		node.position = place([one[0], one[1]])
		_sacks.append(node)
	var post: Brushwork = Brushwork.new()
	post.box(Vector3(-0.14, 0, -0.14), Vector3(0.14, 2.7, 0.14), Brushwork.WOOD)
	post.box(Vector3(-0.7, 0, -0.4), Vector3(0.7, 0.16, 0.4), Brushwork.WOOD)
	_frame = made_of(post)
	_game.scenery.add_child(_frame)
	_frame.position = at_scale() + Vector3(0, 0, -0.5)
	var arm: Brushwork = Brushwork.new()
	arm.box(Vector3(-1.9, -0.09, -0.09), Vector3(1.9, 0.09, 0.09), Brushwork.PLANK)
	for side: int in 2:
		var pan: Brushwork = Brushwork.new()
		for x: float in [-0.7, 0.7]:
			pan._cone(Vector3.ZERO, 0.02, Vector3(x, -2.1, 0.5), 0.02, Brushwork.INK, 4)
		pan.box(Vector3(-0.8, -2.2, -0.1), Vector3(0.8, -2.1, 1.0), Brushwork.PLANK)
		if side == 1:
			pan.box(Vector3(-0.42, -2.1, 0.1), Vector3(0.42, -1.4, 0.8), Brushwork.STONE)  # what a man's ration weighs
		_pans.append(made_of(pan))
		_game.scenery.add_child(_pans[side])
	_beam = made_of(arm)
	_game.scenery.add_child(_beam)
	_beam.position = at_scale() + Vector3(0, 2.6, -0.5)


func leave() -> void:
	super()
	for one: Node3D in _sacks + _pans + ([_frame, _beam] if _frame != null else []):
		one.queue_free()
	_sacks.clear()
	_pans.clear()
	_frame = null
	_beam = null
