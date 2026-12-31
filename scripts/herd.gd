class_name Herd
extends SetPiece
## Buffalo that graze not far from a camp of raiders. They run from noise, straight away from whoever makes it, and over everything that
## stands there. Nobody can hurt them. When they have run they graze where they are, and after a while they walk home again.
##   "home", "camp": [x, z] of the piece   "count"   "boy": the look of the one who sleeps on the last of them   "enough": so many have to be run over
##   "gives", "gear": for that   "less": when the raiders were beaten without them

enum Now { GRAZE, ALARM, RUN, REST, HOME }

const FIRST: int = 255000  ## the tide says which run it is and where it goes, see SetPiece.MOST
const WAYS: int = 32
const HEARS: float = 8.0  ## metres from the nearest of them
const SEES: float = 17.0
const ALARMED: float = 0.45
const PACE: float = 10.5
const FAR: float = 27.0
const RESTS: float = 6.0
const STROLL: float = 1.5
const WIDE: float = 1.15  ## half the room that one of them takes
const LANE: float = 4.6
const SHARE: float = 0.55  ## of all the health of somebody big; ordinary raiders stay where they lie
const LEASH: float = 40.0

var hit: int = 0
var now: Now = Now.GRAZE
var way: Vector3 = Vector3.RIGHT
var _held: float = 0.0
var _run: int = 0
var _all: Array[Person] = []
var _places: PackedVector3Array = []  ## of each, seen from the middle of the herd
var _middle: Vector3
var _struck: Array[Fighter] = []
var _arrow: Array[MeshInstance3D] = []  ## in ink and in gold
var _boy: Person


func home() -> Vector3:
	return place(_about["home"])


func herd() -> Vector3:
	return _middle


func calm() -> bool:
	return now in [Now.GRAZE, Now.REST, Now.HOME]


func tick(delta: float) -> void:
	if _all.is_empty():
		if _near(home(), 46.0):
			_let_them_graze()
		return
	if not _near(_middle, 70.0) and now == Now.GRAZE:
		leave()
		return
	if _game.tide != _tide:
		if _game.tide >= FIRST and _game.tide < FIRST + 8 * WAYS:
			_follow(_game.tide)
		_tide = _game.tide
	_held += delta
	match now:
		Now.ALARM:
			if _held > ALARMED:
				_turn_to(Now.RUN, "run")
		Now.RUN:
			_storm(delta)
		Now.REST:
			if _held > RESTS:
				_turn_to(Now.HOME, "walk")
		Now.HOME:
			var back_to: Vector3 = (home() - _middle) * Vector3(1, 0, 1)
			_move(back_to.normalized() * STROLL * delta, back_to)
			if back_to.length() < 0.5:
				_turn_to(Now.GRAZE, "graze")
	for one: Person in _all:
		one.tick(delta)
	if _boy != null:
		_boy.tick(delta)
	if _near(_middle, SEES):
		_say("near", "", "There were seven water buffalo in the clearing, tearing up grass. On the last one, cross-legged and with his mouth open, sat a boy, asleep. The raiders had their camp just beyond. One of them dropped a pot, and all seven heads came up at once.")
	_show_the_way()
	if fallen() > 0:
		_say("plain", "", trick())
	if not spent() and (band().paid):
		_over()


func _turn_to(next: Now, clip: String) -> void:
	now = next
	_held = 0.0
	for i: int in _all.size():
		_all[i].play(clip, 0.2, 1.0, 0.13 * i if clip != "alarm" else 0.0)
	if next == Now.RUN:
		_struck.clear()
		_game.impact.sound.play("body_heavy", 3.0, 0.45)


func _move(by: Vector3, facing: Vector3) -> void:
	_middle += by
	_middle = Fighter.land.footing(Fighter.flat(_middle), _middle.y + 0.4)
	for i: int in _all.size():
		var one: Person = _all[i]
		var at: Vector2 = Fighter.flat(_middle + _places[i])
		one.position = Vector3(at.x, Fighter.land.surface(at, one.position.y + 0.4), at.y)
		if facing.length() > 0.1:
			one.rotation.y = lerp_angle(one.rotation.y, atan2(facing.x, facing.z), 0.14)


