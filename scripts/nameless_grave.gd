class_name NamelessGrave
extends SetPiece
## A grave with something lying on it and a board with nothing on it. Somebody who is still alive remembers whose it was. The hero says the
## name, one of those they have been told. A wrong one costs nothing.
##   "name": key in NAMES   "thing": what lies there   "looks": what one sees   "right": what happens   "gives"
##   With "row" there are so many graves side by side, and all their names are read out at once, once the flag "known" is there.

const REACH: float = 2.0
const TASK: String = "names"
const KNOWS: String = "remembers_"
const NAMED: String = "named_"
const NAMES: Dictionary[String, String] = {"tian": "Tian Youcai", "he": "He Shun", "shao": "Shao Mancang", "bai": "Bai Henian", "lu": "Lu Ping'an"}
const APART: float = 1.7

var _built: Array[Node3D] = []
var _written: bool = false


func named() -> bool:
	return _game.record.story.flags.has(str(_about["flag"]))


func row() -> int:
	return int(_about.get("row", 1))


func tick(_delta: float) -> void:
	if _built.is_empty():
		if _near(place([0, 0]), 45.0):
			_build()
	elif named() and not _written:
		leave()


func nearest() -> bool:
	var from: Vector3 = _game.hero.position - place([0, 0.6])
	return absf(from.x) < REACH + (row() - 1) * APART * 0.5 and absf(from.z) < REACH


func at_hand() -> Dictionary:
	if named() or _game.in_fight() or not _game.hero.alive() or not nearest():
		return {}
	var story: Story = _game.record.story
	if row() > 1 and story.flags.has(str(_about["known"])):
		return {"text": Words.say("Read out the seven names"), "call": _right}
	if row() == 1 and story.tasks.has(TASK) and not known().is_empty():
		return {"text": Words.say("Say a name"), "call": _ask}
	return {"text": Words.say("Look at the grave"), "call": func() -> void: _game.talk.say("", _about["looks"])}


## The names that the hero has been told and not said yet.
func known() -> Array[String]:
	var made: Array[String] = []
	for id: String in NAMES:
		if _game.record.story.flags.has(KNOWS + id) and not _game.record.story.flags.has(NAMED + id):
			made.append(id)
	return made


func _ask() -> void:
	var answers: Dictionary[String, Callable] = {}
	for id: String in known():
		answers[Words.say(NAMES[id])] = _say_it.bind(id)
	answers[Words.say("I don't know who you were.")] = _game.talk.cancel
	_game.talk.say("", _about["looks"], answers)


func _say_it(id: String) -> void:
	if id == _about["name"]:
		_right()
	else:
		_game.talk.say("", "You said it out loud. The wind went by, and that was all. It wasn't his.")


func _right() -> void:
	_game.impact.sound.play("parry", -4.0, 0.6)
	_game.talk.say("", _about["right"], {}, func() -> void: _game._after_talk(_game.record.story.act(["flag:" + str(_about["flag"])] + _about.get("gives", []), _game.record)))


func signs() -> Array[Dictionary]:
	if named() or place([0, 0]).distance_to(_game.hero.position) > 18.0 or not (_game.record.story.tasks.has(TASK) or nearest()):
		return []
	return [{"at": place([0, 0]) + Vector3(0, 2.0, 0), "seal": "坟", "ink": PaperTheme.INK, "text": "No name on it" if row() == 1 else "Seven boards, and nothing on them"}]


func _build() -> void:
	_written = named()
	for i: int in row():
		var paint: Brushwork = Brushwork.new()
		paint._cone(Vector3(0, -0.1, 0.5), 0.78, Vector3(0, 0.42, 0.5), 0.3, Brushwork.EARTH, 9)
		paint.box(Vector3(-0.2, 0, -0.42), Vector3(0.2, 1.15, -0.34), Brushwork.PLANK)
		if _written:
			for stroke: int in 5:
				paint.box(Vector3(-0.09 + 0.02 * (stroke % 2), 0.95 - stroke * 0.14, -0.335), Vector3(0.09 - 0.03 * (stroke % 3), 0.99 - stroke * 0.14, -0.325), Brushwork.INK, 0.0)
		_thing(paint, str(_about.get("thing", "")))
		var node: MeshInstance3D = CellarRoom.made_of(paint)
		_game.scenery.add_child(node)
		node.position = place([(i - (row() - 1) * 0.5) * APART, 0])
		_built.append(node)


func _thing(paint: Brushwork, what: String) -> void:
	var top: Vector3 = Vector3(0, 0.42, 0.55)
	match what:
		"shoes":
			for x: float in [-0.14, 0.1]:
				paint.box(top + Vector3(x - 0.06, 0, -0.14), top + Vector3(x + 0.06, 0.07, 0.16), Brushwork.INK, 0.6)
				paint.box(top + Vector3(x - 0.05, 0.07, -0.14), top + Vector3(x + 0.05, 0.13, 0.0), Brushwork.DARK, 0.4)
		"ladle":
			paint._cone(top + Vector3(-0.35, 0.5, 0), 0.03, top + Vector3(0.1, 0.05, 0.05), 0.03, Brushwork.WOOD, 5)
			paint._dish(top + Vector3(0.16, 0.0, 0.05), 0.15, 0.1, Brushwork.EARTH)
		"flute":
			paint._cone(top + Vector3(-0.34, 0.05, 0.1), 0.035, top + Vector3(0.34, 0.09, 0.0), 0.035, Brushwork.REED_GREEN, 6)
		"dice":
			for i: int in 3:
				var at: Vector3 = top + Vector3(-0.2 + 0.19 * i, 0, 0.06 * (i % 2))
				paint.box(at, at + Vector3(0.12, 0.12, 0.12), Brushwork.WALL, 0.7)
				paint.box(at + Vector3(0.045, 0.121, 0.045), at + Vector3(0.075, 0.124, 0.075), Brushwork.RED, 0.0)
		"float":
			paint._cone(top + Vector3(0, 0.0, 0), 0.1, top + Vector3(0, 0.2, 0), 0.03, Brushwork.RED, 7)
			paint._cone(top + Vector3(0, 0.2, 0), 0.012, top + Vector3(0.05, 0.5, 0), 0.012, Brushwork.INK, 4)


func leave() -> void:
	for one: Node3D in _built:
		one.queue_free()
	_built.clear()
