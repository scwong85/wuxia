class_name Bouts
extends SetPiece
## Old soldiers stand in a ring, and one after the other steps into it. Nobody else interferes, and each is better than the one before.
## The bands of the piece are the bouts.   "men": how many stand around   "yard": metres to them   "gives", "gear": for having won them all

const FIRST: int = 160000  ## the tide of the first bout, see SetPiece.MOST
const REACH: float = 2.6
const AWAY: float = 22.0
const REST: float = 3.4  ## seconds between two bouts
const HEALS: float = 0.25

var bout: int = 0  ## the one that is fought now, from 1
var _men: Array[Person] = []
var _rests: float = 0.0


func tick(delta: float) -> void:
	for i: int in bands():
		if i + 1 != bout:
			band(i).absent = true
	if spent() and bout == 0 and _men.is_empty() or not _near(place([0, 0]), 32.0):
		return
	if _men.is_empty():
		_line_up()
	for one: Person in _men:
		one.tick(delta)
	if spent():
		return
	if _game.tide != _tide:
		if _game.tide > FIRST and _game.tide <= FIRST + bands():
			_follow(_game.tide)
		_tide = _game.tide
	if bout == 0:
		return
	var now: Band = band(bout - 1)
	if not _near(place([0, 0]), AWAY):
		_break_off()
	elif now.gone:
		_rests += delta
		if _rests > REST:
			_rests = 0.0
			if bout == bands():
				bout = 0
				_say("won", "bout_caller", "That's the lot of us. Sit down a minute. No? Well, then take this, it was meant for the best of the company, and I've never known who that was.")
				finish(_about)
			elif _game.shared.keeps():
				_go_to(FIRST + bout + 1)


func _follow(tide: int) -> void:
	super(tide)
	bout = tide - FIRST
	_rests = 0.0
	var now: Band = band(bout - 1)
	now.gone = false
	now.absent = false
	if bout > 1:
		_game.hero.heal(_game.hero.most_health * HEALS)
	_game.hud.announce(Words.say("Bout %d of %d") % [bout, bands()], "")
	_said.erase("next")
	_say("next", "bout_caller", ["Pan first. He's got a bad knee. Don't look at the knee.", "Good! Now Old Wei. He taught the rest of us.", "And now me."][bout - 1])


func _break_off() -> void:
	for i: int in bands():
		if band(i).here:
			_game.take_away(band(i).scatter())
		band(i).fallen.clear()
		band(i).gone = false
		band(i).paid = false
	bout = 0
	_said.clear()


func busy() -> bool:
	return bout > 0


func back() -> float:
	return 1.0


func status() -> String:
	return Words.say("Bout %d of %d") % [bout, bands()] if bout > 0 else ""


func at_hand() -> Dictionary:
	if spent() or bout > 0 or _game.in_fight() or _men.is_empty() or place([0, 0]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Step into the ring"), "call": func() -> void: _go_to(FIRST + 1)}


func signs() -> Array[Dictionary]:
	if spent() or bout > 0 or place([0, 0]).distance_to(_game.hero.position) > 16.0:
		return []
	return [{"at": place([0, 0]) + Vector3(0, 1.6, 0), "seal": "擂", "ink": PaperTheme.INK, "text": "A ring, and nobody in it"}]


func _line_up() -> void:
	for i: int in int(_about["men"]):
		var turn: float = TAU * (i + 0.5) / int(_about["men"])
		var one: Person = Person.new("Shieldman" if i % 3 == 0 else "Soldier", "")
		_game.scenery.add_child(one)
		one.position = place([sin(turn) * float(_about["yard"]), cos(turn) * float(_about["yard"])])
		one.rotation.y = turn + PI
		one.live(["arms_folded", "hands_back", "idle"][i % 3])
		_men.append(one)


func leave() -> void:
	for one: Person in _men:
		one.queue_free()
	_men.clear()