func _storm(delta: float) -> void:
	var step: Vector3 = way * PACE * delta
	if _held * PACE > FAR or not _free(_middle + way * 3.0):
		_turn_to(Now.REST, "graze")
		if hit > 0:
			_say("stop", "", "They stopped as suddenly as they'd started, and put their heads down, and went on eating. The boy hadn't woken up.")
		return
	_move(step, way)
	if fmod(_held, 0.3) < delta:
		_game.impact.sound.play("body_heavy", -2.0, 0.5 + 0.1 * randf())
		if _middle.distance_to(_game.hero.position) < 16.0:
			_game.camera.kick(Vector3.DOWN, 0.25)
	for who: Fighter in _game.everyone:
		if not _struck.has(who) and not who is Follower and who.alive() and who.leap == null and _all.any(func(one: Person) -> bool: return one.position.distance_to(who.position) < WIDE + 0.4):
			_struck.append(who)
			_run_over(who)


func _free(at: Vector3) -> bool:
	var half: Vector2 = Terrain.pair(_game.zone.layout["half"]) - Vector2(6, 6)
	return absf(at.x) < half.x and absf(at.z) < half.y and Fighter.flat(at).distance_to(Fighter.flat(home())) < LEASH


func _run_over(who: Fighter) -> void:
	if who == _game.hero:
		strike_hero(way, 0.1)
		return
	var foe: Foe = who as Foe
	if foe == null:
		return
	_game.impact.sound.play("contact_pole", 2.0, 0.6)
	if has_foe(foe):
		hit += 1
		band().alarm = 8.0
		_say("first", "", "He turned around to see what the noise was. He had a spoon in his hand. Then the buffalo went over him, and the spoon was still going up.")
	if not _game.shared.keeps():
		return
	if foe.rank() != "fodder":
		foe.break_open()
		foe.health = maxf(foe.health - foe.most_health * SHARE, 1.0)
		return
	var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
	move["damage"] = foe.most_health * 1.6 / (Damage.BASE * _game.hero.vigour())
	move["heavy"] = true
	move["unparryable"] = true
	HitResolver.settle(_game.hero, foe, move, way, true)


func has_foe(foe: Foe) -> bool:
	return band().foes.has(foe)


# --- Noise

func did(what: String) -> void:
	if what == "strike" and not _all.is_empty() and calm() and _nearest_of_them() < HEARS:
		_shout()


func _nearest_of_them() -> float:
	var least: float = INF
	for one: Person in _all:
		least = minf(least, one.position.distance_to(_game.hero.position))
	return least


func at_hand() -> Dictionary:
	if _all.is_empty() or not calm() or not _game.hero.alive() or _nearest_of_them() > HEARS:
		return {}
	if spent():
		if not _game.record.story.flags.has("herd_horns") and _nearest_of_them() < 3.2:
			return {"text": Words.say("Look at the old cow"), "call": _look_at_her}
		return {}
	var count: int = in_the_lane()
	return {"text": Words.say("Shout") if count == 0 else Words.say("Shout   ·   %d in their way") % count, "call": _shout}


func _look_at_her() -> void:
	_game._say_all("", ["The oldest of them let you come right up to her. She was grey around the eyes, and she smelled of mud and grass, and she went on chewing.",
			"There were burns on her horns. One on each side, near the tip, black, and as deep as your thumb. They were old. Somebody had tied something there once, something soaked in oil, and lit it.",
			"“She doesn't like people behind her,” said the boy. He was awake after all. “Grandpa says she's the last one. He says there were forty. They only went the once.” You asked him where. He thought about it. “Straight on,” he said."],
			{}, func() -> void: _game._after_talk(_game.record.story.act(["flag:herd_horns", "xp:30"], _game.record)))


## From the hero through the middle of the herd, in one of so many directions that a number can say it.
func ahead() -> int:
	var from: Vector3 = _middle - _game.hero.position
	return posmod(roundi(atan2(from.x, from.z) / TAU * WAYS), WAYS)


static func way_of(number: int) -> Vector3:
	return Vector3(sin(TAU * number / WAYS), 0, cos(TAU * number / WAYS))


## Raiders who would be run over if somebody shouted now.
func in_the_lane() -> int:
	var to: Vector3 = way_of(ahead())
	var count: int = 0
	for foe: Foe in band().foes:
		var from: Vector3 = (foe.position - _middle) * Vector3(1, 0, 1)
		var along: float = from.dot(to)
		if foe.alive() and along > 0.0 and along < FAR + 1.0 and absf(from.dot(to.cross(Vector3.UP))) < LANE:
			count += 1
	return count


