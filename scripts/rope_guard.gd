class_name RopeGuard
extends SetPiece
## Three ropes over the edge of the cliff, and three chests for each, one after the other. Men with umbrellas come down out of the cloud and cut at the
## ropes. The gold streamer on the edge stands out straight before each gust: whoever is struck then flies off with his umbrella. In still air
## they have to be fought like anybody else. Nobody can lose it; what counts is how many chests come down in one piece.
##   "ropes": [[x, z], ...] at the edge   "begun", "told": flags   "who"   Each band of the piece is one man.

const FIRST: int = 245000
const DOWN: float = 15.0  ## seconds that a chest needs
const DEPTH: float = 24.0
const CUTS: float = 8.0  ## seconds that one man needs for a rope
const TURN: float = 4.6  ## seconds from gust to gust
const WARNS: float = 0.9
const BLOWS: float = 1.7
const GAPS: PackedFloat32Array = [5.0, 3.9]  ## seconds from one man to the next, at the beginning and at the end
const LONG: int = 12
const STRIKES: float = 4.4
const GRAY: Color = Color("8d9094")

var down: PackedInt32Array = [0, 0, 0]  ## chests that are done with, for each rope
var lost: PackedInt32Array = [0, 0, 0]
var blown: int = 0
var _gone: PackedFloat32Array = [0.0, 0.0, 0.0]  ## seconds that the chest on it has been on its way
var _cut: PackedFloat32Array = [0.0, 0.0, 0.0]
var _next: int = 0
var _until: float = 2.0
var _time: float = 0.0
var _ropes: Array[Node3D] = []
var _chests: Array[Node3D] = []
var _streamer: Node3D = null
var _shown_gold: bool = false
var _rope_of: Dictionary[int, int] = {}  ## which of the men is at which rope
var _flying: Array[Person] = []
var _started: bool = false


func on() -> bool:
	return not spent() and _game.record.story.flags.has(str(_about["begun"]))


func busy() -> bool:
	return on() and _started


func back() -> float:
	return 4.0


func status() -> String:
	return Words.say("Chests down in one piece: %d   ·   lost: %d") % [_saved(), _all(lost)]


func trick() -> String:
	return "Watch the streamer. When it stands out straight and turns to gold, strike the umbrellas, and the wind takes them."


static func _all(of: PackedInt32Array) -> int:
	return of[0] + of[1] + of[2]


func _saved() -> int:
	return _all(down) - _all(lost)


## The wind blows, and the streamer is gold.
func blowing() -> bool:
	return fposmod(_time, TURN) > TURN - BLOWS


func _warns() -> bool:
	return fposmod(_time, TURN) > TURN - BLOWS - WARNS


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not busy():
		return made
	for r: int in 3:
		if down[r] < 3:
			made.append({"at": _rope(r) + Vector3(0, 3.0, 0), "seal": "书", "ink": PaperTheme.INK if _cut[r] < 0.5 else PaperTheme.SEAL,
				"text": Words.say("The rope holds: %d%%") % roundi(100.0 * (1.0 - _cut[r] / CUTS)) if _cut[r] > 0.5 else Words.say("Chest %d of 3") % (down[r] + 1)})
	if blowing():
		for foe: Foe in _men():
			made.append(LeadMark.sign_over(foe.position + Vector3(0, 3.4, 0), "风", "Now!"))
	return made


func _rope(r: int) -> Vector3:
	return place(_about["ropes"][r])


func _men() -> Array[Foe]:
	var made: Array[Foe] = []
	for i: int in bands():
		for foe: Foe in band(i).foes:
			if foe.alive() and band(i).here:
				made.append(foe)
	return made


func tick(delta: float) -> void:
	for i: int in bands():
		band(i).absent = i >= _next or not on()
	for one: Person in _flying:
		one.tick(delta)
	if _ropes.is_empty() and _near(place([0, 0]), 40.0):
		_build()
	if _ropes.is_empty():
		return
	_time += delta
	_wave()
	if not on():
		return
	if not _started:
		_start()
	if _game.tide != _tide and _game.tide >= FIRST and _game.tide < FIRST + 4096:
		_follow(_game.tide)
	if fallen() > 0:
		_say("plain", "", trick())
	_send(delta)
	_cut_at_them(delta)
	for r: int in 3:
		if down[r] < 3:
			_gone[r] += delta
			_chests[r].position = _rope(r) + Vector3(0, 1.6 - DEPTH * minf(_gone[r] / DOWN, 1.0), 1.5)
	if _game.shared.keeps():
		_keep()


