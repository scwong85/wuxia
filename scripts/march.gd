class_name March
extends SetPiece
## Next Town Over: forty people who walk day and night, because in the next town they need help. They go wherever the signposts point,
## and nobody can stop them by force. Three posts turned by hand close the road into a ring. Raiders come out of the reeds meanwhile and
## drag them off one by one, and the third time round the one in front knows the scarecrow.
## Places are metres from the middle of the ring.
##   "ring": half its width and depth   "in": the way they come   "posts": [{"at": degrees on the ring, "wrong": the way round that a post not yet turned sends them}]
##   "hat": where on the ring the scarecrow stands   "scene": when they are met   "ends": effects, see Story   "all": a flag for when nobody is lost
## Its bands have "after": metres that the column has gone in the ring before they come.

const PEOPLE: int = 40
const PACE: float = 2.4
const GAIT: float = 1.7  ## how fast the walking clip goes for that pace
const ROW: float = 1.35  ## metres between two of them
const ROUNDS: int = 3
const FEWEST: int = 16  ## nobody drags off more than the rest
const BAITS: int = 4  ## places in the column that raiders can go for
const LIFE: float = 62.0  ## of whoever walks there, about four blows
const HEEDS: float = 3.2  ## a raider goes for a hero who is this near
const SEEN: float = 25.0
const TURN_REACH: float = 2.4
const WAIT: float = 0.7  ## seconds that a friend has to stand at a post

var turned: int = 0  ## a bit for each post
var lost: int = 0
var gone_round: int = 0  ## how often they have passed the scarecrow
var _seated: bool = false
var awake: bool = false
var _on: bool = false
var _trail: PackedVector2Array = []
var _sums: PackedFloat32Array = []  ## metres from the first point to each
var _head: float = 0.0
var _ring_from: float = INF  ## metres at which they came into the ring
var _next: int = 0  ## the post they walk to
var _hats: PackedFloat32Array = []
var _order: Array[int] = []
var _bodies: Dictionary[int, Person] = {}
var _sits: Dictionary[int, Dictionary] = {}  ## who was struck down: {at, left}
var _baits: Array[Follower] = []
var _posts: Array[Node3D] = []
var _stands: Dictionary[int, float] = {}
var _met: bool = false
var _warned: Dictionary[int, bool] = {}  ## bands that the player has been told of


func _init(game: Journey, index: int, about: Dictionary) -> void:
	super(game, index, about)
	for i: int in PEOPLE:
		_order.append(i)


## Once the land is there.
func _set_up() -> void:
	for i: int in _about["posts"].size():
		var post: Node3D = _make_post()
		_game.scenery.add_child(post)
		post.position = _post(i)
		post.rotation.y = _wrong_way(i)
		_posts.append(post)
	if has_flag("post_one"):
		_turn(0, false)
	if has_flag("ring_closed"):
		_turn(1, false)
		_turn(2, false)


func has_flag(flag: String) -> bool:
	return _game.record != null and _game.record.story.flags.has(flag)


func on() -> bool:
	return not awake and Story.all_hold(_about.get("if", []), _game.record) and not has_flag("column_awake")


func busy() -> bool:
	return _on and not awake and has_flag("column_met")


func count() -> int:
	return PEOPLE - lost


func status() -> String:
	if not busy():
		return ""
	if _ring_from == INF:
		return Words.say("The people with the shovels   ·   %d of %d") % [count(), PEOPLE]
	return Words.say("Time %d of %d past the scarecrow   ·   %d of %d still walking") % [mini(gone_round + 1, ROUNDS), ROUNDS, count(), PEOPLE]


func trick() -> String:
	return "They go wherever the posts point. Turn all three into a ring. Let them pass the scarecrow three times, and strike down the raiders who grab at them."


func back() -> float:
	return 3.0


# --- The way they walk

func on_ring(degrees: float) -> Vector2:
	var a: float = deg_to_rad(degrees)
	return middle() + Vector2(cos(a) * float(_about["ring"][0]), sin(a) * float(_about["ring"][1]))


