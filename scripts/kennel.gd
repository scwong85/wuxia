class_name Kennel
extends SetPiece
## A cage with big dogs in it, and the man they belong to on his round. Whoever opens it while he is away has three friends for a while: they hold
## enemies by the sleeve. Whoever fights him first finds them on the other side, for he whistles, and then it is open too.
##   "cage": [x, z] of the piece   "gate": where one opens it   "whistle": metres within which he can open it   "for": seconds that they stay
##   Its first band is the master, the second the dogs as enemies, who are not there before he whistles.   "gives", "gear"

const FIRST: int = 256000  ## one more: opened by a hero, two more: by their master
const DOGS: int = 3
const REACH: float = 2.4
const PACE: float = 6.4
const BITES_AT: float = 1.35
const HOLDS: float = 1.7  ## seconds that they hold on to somebody
const RESTS: float = 2.6
const HUNTS: float = 13.0  ## metres around the hero in which they look for somebody
const TIME_TO_WHISTLE: float = 2.6
const HARM: float = 0.03

var opened: int = 0  ## by a hero, or by their master
var left: float = 0.0  ## seconds that they still stay with the hero
var held: int = 0
var _dogs: Array[Person] = []
var _rest: PackedFloat32Array = []
var _aims: Array[Foe] = []
var _holding: PackedFloat32Array = []
var _cage: MeshInstance3D
var _door: MeshInstance3D
var _whistles: float = 0.0


func cage() -> Vector3:
	return place(_about["cage"])


func gate() -> Vector3:
	return place(_about["gate"])


func master() -> Foe:
	return band().foes[0] if not band().foes.is_empty() and band().foes[0].alive() else null


func friends() -> bool:
	return opened == 1 and left > 0.0


func tick(delta: float) -> void:
	band(1).absent = opened != 2 and not band(1).here
	if _cage == null:
		if _near(cage(), 34.0) and not spent():
			_build()
		return
	if _game.tide != _tide:
		if _game.tide in [FIRST + 1, FIRST + 2]:
			_follow(_game.tide)
		_tide = _game.tide
	_keep_here(band().foes, Vector2(-11, -2.6), Vector2(12, 19))
	if opened == 0:
		if _near(cage(), 11.0):
			_say("near", "", "You heard them before you saw them, and what you heard was breathing. There were three of them, each as big as a calf, with red cords around their necks. They weren't barking. They were waiting to be told.")
		_wait_for_the_whistle(delta)
	elif friends():
		left -= delta
		for i: int in _dogs.size():
			_run_along(i, delta)
		if left <= 0.0:
			_say("home", "", "The biggest one stopped and put its nose up. Somewhere, somebody was cooking. It looked at you, not without regret, and then all three of them were gone.")
	elif opened == 1:
		for one: Person in _dogs:
			_go(one, (one.position - _game.hero.position) * Vector3(1, 0, 1), delta)
			one.tick(delta)
		left -= delta
		if left < -4.0:
			_send_off()
	for i: int in _dogs.size():
		if opened == 0:
			_dogs[i].tick(delta)
	if not spent() and band().paid and (opened != 2 or band(1).paid):
		_over()


func _wait_for_the_whistle(delta: float) -> void:
	var he: Foe = master()
	if not _game.shared.keeps() or he == null or not fights():
		_whistles = 0.0
		return
	if he.position.distance_to(gate()) < float(_about["whistle"]):
		_whistles += delta
	if _whistles > TIME_TO_WHISTLE:
		_go_to(FIRST + 2)


func _follow(tide: int) -> void:
	super(tide)
	if opened != 0:
		return
	opened = tide - FIRST
	_game.impact.sound.play("break", 0.0, 1.2)
	_door.rotation.y = -1.9
	if opened == 1:
		left = float(_about["for"])
		_say("open", "", "You pulled the pin out. The first one came and stood in front of you and smelled your hand, all of it, back and front, taking its time. Then it leaned on you. It nearly knocked you down.")
	else:
		_say("whistle", "", "He put two fingers in his mouth and whistled, and the cage door flew open all by itself.")
		for one: Person in _dogs:
			one.queue_free()
		_dogs.clear()


# --- As friends

