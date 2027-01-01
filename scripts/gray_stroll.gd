class_name GrayStroll
extends SetPiece
## A man in gray who walks away with a book, and does not hurry. Nobody catches up with him, however fast they run, and he waits for whoever falls back.
##   "path": [[x, z], ...]   "lines": {corner of the path: what is told there}   "cart": [x, z, degrees] that waits for him   "ends": effects

const PACE: float = 4.3
const FAST: float = 6.4
const NEAR: float = 6.5
const FAR: float = 15.0
const DRIVES: float = 2.8  ## seconds in which the cart leaves

var _gray: Person = null
var _driver: Person = null
var _cart: Node3D = null
var _mule: Node3D = null
var _next: int = 1
var _left: float = DRIVES


func on() -> bool:
	return not spent() and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return _gray != null


func back() -> float:
	return 3.0


func status() -> String:
	return Words.say("After him!")


func signs() -> Array[Dictionary]:
	return [{"at": _gray.position + Vector3(0, 2.5, 0), "seal": "灰", "ink": PaperTheme.SEAL, "text": "The man in gray", "always": true}] if busy() else [] as Array[Dictionary]


func tick(delta: float) -> void:
	if not on():
		if _gray != null:
			leave()
		return
	if _gray == null:
		_come()
	_gray.tick(delta)
	if _driver != null:
		_driver.tick(delta)
	if _next < _about["path"].size():
		_walk(delta)
		return
	_left -= delta
	var off: Vector3 = Vector3(sin(_cart.rotation.y), 0, cos(_cart.rotation.y)) * 7.0 * delta
	for one: Node3D in [_cart, _mule, _driver, _gray]:
		one.position += off
	if _left <= 0.0:
		leave()
		finish({"gives": _about["ends"]})


func _walk(delta: float) -> void:
	var goal: Vector3 = place(_about["path"][_next])
	var far: float = Fighter.flat(_gray.position).distance_to(Fighter.flat(_game.hero.position))
	var pace: float = FAST if far < NEAR else 0.0 if far > FAR else PACE
	if pace == 0.0:
		_gray.face(_game.hero.position - _gray.position)
		if _gray.player.assigned_animation != "idle":
			_gray.play("idle", 0.2)
		return
	if _gray.player.assigned_animation != "run":
		_gray.play("run", 0.2)
	_gray.player.speed_scale = 0.55 if pace == PACE else 0.8
	var way: Vector3 = goal - _gray.position
	way.y = 0.0
	_gray.face(way)
	_gray.position += way.limit_length(pace * delta)
	_gray.position.y = Fighter.land.surface(Fighter.flat(_gray.position), _gray.position.y + 0.6)
	if way.length() < 0.3:
		if _about["lines"].has(str(_next)):
			_say("at%d" % _next, "", _about["lines"][str(_next)])
		_next += 1
		if _next == _about["path"].size():
			_gray.live("sit")
			_gray.position = _cart.position + Vector3(0, 0.75, 0)
			_game.impact.sound.play("land")


func _come() -> void:
	_gray = gray_man(23)
	_gray.carry("book")
	_gray.position = place(_about["path"][0])
	_driver = gray_man(31)
	var cart: Array = _about["cart"]
	_cart = CellarRoom.made_of(_cart_paint())
	_game.scenery.add_child(_cart)
	_cart.position = place(cart)
	_cart.rotation.y = deg_to_rad(float(cart[2]))
	var ahead: Vector3 = Vector3(sin(_cart.rotation.y), 0, cos(_cart.rotation.y))
	_mule = Place.single("Mule")
	_game.scenery.add_child(_mule)
	_mule.position = _cart.position + ahead * 2.6
	_mule.rotation.y = _cart.rotation.y
	_driver.position = _cart.position + ahead * 0.9 + Vector3(0, 0.55, 0)
	_driver.rotation.y = _cart.rotation.y
	_driver.live("sit")


## Gray from head to foot, as all of them are.
func gray_man(look: int) -> Person:
	var made: Person = Person.new("Hero")
	_game.scenery.add_child(made)
	var face: Dictionary = Appearance.stranger(look)
	face["outfit"] = 0
	face["dye"] = -1
	made.dress(face, {}, Color("#77787c"))
	return made


## Full of books, with a white sheet over them.
static func _cart_paint() -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.8, 0.62, -1.3), Vector3(0.8, 0.74, 1.3), Brushwork.PLANK)
	for side: float in [-1.0, 1.0]:
		paint.box(Vector3(side * 0.8 - 0.05, 0.74, -1.3), Vector3(side * 0.8 + 0.05, 1.0, 1.3), Brushwork.PLANK.darkened(0.1))
		for spoke: int in 8:
			var turn: float = TAU * spoke / 8.0
			paint._cone(Vector3(side * 0.96, 0.52, -0.1), 0.06, Vector3(side * 0.96, 0.52 + cos(turn) * 0.48, -0.1 + sin(turn) * 0.48), 0.05, Brushwork.PLANK.darkened(0.3), 4)
	paint.box(Vector3(-0.68, 0.74, -1.15), Vector3(0.68, 1.16, 0.5), Color("f4f1e8"))
	return paint


func leave() -> void:
	for one: Node3D in [_gray, _driver, _cart, _mule]:
		if one != null:
			one.queue_free()
	_gray = null
	_driver = null
	_cart = null
	_mule = null
	_next = 1
	_left = DRIVES