func _post(i: int) -> Vector3:
	var at: Vector2 = on_ring(float(_about["posts"][i]["at"]))
	return Fighter.land.footing(at + (at - middle()).normalized() * 2.9, 0.6)


## Which way a board shows: along the road that leads out of the ring, or on around it.
func _wrong_way(i: int) -> float:
	var at: Vector2 = on_ring(float(_about["posts"][i]["at"]))
	var wrong: Array = _about["posts"][i].get("wrong", [])
	var way: Vector2 = (middle() + Terrain.pair(wrong[0]) - at) if not wrong.is_empty() else on_ring(float(_about["posts"][i]["at"]) - 40.0) - at
	return atan2(-way.y, way.x)


func _right_way(i: int) -> float:
	var way: Vector2 = on_ring(float(_about["posts"][i]["at"]) + 30.0) - on_ring(float(_about["posts"][i]["at"]))
	return atan2(-way.y, way.x)


func _lay(point: Vector2) -> void:
	_sums.append(0.0 if _trail.is_empty() else _sums[-1] + _trail[-1].distance_to(point))
	_trail.append(point)


func _long() -> float:
	return _sums[-1] if not _sums.is_empty() else 0.0


## They stand at a post, and look up at the hand.
func _choose_way() -> void:
	var post: Dictionary = _about["posts"][_next]
	if turned & (1 << _next) == 0:
		for one: Array in post["wrong"]:
			_lay(middle() + Terrain.pair(one))
		_lay(on_ring(float(post["at"])))
		_say("wrong", "", "They looked up at the hand, and went where it pointed. It would take them around and back again. You had until then.")
		return
	if _ring_from == INF:
		_ring_from = _long()
	var then: int = (_next + 1) % _about["posts"].size()
	var from: float = post["at"]
	var to: float = _about["posts"][then]["at"]
	while to <= from:
		to += 360.0
	var hat: float = _about["hat"]
	while hat < from:
		hat += 360.0
	var parts: int = ceili((to - from) / 9.0)
	for i: int in range(1, parts + 1):
		var before: float = lerpf(from, to, float(i - 1) / parts)
		var here: float = lerpf(from, to, float(i) / parts)
		_lay(on_ring(here))
		if hat > before and hat <= here:
			_hats.append(_long())
	_next = then


## The place `metres` along what they have walked.
func _at(metres: float) -> Vector2:
	if metres <= 0.0 or _trail.size() < 2:
		return _trail[0] + (_trail[0] - _trail[1]).normalized() * -metres if _trail.size() > 1 else middle()
	var i: int = _sums.bsearch(metres)
	if i >= _trail.size():
		return _trail[-1]
	return _trail[i - 1].lerp(_trail[i], (metres - _sums[i - 1]) / maxf(_sums[i] - _sums[i - 1], 0.001))


func _spot_of(place_in_line: int) -> Vector2:
	var along: float = _head - (place_in_line / 2) * ROW
	var here: Vector2 = _at(along)
	var way: Vector2 = here - _at(along - 0.6)
	return here + way.normalized().orthogonal() * (0.55 if place_in_line % 2 == 0 else -0.55)


## The one in front, for the camera and for the marks.
func front() -> Vector3:
	var at: Vector2 = _spot_of(0)
	return Vector3(at.x, 0, at.y)


# --- Every frame

func tick(delta: float) -> void:
	if _posts.is_empty():
		_set_up()
	_hold_back()
	if awake:
		_sit_there(delta)
	if not on():
		return
	if _trail.is_empty():
		for one: Array in _about["in"]:
			_lay(middle() + Terrain.pair(one))
		_lay(on_ring(float(_about["posts"][0]["at"])))
		_head = maxf(_long() - 34.0, 0.0) if has_flag("column_met") else 1.0
	if not _on:
		_on = _near(place([0, -float(_about["ring"][1])]), 38.0)
		if not _on:
			return
	if _game.tide != _tide:
		_follow(_game.tide)
	var walks: bool = _walk(delta)
	_show(delta, walks)
	if not has_flag("column_met"):
		_meet()
		return
	if _baits.is_empty():
		_put_baits()
	_lead_baits(delta)
	if _game.shared.keeps():
		_keep(delta)
	_tell()