func _run_along(i: int, delta: float) -> void:
	var one: Person = _dogs[i]
	_rest[i] = maxf(_rest[i] - delta, 0.0)
	var foe: Foe = _aims[i]
	if foe != null and (not is_instance_valid(foe) or not foe.alive() or foe.position.distance_to(_game.hero.position) > HUNTS + 4.0):
		foe = null
		_aims[i] = null
		_holding[i] = 0.0
	one.tick(delta)
	if _holding[i] > 0.0 and foe != null:
		_holding[i] -= delta
		var out: Vector3 = (one.position - foe.position) * Vector3(1, 0, 1)
		one.rotation.y = atan2(-out.x, -out.z)
		if _holding[i] <= 0.0:
			_rest[i] = RESTS
			_aims[i] = null
		return
	if foe == null and _rest[i] <= 0.0:
		foe = _somebody(one)
		_aims[i] = foe
	if foe != null:
		var to: Vector3 = (foe.position - one.position) * Vector3(1, 0, 1)
		if to.length() > BITES_AT:
			_go(one, to, delta)
		else:
			_bite(i, foe)
		return
	var beside: Vector3 = _game.hero.position + Vector3(1.9, 0, 0).rotated(Vector3.UP, _game.hero.rotation.y + PI * (0.25 + 0.75 * i)) - one.position
	beside.y = 0.0
	if beside.length() > 16.0:
		one.position = Fighter.land.footing(Fighter.flat(_game.hero.position - _game.hero.facing() * 2.0), _game.hero.position.y + 0.4)
	elif beside.length() > 1.1:
		_go(one, beside, delta)
	elif one.player.assigned_animation != "idle":
		one.play("idle", 0.2)


func _go(one: Person, to: Vector3, delta: float) -> void:
	if to.length() < 0.05:
		return
	if one.player.assigned_animation != "run":
		one.play("run", 0.12)
	one.rotation.y = lerp_angle(one.rotation.y, atan2(to.x, to.z), minf(delta * 12.0, 1.0))
	one.position = Fighter.land.footing(Fighter.flat(one.position + to.normalized() * minf(PACE * delta, to.length())), one.position.y + 0.4)


## Somebody who fights near the hero and whom no other of them has.
func _somebody(one: Person) -> Foe:
	var found: Foe = null
	for foe: Foe in _game.foes:
		if not foe.alive() or foe.waiting or foe.unaware or foe.unseen or _aims.has(foe) or foe.position.distance_to(_game.hero.position) > HUNTS:
			continue
		if not _game.bands.any(func(its: Band) -> bool: return its.mood == Band.Mood.FIGHT and its.foes.has(foe)):
			continue
		if found == null or foe.position.distance_to(one.position) < found.position.distance_to(one.position):
			found = foe
	return found


func _bite(i: int, foe: Foe) -> void:
	held += 1
	_dogs[i].play("tug", 0.08)
	_holding[i] = HOLDS
	_game.impact.sound.play("contact_pole", -2.0, 1.3)
	_say("held", "", "It took hold of his sleeve and sat down. It didn't growl. It just looked at you, over the arm, as if to say: well, go on.")
	if _game.shared.keeps():
		foe.health = maxf(foe.health - foe.most_health * HARM, 1.0)
		if foe.state != Fighter.Kind.BROKEN and foe.resist < 0.6:
			foe.be_held(Power.Hold.THREAD, HOLDS * 1000.0)


func _over() -> void:
	if opened == 1:
		_say("over", "", "He'd been their master for nine years, and they lay there and watched him lose. One of them yawned.")
	finish({"gives": _about["gives"] + (["flag:kennel_open"] if opened != 0 else []), "gear": _about["gear"]})


func at_hand() -> Dictionary:
	if _cage == null or not _game.hero.alive() or gate().distance_to(_game.hero.position) > REACH:
		return {}
	if opened == 0 and not spent():
		return {"text": Words.say("Pull the pin out"), "call": func() -> void: _go_to(FIRST + 1)}
	if opened != 0 and not fights() and not _game.record.story.flags.has("kennel_straw"):
		return {"text": Words.say("Look into the cage"), "call": _look_in}
	return {}


func _look_in() -> void:
	_game._say_all("", ["There was a straw man in the cage. It was what they'd been taught on. It hung from the bars by its arms, and it had been bitten so often that it was mostly string.",
			"They'd dressed it, so the dogs would know what to look for. A white shirt. It had been a good one once, with small, even stitches, and it was exactly the same size as all the others.",
			"The throat was gone."],
			{}, func() -> void: _game._after_talk(_game.record.story.act(["flag:kennel_straw", "xp:30"], _game.record)))


