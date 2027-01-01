class_name BucketDoor
extends SetPiece
## A door without a lock: it hangs on a chain, and on the other end of the chain hangs a bucket. Five small gates let water out of the ditch, each into
## its own trough. Three of the troughs lead to the bucket, and two lead past it and tip it out again. One can see which, if one looks.
##   "channel": the water it needs, or none   "gates": [[x, z], ...]   "good": [index, ...]   "bucket": [x, z]   "door": [x, z, width]   "gives"

const REACH: float = 1.7
const TROUGH: Color = Color("8d7a58")

var _open: PackedByteArray = [0, 0, 0, 0, 0]
var _boards: Array[Node3D] = []
var _streams: Array[Node3D] = []
var _bucket: Node3D = null
var _door: Dictionary = {}
var _rope: Node3D = null


func _runs() -> bool:
	return _game.zone.sluices == null or not _about.has("channel") or _game.zone.sluices.flows(_about["channel"])


func _is_good(i: int) -> bool:
	return _about["good"].map(func(one: Variant) -> int: return int(one)).has(i)


## How many buckets' worth are in it.
func level() -> int:
	if not _runs():
		return 0
	var made: int = 0
	for i: int in _about["gates"].size():
		if _open[i] == 1:
			made += 1 if _is_good(i) else -1
	return clampi(made, 0, 3)


func tick(delta: float) -> void:
	if _bucket == null:
		if _near(place([0, 0]), 45.0):
			_build()
		return
	_bucket.position.y = move_toward(_bucket.position.y, 2.2 - 0.62 * (3 if spent() else level()), delta * 1.4)
	for i: int in _streams.size():
		_streams[i].visible = _open[i] == 1 and _runs()
	if spent():
		return
	if _near(place([0, 0]), 11.0):
		_say("near", "", _about["near"])
	if level() >= 3:
		_game.zone.my["used"][_index] = true
		_game.impact.sound.play("body_heavy", 2.0, 0.5)
		_game.camera.kick(Vector3.DOWN, 0.5)
		(_game.scenery as Place).take_up(_door)
		_door = {}
		_say("open", "", _about["open"])
		_game._after_talk(_game.record.story.act(_about["gives"], _game.record))


func _here() -> int:
	for i: int in _about["gates"].size():
		if place(_about["gates"][i]).distance_to(_game.hero.position) < REACH:
			return i
	return -1


func at_hand() -> Dictionary:
	if spent() or _bucket == null or _game.in_fight() or _here() < 0:
		return {}
	var i: int = _here()
	return {"text": Words.say("Shut it" if _open[i] == 1 else "Let it run") if _runs() else Words.say("The ditch is dry"), "call": _turn.bind(i)}


func _turn(i: int) -> void:
	_open[i] = 1 - _open[i]
	_boards[i].position.y = 0.4 if _open[i] == 1 else 0.0
	_game.impact.sound.play("swap", -2.0, 1.1)
	if not _runs():
		_say("dry", "", "You pulled it up, and nothing came out but a beetle. There wasn't any water in the ditch.")


func signs() -> Array[Dictionary]:
	if spent() or _bucket == null or place([0, 0]).distance_to(_game.hero.position) > 14.0:
		return []
	return [{"at": place(_about["bucket"]) + Vector3(0, 3.6, 0), "seal": "桶", "ink": PaperTheme.INK, "text": Words.say("The bucket: %d of %d") % [level(), 3]}]


func _build() -> void:
	var to: Vector3 = place(_about["bucket"])
	for i: int in _about["gates"].size():
		var at: Vector3 = place(_about["gates"][i])
		var post: Brushwork = Brushwork.new()
		for side: float in [-0.34, 0.34]:
			post.box(Vector3(side - 0.05, 0, -0.06), Vector3(side + 0.05, 1.1, 0.06), Brushwork.WOOD)
		var node: Node3D = _add(post, at)
		var plank: Brushwork = Brushwork.new()
		plank.box(Vector3(-0.3, 0.2, -0.04), Vector3(0.3, 0.72, 0.04), Brushwork.PLANK)
		var board: Node3D = CellarRoom.made_of(plank)
		node.add_child(board)
		_boards.append(board)
		# Those that are no good turn away to the side just before the bucket.
		var goal: Vector3 = to if _is_good(i) else Vector3(at.x + (1.5 if at.x > to.x else -1.5), 0, to.z + 0.4)
		var way: Vector3 = goal - at
		for wet: bool in [false, true]:
			var trough: Brushwork = Brushwork.new()
			trough.box(Vector3(-0.17 if not wet else -0.1, 0.3, 0.0), Vector3(0.17 if not wet else 0.1, 0.38 if not wet else 0.42, way.length()), TROUGH if not wet else Color("7fa3b3"), 0.6 if not wet else 0.0)
			var made: Node3D = _add(trough, at)
			made.rotation.y = atan2(way.x, way.z)
			if wet:
				_streams.append(made)
				made.visible = false
	var pail: Brushwork = Brushwork.new()
	pail._cone(Vector3.ZERO, 0.42, Vector3(0, 0.75, 0), 0.52, Brushwork.PLANK, 10)
	pail._cone(Vector3(0, 0.75, 0), 0.03, Vector3(0, 2.4, 0), 0.03, Color("55524c"), 4)
	_bucket = _add(pail, to + Vector3(0, 2.2 if not spent() else 0.34, 0))
	var frame: Brushwork = Brushwork.new()
	for side: float in [-0.8, 0.8]:
		frame.box(Vector3(side - 0.1, 0, -0.1), Vector3(side + 0.1, 3.9, 0.1), Brushwork.WOOD)
	frame.box(Vector3(-1.0, 3.7, -0.12), Vector3(1.0, 3.95, 0.12), Brushwork.WOOD)
	_rope = _add(frame, to)
	if not spent():
		var at: Vector2 = Fighter.flat(place(_about["door"]))
		_door = (_game.scenery as Place).lay({"kind": "panel", "at": [at.x, at.y], "size": [float(_about["door"][2]), 0.36], "top": 8.0, "seen": 2.6})


func _add(paint: Brushwork, at: Vector3) -> Node3D:
	var made: Node3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(made)
	made.position = at
	return made


func leave() -> void:
	if not _door.is_empty() and is_instance_valid(_door["built"]):
		(_game.scenery as Place).take_up(_door)
	_door = {}
	_bucket = null
	_boards.clear()
	_streams.clear()