## False while they tread on the spot.
func _walk(delta: float) -> bool:
	var most: float = _long() - (11.0 if not has_flag("column_met") else 0.0)
	if _head >= most:
		if not has_flag("column_met") or _next == 0 and _ring_from == INF and turned & 1 == 0:
			return false  # the first time they wait, so that one can see what a post does
		_choose_way()
	_head = _head + PACE * delta
	return true


func _meet() -> void:
	if _met or not _near(front(), 6.5):
		return
	_met = true
	if _game.shared.keeps() or not Party.together():
		_game._after_talk(_game.record.story.act(["scene:" + str(_about["scene"])], _game.record))


func in_ring() -> float:
	return _head - _ring_from if _ring_from < INF else -1.0


func _tell() -> void:
	if _ring_from < INF:
		_say("first", "", "The post was old, and it turned as easily as a head. The man in front looked up at it. He went left. All forty of them went left.")
	var passed: int = 0
	for one: float in _hats:
		passed += int(_head >= one)
	if passed > gone_round:
		gone_round = passed
		if gone_round == 2:
			_say("hat", "", "The man in front looked at the scarecrow as he went by. It had a blue hat on. He went on walking, but he looked at it.")
		elif gone_round < ROUNDS:
			_say("hat1", "", "They went past a scarecrow with a blue hat. Nobody looked at it.")


func _keep(delta: float) -> void:
	for i: int in _posts.size():  # friends turn one by standing there
		var there: bool = turned & (1 << i) == 0 and _game.shared.allies.values().any(func(one: Ally) -> bool: return one.alive() and one.position.distance_to(_posts[i].position) < TURN_REACH)
		_stands[i] = _stands.get(i, 0.0) + delta if there else 0.0
		if _stands[i] > WAIT:
			_go_to(_code(turned | (1 << i), lost, false))
	for bait: Follower in _baits:
		if not bait.alive() or bait.health <= 1.0:
			bait.rise()
			bait.health = bait.most_health
			if count() > FEWEST:
				_go_to(_code(turned, lost + 1, false))
	var passed: int = 0
	for one: float in _hats:
		passed += int(_head >= one)
	if passed >= ROUNDS:
		_go_to(_code(turned, lost, true))


static func _code(posts: int, out: int, up: bool) -> int:
	return 1 + posts * 2 + out * 16 + int(up) * 1024


func _follow(tide: int) -> void:
	super(tide)
	if tide < 1:
		return
	for i: int in _posts.size():
		if (tide / 2) & (1 << i) != 0:
			_turn(i)
	while lost < (tide / 16) % 64:
		_lose_one()
	if tide >= 1024 and not awake:
		_wake()


