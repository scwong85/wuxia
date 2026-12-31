class_name HideAndSeek
extends SetPiece
## A child who has hidden in the reeds and will not come out. The stalks shake where they giggle, and there is nothing to fight.
## "spots": where they hide, one after another   "look": see Appearance   "gives", "gear"

const FOUND: float = 1.9
const HEARD: float = 19.0
const EVERY: float = 2.7  ## seconds between two giggles
const LONG: float = 0.8
const PACE: float = 7.0

var _at: int = 0
var _time: float = 0.0
var _child: Person
var _goal: Vector3 = Vector3.INF
var _done: bool = false


func tick(delta: float) -> void:
	if _child != null:
		_run(delta)
	if spent() or _done or not _near(place(_about["spots"][_at]), HEARD):
		return
	_say("begins", "", "Somebody giggled, down in the reeds. It was the kind of giggle that has a hand over it.")
	_time += delta
	if _goal != Vector3.INF:
		return
	var here: Vector3 = place(_about["spots"][_at])
	if giggles():
		_game.zone.reeds.others.append(here + Vector3(sin(_time * 9.0), 0, cos(_time * 7.0)) * 0.25)
	if _near(here, FOUND):
		_find(here)


func giggles() -> bool:
	return fmod(_time, EVERY) < LONG


func _find(here: Vector3) -> void:
	if _child == null:
		_child = Person.new("Hero")
		_game.scenery.add_child(_child)
		_child.dress(Appearance.stranger(int(_about["look"])), {}, Color("#8d8a80"))
		_child.scale = Vector3.ONE * 0.64
		_child.position = here
		_child.play("idle", 0.0)
	_game.impact.sound.play("swap", 0.0, 1.5)
	_time = 0.0
	_at += 1
	if _at < _about["spots"].size():
		_say("found%d" % _at, _about["who"], ["That doesn't count! You looked! Close your eyes!", "You're good at this. Grandpa always looks in the well."][_at - 1])
		_goal = place(_about["spots"][_at])
		return
	_done = true
	_child.live("idle", 0.2)
	_say("last", _about["who"], "All right, you win. Nobody's looked for me for so long. They all went by with their shovels, and nobody looked.")
	_say("gift", _about["who"], "This was lying in there. You can have it. I've got two.")
	finish(_about)


func _run(delta: float) -> void:
	if _goal != Vector3.INF:
		var way: Vector3 = (_goal - _child.position) * Vector3(1, 0, 1)
		if _child.player.assigned_animation != "run":
			_child.play("run", 0.1, 1.3)
		_child.rotation.y = atan2(way.x, way.z)
		_child.position = _child.position.move_toward(_goal, PACE * delta)
		_game.zone.reeds.others.append(_child.position)
		if way.length() < 0.2:
			_goal = Vector3.INF
			_child.visible = false
	elif _done:
		_child.visible = true
		_child.rotation.y = atan2(_game.hero.position.x - _child.position.x, _game.hero.position.z - _child.position.z)
	_child.tick(delta)


func signs() -> Array[Dictionary]:
	if spent() or _done or _goal != Vector3.INF or not giggles() or _time <= 0.0:
		return []
	var here: Vector3 = place(_about["spots"][_at])
	if here.distance_to(_game.hero.position) > HEARD:
		return []
	return [{"at": here + Vector3(0, 2.6, 0), "seal": "嘻", "ink": PaperTheme.GOOD, "text": "", "always": true}]


func leave() -> void:
	if _child != null:
		_child.queue_free()