func signs() -> Array[Dictionary]:
	if _cage == null or gate().distance_to(_game.hero.position) > 24.0:
		return []
	if opened == 0 and not spent() and master() != null:
		if fights() or master().position.distance_to(gate()) < float(_about["whistle"]):
			return [{"at": gate() + Vector3(0, 2.7, 0), "seal": "獒", "ink": PaperTheme.SEAL, "text": Words.say("He's near them")}]
		return [LeadMark.sign_over(gate() + Vector3(0, 2.7, 0), "开", "He's away. Open it!")]
	if opened != 0 and not fights() and not _game.record.story.flags.has("kennel_straw"):
		return [{"at": gate() + Vector3(0, 2.7, 0), "seal": "看", "ink": PaperTheme.INK, "text": Words.say("Something hangs in the cage")}]
	return []


func busy() -> bool:
	return friends() or not spent() and fights()


func status() -> String:
	return Words.say("The dogs stay with you: %d") % ceili(left) if friends() else Words.say("Keep moving. Whoever is held by the sleeve is struck")


func trick() -> String:
	return "Wait until their master is at the far end of his round, and open the cage. Then the dogs are yours."


func back() -> float:
	return 1.5


# --- The cage

func _build() -> void:
	var paint: Brushwork = Brushwork.new()
	for x: int in 9:
		for z: float in [-1.5, 1.5]:
			if z > 0.0 and x in [3, 4, 5]:
				continue
			paint.box(Vector3(-2.4 + x * 0.6 - 0.07, 0, z - 0.07), Vector3(-2.4 + x * 0.6 + 0.07, 1.9, z + 0.07), Brushwork.WOOD)
	for side: float in [-2.4, 2.4]:
		for z: int in 4:
			paint.box(Vector3(side - 0.07, 0, -0.9 + z * 0.6 - 0.07), Vector3(side + 0.07, 1.9, -0.9 + z * 0.6 + 0.07), Brushwork.WOOD)
	for z: float in [-1.5, 1.5]:
		paint.box(Vector3(-2.55, 1.85, z - 0.1), Vector3(2.55, 2.0, z + 0.1), Brushwork.PLANK)
	for side: float in [-2.4, 2.4]:
		paint.box(Vector3(side - 0.1, 1.85, -1.5), Vector3(side + 0.1, 2.0, 1.5), Brushwork.PLANK)
	# The straw man they were taught on.
	paint.box(Vector3(-2.0, 1.05, -1.32), Vector3(-1.0, 1.15, -1.22), Brushwork.PLANK)
	paint.box(Vector3(-1.72, 0.55, -1.4), Vector3(-1.28, 1.2, -1.15), Brushwork.RUSH_TIP)
	paint._cone(Vector3(-1.5, 1.25, -1.27), 0.14, Vector3(-1.42, 1.5, -1.2), 0.12, Brushwork.REED, 7)
	paint._cone(Vector3(-1.5, 0.1, -1.27), 0.08, Vector3(-1.5, 0.55, -1.27), 0.13, Brushwork.REED, 6)
	_cage = CellarRoom.made_of(paint)
	_game.scenery.add_child(_cage)
	_cage.position = cage()
	var leaf: Brushwork = Brushwork.new()
	for x: int in 4:
		leaf.box(Vector3(x * 0.55, 0.1, -0.06), Vector3(x * 0.55 + 0.12, 1.8, 0.06), Brushwork.WOOD)
	for high: float in [0.4, 1.3]:
		leaf.box(Vector3(0, high, -0.08), Vector3(1.8, high + 0.14, 0.08), Brushwork.RED)
	_door = CellarRoom.made_of(leaf)
	_cage.add_child(_door)
	_door.position = Vector3(-0.9, 0, 1.5)
	for i: int in DOGS:
		var one: Person = Person.new("Mastiff")
		_game.scenery.add_child(one)
		one.position = cage() + Vector3(-1.3 + 1.3 * i, 0, 0.2)
		one.rotation.y = [0.5, 0.0, -0.5][i]
		one.scale = Vector3.ONE * [1.0, 1.12, 0.94][i]
		one.play("idle", 0.0, 1.0, 0.6 * i)
		_dogs.append(one)
		_rest.append(0.6 * i)
		_aims.append(null)
		_holding.append(0.0)


func _send_off() -> void:
	for one: Person in _dogs:
		one.queue_free()
	_dogs.clear()


func leave() -> void:
	_send_off()
	_rest.clear()
	_aims.clear()
	_holding.clear()
	if _cage != null:
		_cage.queue_free()
	_cage = null
	opened = 0
	left = 0.0
	_tide = 0
