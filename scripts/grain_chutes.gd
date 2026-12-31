class_name GrainChutes
extends CellarRoom
## The last room: somebody still guards the rice, and he hardly feels a blow. Above his head hang chutes full of it, each on a rope.
## Whoever pulls the rope while he stands below buries him to the neck.
##   "ropes": [x, ...]   "rope_z", "pours_z": where one pulls and where it comes down
##   Its first band is the one who guards it, the second whoever has come after him.

const REACH: float = 1.9
const FALLS_IN: float = 0.55
const WIDE: float = 2.1
const FULL_AGAIN: float = 11.0
const BURIED: float = 4.8
const DEEP_IN: float = 1.3  ## and while he is buried
const TOUGH: float = 0.4  ## the share of a blow that he feels while he stands free
const SHARE: float = 0.1  ## of his health that the rice itself takes

var buried: int = 0
var _empty: PackedFloat32Array = []  ## seconds until each is full again
var _falls: Array[Dictionary] = []  ## {i, left}
var _count: int = 0
var _under: Dictionary[Foe, float] = {}
var _ropes: Array[MeshInstance3D] = []
var _streams: Array[MeshInstance3D] = []
var _piles: Array[MeshInstance3D] = []
var _danger: Danger
var _met: bool = false
var _gone_for: float = 0.0


func first() -> int:
	return 253000


func guard() -> Foe:
	for i: int in bands():
		for foe: Foe in band(i).foes:
			if foe.alive() and not foe.waiting and foe.rank() != "fodder":
				return foe
	return null


func rope(i: int) -> Vector3:
	return place([_about["ropes"][i], _about["rope_z"]])


func pours(i: int) -> Vector3:
	return place([_about["ropes"][i], _about["pours_z"]])


func on() -> bool:
	return not spent() and guard() != null


func fights() -> bool:
	return on() and range(bands()).any(func(i: int) -> bool: return band(i).here and band(i).up() and band(i).mood in [Band.Mood.FIGHT, Band.Mood.BACK])


func room(delta: float) -> void:
	if _ropes.is_empty():
		if _near(place([0, 0]), 24.0):
			_build()
		return
	for i: int in _empty.size():
		_empty[i] = maxf(_empty[i] - delta, 0.0)
		_ropes[i].scale.y = move_toward(_ropes[i].scale.y, 0.8 if _empty[i] > 0.0 else 1.0, delta)
	var shown: Array[Dictionary] = []
	for one: Dictionary in _falls.duplicate():
		one["left"] = float(one["left"]) - delta
		shown.append({"at": pours(one["i"]), "wide": WIDE, "share": clampf(1.0 - float(one["left"]) / FALLS_IN, 0.0, 1.0)})
		_streams[one["i"]].visible = true
		if float(one["left"]) <= 0.0:
			_falls.erase(one)
			_land(one["i"])
	_danger.show_all(shown)
	for i: int in _piles.size():
		_piles[i].scale = Vector3.ONE * maxf(_piles[i].scale.x - delta * 0.09, 0.02)
	if spent():
		return
	var he: Foe = guard()
	if he != null:
		_under[he] = maxf(_under.get(he, 0.0) - delta, 0.0)
		he.dull = DEEP_IN if _under[he] > 0.0 else 1.0 if he.state == Fighter.Kind.BROKEN else TOUGH
		if _under[he] > 0.0 and he.state != Fighter.Kind.BROKEN and he.alive():
			he.break_open()
	if inside() and _game.record.story.flags.has(str(_about["once"])):
		_say("again", "", "The news about the rice had gotten around. Somebody new was sitting on the last of the sacks, and he hadn't been asked to.")
	if fallen() > 0:
		_say("plain", "", trick())
	_met = _met or he != null
	if _met and range(bands()).all(func(i: int) -> bool: return not band(i).up()) and he == null:
		_gone_for += delta
		if _gone_for > 1.0:
			win()
	else:
		_gone_for = 0.0


func _land(i: int) -> void:
	_piles[i].scale = Vector3.ONE
	_game.impact.sound.play("body_heavy", 3.0, 0.6)
	_game.camera.kick(Vector3.DOWN, 0.9)
	_game.hero.show_art("quake", pours(i), Vector3.BACK, 1.3)
	var gone: Tween = _streams[i].create_tween()
	gone.tween_interval(0.35)
	gone.tween_callback(func() -> void: _streams[i].visible = false)
	for foe: Foe in _game.foes:
		if foe.alive() and Fighter.flat(foe.position - pours(i)).length() < WIDE:
			_under[foe] = BURIED
			buried += 1
			foe.break_open()
			if _game.shared.keeps():
				foe.health = maxf(foe.health - foe.most_health * SHARE, 1.0)
			_say("buried%d" % mini(buried, 2), "keeper" if not _game.record.story.flags.has(str(_about["once"])) else "", ["That's forty days of rations you've got on the floor there! That has to be written down!", "And that's forty more!"][mini(buried, 2) - 1])
	var way: Vector3 = _game.hero.position - pours(i)
	way.y = 0.0
	if way.length() < WIDE and _game.hero.alive():
		strike_hero(way.normalized() if way.length() > 0.05 else Vector3.BACK, 0.06)


