class_name CellarRoom
extends SetPiece
## One of the rooms of the old cellar. Its door stays shut until what is in it is over, and then it opens for everybody.
##   "door": [x, z] of the piece, or none   "gives", "gear": the first time   "again", "more": every time after that
##   "once": the flag that tells one from the other   "half": how far the room reaches from the middle, in metres along x

const DEEP: float = 7.0
const RICE: Color = Color("ece2c6")

var _door: Dictionary = {}


## The first tide of this room; the last one says that it is over.
func first() -> int:
	return 0


func over() -> int:
	return first() + 990


func inside() -> bool:
	return _heroes().any(func(one: Fighter) -> bool: return absf(one.position.x - middle().x) < float(_about["half"]) and absf(one.position.z - middle().y) < DEEP)


## Everything that goes on in here waits for somebody to come in.
func tick(delta: float) -> void:
	_mind_the_door()
	if _game.tide != _tide:
		if _game.tide >= first() and _game.tide <= over():
			_follow(_game.tide)
		_tide = _game.tide
	for i: int in bands():
		band(i).absent = (spent() or not inside()) and not band(i).here
	room(delta)


## What is special about this one.
func room(_delta: float) -> void:
	pass


func _mind_the_door() -> void:
	if not _about.has("door"):
		return
	var house: Place = _game.scenery as Place
	if not spent() and _door.is_empty():
		var at: Vector2 = middle() + Terrain.pair(_about["door"])
		_door = house.lay({"kind": "panel", "at": [at.x, at.y], "size": [3.4, 0.36], "top": 8.0, "seen": 2.5, "turn": 90})
	elif spent() and not _door.is_empty():
		house.take_up(_door)
		_door = {}


## The keeper says when it is over.
func win() -> void:
	if _game.shared.keeps() and not spent():
		_go_to(over())


func _follow(tide: int) -> void:
	super(tide)
	if tide == over() and not spent():
		var again: bool = _game.record.story.flags.has(str(_about["once"]))
		finish({"gives": _about["again"] if again else _about["gives"], "gear": _about.get("more", 0) if again else _about.get("gear", 0)})
		_game.impact.sound.play("body_heavy", 2.0, 0.5)
		_game.camera.kick(Vector3.DOWN, 0.6)
		if _about.has("door"):
			_game.hud.toast("The door is open.", PaperTheme.INK, 3.0)
		ended()


func ended() -> void:
	pass


func back() -> float:
	return 1.5


static func made_of(paint: Brushwork) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = paint.mesh()
	node.material_override = Ink.material("ink")
	return node


static func sack(size: float = 1.0) -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.40, 0.0, -0.27) * size, Vector3(0.40, 0.46, 0.27) * size, Brushwork.RUSH)
	paint.box(Vector3(-0.30, 0.46, -0.19) * size, Vector3(0.30, 0.56, 0.19) * size, Brushwork.RUSH, 0.4)
	paint.box(Vector3(-0.16, 0.12, 0.27) * size, Vector3(0.16, 0.36, 0.285) * size, Brushwork.RED, 0.0)  # the stamp
	return made_of(paint)


func leave() -> void:
	if not _door.is_empty() and is_instance_valid(_door["built"]):
		(_game.scenery as Place).take_up(_door)
	_door = {}