func _start() -> void:
	_started = true
	_until = 3.5
	if _game.record.story.flags.has(str(_about["told"])):
		down = [1, 1, 1]
		lost = [1, 1, 1]
		_until = 0.0
	_game.hud.announce("Guard the ropes", "When the streamer stands out straight, strike the umbrellas.")


func _send(delta: float) -> void:
	_until -= delta
	if _until > 0.0 or _next >= bands() or _all(down) >= 9:
		return
	_until = lerpf(GAPS[0], GAPS[1], float(_next) / bands())
	if _game.record.story.flags.has(str(_about["told"])) and _next < 2:
		_until = 0.2
	var i: int = _next
	_next += 1
	var r: int = (i * 2) % 3
	for j: int in 3:
		if down[(r + j) % 3] < 3:
			r = (r + j) % 3
			break
	_rope_of[i] = r
	var all: Band = band(i)
	all.absent = false
	var side: float = -1.3 if i % 2 == 0 else 1.3
	while not all.here:
		var foe: Foe = all.gather()
		if foe != null:
			foe.quiet = true
			_game.add_foe(foe)
			foe.add_child(CellarRoom.made_of(umbrella()))
			foe.get_child(-1).position = Vector3(0, 1.15, 0.15)
			var to: Vector3 = _rope(r) + Vector3(side, 0, -0.5)
			var way: Leap = Leap.new()
			way.from = to + Vector3(side * 3.0, 9.0, 15.0)
			way.to = to
			way.seconds = 2.4
			way.high = 0.6
			foe.position = way.from
			foe.fly(way)
	all.notice()
	if i == 0:
		_say("first", "", _about["say"]["first"])
	elif i == 4:
		_say("geese", _about["who"], _about["say"]["geese"])


## He stands there and cuts, until somebody strikes him.
func _cut_at_them(delta: float) -> void:
	for i: int in _next:
		if not _rope_of.has(i):
			continue
		var r: int = _rope_of[i]
		for foe: Foe in band(i).foes:
			if not foe.alive() or foe.leap != null:
				continue
			var untouched: bool = foe.health >= foe.most_health - 0.5
			foe.hushed = untouched and down[r] < 3
			foe.ground = Rect2(Fighter.flat(_rope(r)) - Vector2(2.2, 3.4), Vector2(4.4, 4.0)) if untouched else Rect2(Fighter.flat(place([0, 0])) - Vector2(16, 12), Vector2(32, 13))
			if untouched and down[r] < 3 and foe.state == Fighter.Kind.FREE:
				_cut[r] += delta
				foe.face(Vector3(_rope(r).x - foe.position.x, 0, 0.6))


func _keep() -> void:
	for r: int in 3:
		if down[r] >= 3:
			continue
		if _cut[r] >= CUTS:
			_change(r, 1)
		elif _gone[r] >= DOWN:
			_change(r, 0)


func _change(r: int, is_lost: int) -> void:
	var tide: int = FIRST
	for i: int in 3:
		tide += ((down[i] + int(i == r)) * 4 + lost[i] + (is_lost if i == r else 0)) * (1 << (4 * i))
	_go_to(tide)


func _follow(tide: int) -> void:
	super(tide)
	if tide < FIRST:
		return
	for r: int in 3:
		var code: int = ((tide - FIRST) >> (4 * r)) & 15
		if code / 4 != down[r]:
			var is_lost: bool = code % 4 > lost[r]
			down[r] = code / 4
			lost[r] = code % 4
			_gone[r] = 0.0
			_cut[r] = 0.0
			_chests[r].visible = down[r] < 3
			_game.impact.sound.play("shatter" if is_lost else "land", 0.0, 0.7 if is_lost else 1.0)
			if is_lost:
				_say("lost", "", "The rope went slack. It was a long time before you heard it.")
	if _all(down) >= 9:
		_end()


func _end() -> void:
	for foe: Foe in _men():
		_fly_off(foe)
	_shine(false)
	finish({"gives": _about["ends"] + ["flag:saved_%d" % _saved()]})


## Struck in a gust: the umbrella turns inside out, and away he goes.
func did(what: String) -> void:
	if not busy() or not what in ["strike", "strong", "ultimate", "chain"] or not (blowing() or fposmod(_time, TURN) < 0.25):
		return
	for foe: Foe in _men():
		var way: Vector3 = (foe.position - _game.hero.position) * Vector3(1, 0, 1)
		if foe.leap == null and way.length() < STRIKES and (way.length() < 2.0 or _game.hero.facing().dot(way.normalized()) > 0.1):
			blown += 1
			_fly_off(foe)
			_say("blown", "", _about["say"]["blown"])