func _follow(tide: int) -> void:
	super(tide)
	if tide == over():
		return
	var said: int = tide - first() - 1
	_count = said / 4
	var i: int = said % 4
	if i < _empty.size():
		_empty[i] = FULL_AGAIN
		_falls.append({"i": i, "left": FALLS_IN})
		_game.impact.sound.play("swap", 1.0, 0.7)


func _below(i: int) -> bool:
	var he: Foe = guard()
	return he != null and Fighter.flat(he.position - pours(i)).length() < WIDE


func at_hand() -> Dictionary:
	if not on() or _ropes.is_empty() or not _game.hero.alive():
		return {}
	for i: int in _empty.size():
		if rope(i).distance_to(_game.hero.position) < REACH and _empty[i] <= 0.0:
			return {"text": Words.say("Pull the rope   ·   he's under it" if _below(i) else "Pull the rope"), "call": func() -> void: _go_to(first() + 1 + mini(_count + 1, 240) * 4 + i)}
	return {}


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not on() or _ropes.is_empty() or not inside():
		return made
	for i: int in _empty.size():
		if _empty[i] <= 0.0:
			made.append(LeadMark.sign_over(rope(i) + Vector3(0, 2.3, 0), "拉", "Now!") if _below(i) else {"at": rope(i) + Vector3(0, 2.3, 0), "seal": "绳", "ink": PaperTheme.INK, "text": ""})
	return made


func busy() -> bool:
	return fights()


func status() -> String:
	var he: Foe = guard()
	return Words.say("Buried to the neck! Strike him!") if he != null and _under.get(he, 0.0) > 0.0 else Words.say("Get him under a chute and pull the rope")


func trick() -> String:
	return "Stand at a rope and let him come to you. When he's under the chute, pull. Buried in rice, he feels every blow."


func back() -> float:
	return 2.5


func _build() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for i: int in _about["ropes"].size():
		_empty.append(0.0)
		var line: Brushwork = Brushwork.new()
		line._cone(Vector3(0, 0.7, 0), 0.05, Vector3(0, 3.4, 0), 0.04, Brushwork.REED, 5)
		line._cone(Vector3(0, 0.55, 0), 0.11, Vector3(0, 0.78, 0), 0.09, Brushwork.RED, 6)
		_ropes.append(made_of(line))
		_game.scenery.add_child(_ropes[i])
		_ropes[i].position = rope(i)
		var chute: Brushwork = Brushwork.new()  # up at the wall, so that it hides nobody
		var way: float = (pours(i) - rope(i)).z
		chute._cone(Vector3(0, 3.7, -0.4), 0.62, Vector3(0, 3.0, way * 0.45), 0.3, Brushwork.PLANK, 6)
		var wood: MeshInstance3D = made_of(chute)
		_ropes[i].add_child(wood)
		var fall: Brushwork = Brushwork.new()
		fall._cone(Vector3(0, 3.0, way * 0.45 - way), 0.28, Vector3.ZERO, 0.8, RICE, 7)
		_streams.append(made_of(fall))
		_game.scenery.add_child(_streams[i])
		_streams[i].position = pours(i)
		_streams[i].visible = false
		var pile: Brushwork = Brushwork.new()
		pile._cone(Vector3.ZERO, 1.7, Vector3(0, 0.5, 0), 0.8, RICE, 10)
		pile._cone(Vector3(0, 0.5, 0), 0.8, Vector3(0, 0.78, 0), 0.15, RICE.lightened(0.2), 10)
		_piles.append(made_of(pile))
		_game.scenery.add_child(_piles[i])
		_piles[i].position = pours(i)
		_piles[i].scale = Vector3.ONE * 0.02


func leave() -> void:
	super()
	for one: Node3D in _ropes + _streams + _piles + ([_danger] if _danger != null else []):
		one.queue_free()
	_ropes.clear()
	_streams.clear()
	_piles.clear()
	_empty.clear()
	_falls.clear()
	_danger = null
