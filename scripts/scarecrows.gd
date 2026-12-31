class_name Scarecrows
extends SetPiece
## Seven scarecrows on a bean patch, and one of them breathes: a raider who keeps watch for those who lie around it. Strike that one first,
## and they run. Strike any other, and they are here.   "spots": where they stand   "gives", "gear": for the right one

const REACH: float = 15.0  ## metres from which on it can be seen

var _breathes: int
var _time: float = 0.0
var _thing: int = -1
var _raised: bool = false
var _runs: Person
var _ran: float = 0.0


func _init(game: Journey, index: int, about: Dictionary) -> void:
	super(game, index, about)
	_breathes = hash([game.plan.get("ground", 0), index]) % (_about["spots"] as Array).size()
	Events.thing_struck.connect(_on_struck)


func tick(delta: float) -> void:
	if not band().here and not band().paid:
		band().gone = not _raised
	if _runs != null:
		_ran += delta
		if _ran > 1.6:
			_runs.position += _runs.basis.z.normalized() * 5.4 * delta
		if _ran > 1.6 and _ran - delta <= 1.6:
			_runs.rotation.y = atan2(_runs.position.x - _game.hero.position.x, _runs.position.z - _game.hero.position.z)
			_runs.play("run", 0.1, 1.1)
		if _ran > 5.0:
			_runs.queue_free()
			_runs = null
			return
		_runs.tick(delta)
	if spent() or not _near(place([0, 0]), REACH):
		return
	_time += delta
	if _thing < 0:
		var there: PackedInt32Array = _game.things().near("Scarecrow", place(_about["spots"][_breathes]), 1.0)
		_thing = there[0] if not there.is_empty() else -1
		return
	# In and out like somebody who tries hard not to, and now and then they swallow.
	_game.things().swell(_thing, 0.055 * sin(_time * 2.1) + (0.05 if fmod(_time, 5.3) < 0.16 else 0.0))


func _on_struck(kind: String, at: Vector3, _way: Vector3, from: Fighter, _broke: bool) -> void:
	if kind != "Scarecrow" or spent() or _raised or at.distance_to(place([0, 0])) > REACH or from is Foe:
		return
	if at.distance_to(place(_about["spots"][_breathes])) < 0.8:
		_runs = Person.new("Bandit")
		_game.scenery.add_child(_runs)
		_runs.position = at
		_runs.play("broken", 0.0)
		_game.impact.sound.play("shatter", 0.0, 1.3)
		_say("right", "scarecrow", "All right! All right! I'm straw, I'm straw, don't hit me again! …Boys, they know! RUN!")
		_say("run", "", "On all sides of the beans the reeds began to shake, and every one of the lines went away from you.")
		finish(_about)
	else:
		_raised = true
		_say("wrong", "", "That one was straw. It fell over with a rustle. And then there was more rustling, on all four sides, and that wasn't straw.")
		finish()


func leave() -> void:
	Events.thing_struck.disconnect(_on_struck)
	if _runs != null:
		_runs.queue_free()