func _turn(i: int, now: bool = true) -> void:
	if turned & (1 << i) != 0:
		return
	turned |= 1 << i
	var to: float = _posts[i].rotation.y + angle_difference(_posts[i].rotation.y, _right_way(i))
	if not now:
		_posts[i].rotation.y = to
		return
	var turning: Tween = _posts[i].create_tween()
	turning.tween_property(_posts[i], "rotation:y", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_game.impact.sound.play("contact_pole", 2.0, 0.6)
	var story: Array = ["flag:post_one"] if turned & 1 != 0 else []
	if turned == (1 << _posts.size()) - 1:
		story.append("flag:ring_closed")
		_game.hud.announce("The ring is closed", "Now keep the raiders off them until they've been around three times.")
	else:
		_game.hud.toast(Words.say("Turned: %d of %d posts") % [_bits(turned), _posts.size()], SignGauge.GOLD, 5.0)
	if not story.is_empty():
		_game._after_talk(_game.record.story.act(story, _game.record))


static func _bits(of: int) -> int:
	return (of & 1) + (of >> 1 & 1) + (of >> 2 & 1)


func at_hand() -> Dictionary:
	if busy():
		for i: int in _posts.size():
			if turned & (1 << i) == 0 and _posts[i].position.distance_to(_game.hero.position) < TURN_REACH and _game.hero.alive():
				return {"text": Words.say("Turn the signpost"), "call": _by_hand.bind(i)}
	return {}


func _by_hand(i: int) -> void:
	if _game.shared.keeps():
		_go_to(_code(turned | (1 << i), lost, false))
	# In a party the keeper sees them stand there.


func _wake() -> void:
	awake = true
	if _bodies.has(_order[0]):  # from here on he stands there himself, see "people"
		_bodies[_order[0]].queue_free()
		_bodies.erase(_order[0])
	for i: int in range(1, mini(18, _order.size())):  # whoever was too far away to be seen
		if not _bodies.has(_order[i]):
			_bodies[_order[i]] = _make(_order[i])
			_bodies[_order[i]].position = Vector3(_spot_of(i).x, 0, _spot_of(i).y)
			_bodies[_order[i]].rotation.y = i * 1.7
	for who: int in _bodies:
		_bodies[who].live("idle", 0.4)
	for i: int in bands():  # forty people who look at them are too many
		band(i).gone = true
		_game.take_away(band(i).scatter())
	_drop_baits()
	var effects: Array = _about["ends"].duplicate()
	if lost == 0:
		effects.push_front("flag:" + str(_about["all"]))
	else:
		effects.push_front("flag:%s%d" % [Captives.LOST, lost])
	_game._after_talk(_game.record.story.act(effects, _game.record))


# --- The raiders

func _hold_back() -> void:
	for i: int in bands():
		var it: Band = band(i)
		if not it.here and not it.paid:
			it.gone = not (busy() and in_ring() >= float(it.about["after"]))


func _put_baits() -> void:
	for i: int in BAITS:
		var who: Follower = Follower.new("villager", LIFE)
		_game.add_child(who)
		who.visible = false
		who.position = front()
		_baits.append(who)
		_game.everyone.append(who)


func _drop_baits() -> void:
	for i: int in bands():
		for foe: Foe in band(i).foes:
			for one: Follower in _baits:
				foe.foes.erase(one)
	for one: Follower in _baits:
		_game.everyone.erase(one)
		one.queue_free()
	_baits.clear()


func _lead_baits(delta: float) -> void:
	for i: int in _baits.size():
		var one: Follower = _baits[i]
		var at: Vector2 = _at(_head - (i + 0.5) / BAITS * count() * 0.5 * ROW)
		one.posture.value = 0.0
		one.push = Vector3.ZERO
		one.position = Vector3(at.x, 0, at.y)
		if not _game.shared.keeps():
			one.health = one.most_health
		one.advance(delta, _game.now, _game.camera.basis.z)
	for i: int in bands():
		for foe: Foe in band(i).foes:
			if not foe.foes.has(_baits[0]):
				foe.foes.append_array(_baits)
				if not _warned.has(i):
					_warned[i] = true
					_game.hud.toast("Raiders are dragging the walkers off! Strike them down", PaperTheme.SEAL, 5.0)
				_say("raiders", "", "Something came out of the reeds with a hook in its hand. Of course it did. You don't often get forty people who'll walk past you with their purses on, and never look up.")


## The raider nearest to each part of the column that has been hurt.
func _grabbing() -> Array[Foe]:
	var made: Array[Foe] = []
	for one: Follower in _baits:
		if one.health >= one.most_health - 0.5:
			continue
		var found: Foe = null
		for i: int in bands():
			for foe: Foe in band(i).foes:
				if foe.alive() and (found == null or foe.position.distance_to(one.position) < found.position.distance_to(one.position)):
					found = foe
		if found != null and not made.has(found):
			made.append(found)
	return made


func in_the_way() -> Array[Fighter]:
	var made: Array[Fighter] = []
	made.append_array(_baits)
	return made


func wanted(foe: Foe) -> Fighter:
	if _baits.is_empty() or not range(bands()).any(func(i: int) -> bool: return band(i).foes.has(foe)):
		return null
	for one: Fighter in _heroes():
		if one.position.distance_to(foe.position) < (HEEDS if foe.health >= foe.most_health else HEEDS * 2.0):
			return null
	var found: Follower = _baits[0]
	for one: Follower in _baits:
		if one.position.distance_to(foe.position) < found.position.distance_to(foe.position):
			found = one
	return found


func _lose_one() -> void:
	lost += 1
	var worst: int = 0
	for i: int in _baits.size():
		if _baits[i].health < _baits[worst].health:
			worst = i
	var i: int = clampi(int((worst + 0.5) / BAITS * _order.size()), 1, _order.size() - 1)
	var who: int = _order[i]
	_order.remove_at(i)
	if _bodies.has(who):
		_game.hero.show_art("gone", _bodies[who].position, Vector3.FORWARD, 0.9)
		var lies: MeshInstance3D = _shovel()
		_game.scenery.add_child(lies)
		lies.position = _bodies[who].position + Vector3(0, 0.05, 0)
		lies.rotation = Vector3(PI * 0.5, _bodies[who].rotation.y, 0)
		_bodies[who].queue_free()
		_bodies.erase(who)
	_say("dragged", "", "One of the shovels was lying in the road. The line closed up over the place as if there'd never been anybody in it.")
	_game.hud.toast(Words.say("Dragged off into the reeds. %d are still walking. Bring all forty through for the best reward.") % count(), PaperTheme.SEAL, 4.0)


## Whoever is struck down sits, and the next one takes over. It does not stop them.
func did(what: String) -> void:
	if not what in ["strike", "strong", "ultimate", "chain"] or not _on or awake or not has_flag("column_met"):
		return
	for i: int in _order.size():
		var who: int = _order[i]
		if not _bodies.has(who) or _sits.has(who):
			continue
		var way: Vector3 = (_bodies[who].position - _game.hero.position) * Vector3(1, 0, 1)
		if way.length() < 2.1 and way.normalized().dot(_game.hero.facing()) > 0.5:
			_sits[who] = {"at": _bodies[who].position, "left": 2.4}
			_bodies[who].play("broken", 0.12)
			_order.remove_at(i)
			_order.append(who)
			_say("struck", "", "He sat down in the road, quite softly. And the woman behind him stepped over his legs, and she took the shovel off his shoulder as she did it. “There's been a flood,” she said. “Next town over.” He got up and went to the back of the line.")
			return


# --- What is seen of them

func _show(delta: float, walks: bool) -> void:
	var hero: Vector3 = _game.hero.position
	var most: int = 14 if Settings.low_detail() else 26
	var made: bool = false
	for who: int in _sits.keys():
		_sits[who]["left"] -= delta
		if _sits[who]["left"] <= 0.0 or not _bodies.has(who):
			_sits.erase(who)
			if _bodies.has(who):
				_bodies[who].play("walk", 0.2, GAIT)
	for i: int in _order.size():
		var who: int = _order[i]
		var at: Vector2 = _spot_of(i)
		var there: Vector3 = Vector3(at.x, 0, at.y)
		var far: float = there.distance_to(hero)
		if not _bodies.has(who):
			if far < SEEN and not made and _bodies.size() < most:
				made = true
				_bodies[who] = _make(who)
				_bodies[who].position = there
			continue
		var body: Person = _bodies[who]
		if far > SEEN + 4.0:
			body.queue_free()
			_bodies.erase(who)
			continue
		body.step = 1.0 / 30.0 if far < 9.0 else 1.0 / 15.0
		if not _sits.has(who):
			var way: Vector3 = there - body.position
			if way.length() > 0.004:
				body.rotation.y = lerp_angle(body.rotation.y, atan2(way.x, way.z), minf(delta * 7.0, 1.0))
			body.position = body.position.move_toward(there, (PACE * 2.6) * delta) if walks else body.position
		body.tick(delta)


func _make(who: int) -> Person:
	var body: Person = Person.new("Hero")
	_game.scenery.add_child(body)
	body.dress(Appearance.stranger(60 + who % Crowd.LOOKS), {}, Color("#8d8a80"))
	body.scale = Vector3.ONE * (0.93 + 0.025 * (who * 5 % 7))
	if who % 4 != 3:
		var hand: BoneAttachment3D = BoneAttachment3D.new()
		body.skeleton.add_child(hand)
		hand.bone_name = "DEF-spine.003"
		var shovel: MeshInstance3D = _shovel()
		hand.add_child(shovel)
		shovel.transform = Transform3D(Basis.from_euler(Vector3(-0.95, 0, 0.12)), Vector3(0.19, 0.15, 0.10))
	body.play("walk", 0.0, GAIT)
	body.player.advance(who * 0.137)
	return body


static var _shovel_mesh: Mesh


static func _shovel() -> MeshInstance3D:
	if _shovel_mesh == null:
		var paint: Brushwork = Brushwork.new()
		paint.frame(Vector2.ZERO, 0.0, -1.0)
		paint.box(Vector3(-0.022, 0.35, -0.022), Vector3(0.022, 1.65, 0.022), Brushwork.WOOD, 0.4)
		paint.box(Vector3(-0.10, 1.62, -0.012), Vector3(0.10, 1.95, 0.012), Brushwork.DARK, 0.5)
		_shovel_mesh = paint.mesh()
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = _shovel_mesh
	made.material_override = Ink.material("scenery")
	return made


## A post with a board that has a hand painted on it. The board shows along +x.
static func _make_post() -> Node3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.09, 0, -0.09), Vector3(0.09, 2.35, 0.09), Brushwork.WOOD)
	paint.frame(Vector2.ZERO, 0.0, 0.0)
	paint.box(Vector3(-0.25, 1.62, 0.09), Vector3(1.15, 2.12, 0.16), Brushwork.PLANK)
	paint.box(Vector3(1.15, 1.72, 0.09), Vector3(1.34, 2.02, 0.16), Brushwork.PLANK)
	paint.box(Vector3(0.1, 1.78, 0.16), Vector3(0.62, 1.96, 0.18), Brushwork.WALL, 0.4)
	paint.box(Vector3(0.62, 1.84, 0.16), Vector3(1.0, 1.91, 0.18), Brushwork.WALL, 0.4)
	paint.box(Vector3(-0.25, 1.62, -0.16), Vector3(1.15, 2.12, -0.09), Brushwork.PLANK)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = Ink.material("scenery")
	return made


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not busy():
		return made
	for i: int in _posts.size():
		if turned & (1 << i) == 0 and (i == 0 or turned & 1 != 0):
			made.append(LeadMark.sign_over(_posts[i].position + Vector3(0, 3.0, 0), "转", "Turn this post"))
	for foe: Foe in _grabbing():
		made.append({"at": foe.position + Vector3(0, 2.8, 0), "seal": "打", "ink": PaperTheme.SEAL, "text": "He's after the walkers. Strike him down", "always": true})
	if front().distance_to(_game.hero.position) > 16.0:
		made.append({"at": front() + Vector3(0, 2.5, 0), "seal": "众", "ink": PaperTheme.INK, "text": "The people with the shovels", "always": true})
	return made