func _shout() -> void:
	_go_to(FIRST + posmod(_run + 1, 8) * WAYS + ahead())


func _follow(tide: int) -> void:
	super(tide)
	_run = (tide - FIRST) / WAYS
	way = way_of((tide - FIRST) % WAYS)
	if not _all.is_empty() and calm():
		_turn_to(Now.ALARM, "alarm")


# --- What one sees

func _show_the_way() -> void:
	var on: bool = calm() and not spent() and band().up() and _middle.distance_to(_game.hero.position) < SEES
	var good: bool = on and in_the_lane() > 0
	_arrow[0].visible = on and not good
	_arrow[1].visible = good
	var to: Vector3 = way_of(ahead())
	for one: MeshInstance3D in _arrow:
		one.position = _middle + to * 5.2 + Vector3(0, 0.08, 0)
		one.rotation.y = atan2(to.x, to.z)


func signs() -> Array[Dictionary]:
	if _all.is_empty() or spent() or not calm() or _middle.distance_to(_game.hero.position) > 26.0:
		return []
	var count: int = in_the_lane()
	if count > 0 and _nearest_of_them() < HEARS:
		return [LeadMark.sign_over(_middle + Vector3(0, 2.6, 0), "吼", Words.say("%d in their way") % count)]
	return [{"at": _middle + Vector3(0, 2.6, 0), "seal": "牛", "ink": PaperTheme.INK, "text": Words.say("They run from noise, straight away from you")}]


func busy() -> bool:
	return not spent() and fights()


func status() -> String:
	return Words.say("Under the buffalo: %d") % hit


func trick() -> String:
	return "Stand so that the herd is between you and the raiders, and shout. The arrow shows where they'll run."


func _over() -> void:
	if hit >= int(_about["enough"]):
		_say("over", "", "The boy opened his eyes. He looked at what was left of the camp, and at the pots, and at you. “Are we there?” he said.")
		finish(_about)
	else:
		_say("over", "", "It was quiet. The buffalo had watched the whole thing, chewing. They looked as if they could have told you an easier way.")
		finish({"gives": _about["less"]})


func back() -> float:
	return 4.0


func _let_them_graze() -> void:
	_middle = home()
	now = Now.GRAZE
	for i: int in int(_about["count"]):
		var one: Person = Person.new("Buffalo")
		_game.scenery.add_child(one)
		_all.append(one)
		var turn: float = i * 2.4
		_places.append(Vector3(cos(turn), 0, sin(turn)) * (1.9 * sqrt(float(i)) if i > 0 else 0.0))
		one.scale = Vector3.ONE * [1.0, 1.06, 0.92, 1.02, 0.7, 0.98, 1.04][i % 7]
		one.rotation.y = turn * 1.7
		one.play("graze", 0.0, 1.0, 0.41 * i)
	_move(Vector3.ZERO, Vector3.ZERO)
	_boy = Person.new("Hero")
	_boy.dress(Appearance.stranger(int(_about["boy"])), {}, Color("#8d8a80"))
	_boy.scale = Vector3.ONE * 0.66
	_all[-1].add_child(_boy)
	_boy.position = Vector3(0, 1.12, -0.5)
	_boy.rotation = Vector3(-0.35, 0, 0)
	_boy.live("sit_floor")
	for gold: bool in [false, true]:
		var paint: Brushwork = Brushwork.new()
		var ink: Color = Color("e0a526") if gold else Color("8f8a80")
		for i: int in 4:
			paint.box(Vector3(-0.35, 0, i * 1.9), Vector3(0.35, 0.03, i * 1.9 + 1.2), ink, 0.0)
		for side: float in [-1.0, 1.0]:
			for i: int in 5:
				paint.box(Vector3(side * (1.5 - i * 0.3) - 0.24, 0, 7.4 + i * 0.36), Vector3(side * (1.5 - i * 0.3) + 0.24, 0.03, 7.9 + i * 0.36), ink, 0.0)
		_arrow.append(CellarRoom.made_of(paint))
		_game.scenery.add_child(_arrow[-1])
		_arrow[-1].visible = false


func leave() -> void:
	for one: Node3D in _all + _arrow:
		one.queue_free()
	_all.clear()
	_arrow.clear()
	_places.clear()
	_struck.clear()
	_boy = null
	_tide = 0