func _fly_off(foe: Foe) -> void:
	_game.impact.sound.play("burst", 1.0, 1.2)
	_game.camera.kick(Vector3.UP, 0.5)
	var him: Person = Person.new(str(foe.about["body"]))
	_game.scenery.add_child(him)
	him.position = foe.position
	him.rotation.y = foe.rotation.y
	him.play("leap", 0.0)
	var cover: Node3D = CellarRoom.made_of(umbrella(true))
	him.add_child(cover)
	cover.position = Vector3(0, 1.2, 0.15)
	_flying.append(him)
	var away: Tween = him.create_tween().set_parallel()
	away.tween_property(him, "position", him.position + Vector3(5.0, 30.0, -6.0), 2.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	away.tween_property(him, "rotation:y", him.rotation.y + 9.0, 2.2)
	away.chain().tween_callback(func() -> void:
		_flying.erase(him)
		him.queue_free())
	foe.visible = false
	if _game.shared.keeps():
		foe.health = 0.0
		foe.fall()
		Events.felled.emit(foe)
	else:
		var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
		move["damage"] = 60.0
		HitResolver.settle(_game.hero, foe, move, Vector3.BACK, true)


# --- How it looks

## One open umbrella; turned inside out it is a cup.
static func umbrella(turned: bool = false) -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	paint._cone(Vector3.ZERO, 0.03, Vector3(0, 1.15, 0), 0.025, Brushwork.WOOD, 5)
	if turned:
		paint._cone(Vector3(0, 0.85, 0), 0.06, Vector3(0, 1.5, 0), 0.95, GRAY, 10)
	else:
		paint._cone(Vector3(0, 0.82, 0), 1.15, Vector3(0, 1.2, 0), 0.05, GRAY, 10)
	return paint


func _build() -> void:
	for r: int in 3:
		var frame: Brushwork = Brushwork.new()
		for side: float in [-0.8, 0.8]:
			frame.box(Vector3(side - 0.1, 0, -0.1), Vector3(side + 0.1, 2.6, 0.1), Brushwork.WOOD)
		frame.box(Vector3(-0.95, 2.45, -0.1), Vector3(0.95, 2.65, 0.1), Brushwork.WOOD)
		frame.box(Vector3(-0.09, 2.5, 0.0), Vector3(0.09, 2.64, 1.7), Brushwork.WOOD)
		frame._cone(Vector3(0, 2.5, 1.5), 0.05, Vector3(0, -DEPTH, 1.5), 0.05, Brushwork.PLANK, 5)
		var node: Node3D = CellarRoom.made_of(frame)
		_game.scenery.add_child(node)
		node.position = _rope(r)
		_ropes.append(node)
		var chest: Node3D = Place.single("Chest")
		_game.scenery.add_child(chest)
		chest.scale = Vector3.ONE * 1.3
		chest.position = _rope(r) + Vector3(0, 1.6, 1.5)
		chest.visible = not spent()
		_chests.append(chest)
	_streamer = Node3D.new()
	_game.scenery.add_child(_streamer)
	_streamer.position = place([0, float(_about["ropes"][0][1]) - 2.0]) + Vector3(3.2, 0, 0)
	var pole: Brushwork = Brushwork.new()
	pole._cone(Vector3.ZERO, 0.07, Vector3(0, 4.0, 0), 0.05, Brushwork.WOOD, 6)
	_streamer.add_child(CellarRoom.made_of(pole))
	for gold: bool in [false, true]:
		var cloth: Brushwork = Brushwork.new()
		cloth.box(Vector3(0, -0.22, -0.02), Vector3(3.2, 0.22, 0.02), SignGauge.GOLD if gold else Color("cfc8b4"), 0.0)
		var band_of_it: Node3D = CellarRoom.made_of(cloth)
		_streamer.add_child(band_of_it)
		band_of_it.position = Vector3(0, 3.7, 0)
	_shine(false)


func _wave() -> void:
	var out: bool = _warns()
	for i: int in [1, 2]:
		var cloth: Node3D = _streamer.get_child(i)
		cloth.rotation.z = lerp_angle(cloth.rotation.z, (0.05 * sin(_time * 21.0) if out else -1.35 + 0.1 * sin(_time * 2.0)), 0.2)
	_shine(out and on())
	if out and not _shown_gold and busy():
		_game.impact.sound.play("swing_pole", -3.0, 0.6)
		_say("gust", "", _about["say"]["gust"])
	_shown_gold = out


func _shine(gold: bool) -> void:
	_streamer.get_child(1).visible = not gold
	_streamer.get_child(2).visible = gold


func leave() -> void:
	_ropes.clear()
	_chests.clear()
	_flying.clear()
	_streamer = null