func looks_at(scene: String) -> Vector3:
	return front() + Vector3(0, 0, 1) if scene == str(_about["scene"]) or awake and ("scene:" + scene) in _about["ends"] else Vector3.INF


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if busy():
		made.append({"at": front(), "kind": "friend"})
		for i: int in _posts.size():
			if turned & (1 << i) == 0:
				made.append({"at": _posts[i].position, "kind": "news"})
	return made


## Awake again, they sit in the road for a while, and then they go home.
## They tread on the spot when they are stopped. Awake, they stand there until the last line of the scene, and then they sit down.
func breathe(delta: float) -> void:
	for body: Person in _bodies.values():
		body.tick(delta)
	if awake and _game.scene_ends():
		_sit_down()


func _sit_down() -> void:
	if _seated:
		return
	_seated = true
	for who: int in _bodies:
		_bodies[who].live("sit_floor" if who % 5 != 0 else "talk", 0.5)


func _sit_there(delta: float) -> void:
	if has_flag("column_laughed"):  # the scene is over
		_sit_down()
	for body: Person in _bodies.values():
		if body.position.distance_to(_game.hero.position) < SEEN:
			body.tick(delta)
	if not _bodies.is_empty() and _game.record.story.done.has("nexttown") and not _near(front(), SEEN + 6.0):
		_clear()


func _clear() -> void:
	for body: Person in _bodies.values():
		body.queue_free()
	_bodies.clear()


func leave() -> void:
	_drop_baits()
	_clear()
