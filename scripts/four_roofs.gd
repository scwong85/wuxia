class_name FourRoofs
extends SetPiece
## One night in the rain. Gray men walk in gray rain, and nobody can see them; but every eave drips, and where one of them stands it stops. Whoever
## strikes there strikes him. Three to a roof, four roofs, three watches of the night. Whoever is not struck gets into the house and out
## again with books under his arm. What happens when is the same in every game of a party, so the tide only says which watch
## it is and who has been struck.
##   "eaves": [[x, z], ...] twelve, three to a roof   "right": for each roof the flag of the pupil who belongs there   "hen": which eave the lesson has
##   "learnt": flag   "tops": the height of each eave   The bands of the piece come over the roofs openly, by their "wave".

const FIRST: int = 300000
const PARTS: int = 1 << 12  ## one bit for each of the men of a watch
const TO_A_ROOF: int = 3
const WATCHES: int = 3
const MEN: PackedInt32Array = [1, 7, 9, 12]
const EVERY: PackedFloat32Array = [0.0, 6.0, 5.0, 4.2]  ## seconds between two of them
const STAYS: float = 10.5  ## seconds that one stands there
const RING_AFTER: float = 1.0  ## whoever listens is that much quicker than whoever looks
const REACH: float = 3.4
const ALL: int = 74
const NIGHTS: int = 4  ## different ones, for whoever takes the watch again
const LULL: float = 4.0
const DROPS: int = 5  ## to an eave
const FALLS: float = 3.2
const RAIN: int = 60
const AROUND: float = 13.0
const WATER: Color = Color("dfe9f2")
const NIGHT: Color = Color("aab4cc")

var night: int = 0
var part: int = -1  ## 0 the lesson, 1 to 3 the watches, 4 no drop falls any more
var struck: int = 0
var lost: int = 0
var caught: int = 0
var time: float = 0.0
var _plans: Array[Dictionary] = []  ## {at: seconds, eave, done}
var _drops: MultiMeshInstance3D = null
var _rain: MultiMeshInstance3D = null
var _rings: Dictionary[int, Node3D] = {}
var _hen: Node3D = null
var _clock: float = 0.0
var _beat: Dictionary[int, int] = {}
var _rolling: Array[Person] = []


## The watch from the notice board, and not the night of the story.
func again() -> bool:
	return _about.get("again", false)


func _first() -> int:
	return FIRST + night * 5 * PARTS


func on() -> bool:
	return not spent() and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return on() and part >= 0


func back() -> float:
	return 6.0


func shade() -> Color:
	return NIGHT


func status() -> String:
	if part <= 0:
		return Words.say("Listen for the eave that is quiet")
	return Words.say("Watch %d of %d   ·   %d of them left   ·   got away with books: %d") % [mini(part, WATCHES), WATCHES, left(), lost]


func trick() -> String:
	return "You can't see them. Where an eave stops dripping there's a gold ring. Strike there."


## The pupils and the old soldiers hold their own places as well, so all seventy-four are counted down evenly.
func left() -> int:
	if part <= 0:
		return ALL
	if part > WATCHES:
		return 0
	return ALL - roundi(ALL * (part - 1 + clampf(time / _long(), 0.0, 0.99)) / WATCHES)


func _long() -> float:
	return (MEN[part] - 1) * EVERY[part] + STAYS + 1.0


# --- Who stands where

static func plan_for(which: int, night_of: int = 0) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7100 + which + 10 * night_of
	var roof: int = rng.randi() % 4
	var used: Array[int] = []
	for i: int in MEN[which]:
		var eave: int = -1
		while eave < 0 or used.has(eave):
			eave = roof * TO_A_ROOF + rng.randi() % TO_A_ROOF
		used.append(eave)
		if used.size() > 2:
			used.pop_front()
		made.append({"at": i * EVERY[which], "eave": eave, "done": false})
		# mostly to a roof beside this one: 0 and 2 lie on the two sides, 1 behind and 3 in front
		roof = posmod(roof + (1 if rng.randf() < 0.5 else 3), 4) if rng.randf() < 0.72 else roof
	return made


func eave(i: int) -> Vector3:
	var at: Vector2 = middle() + Terrain.pair(_about["eaves"][i])
	return Vector3(at.x, Fighter.land.surface(at, 30.0), at.y)


## The men who stand in the rain now, by their places in the plan.
func _there() -> Array[int]:
	var made: Array[int] = []
	for i: int in _plans.size():
		var one: Dictionary = _plans[i]
		if not one["done"] and time >= float(one["at"]) and (part == 0 or time < float(one["at"]) + STAYS):
			made.append(i)
	return made


func quiet(i: int) -> bool:
	return part > WATCHES or _there().any(func(j: int) -> bool: return _plans[j]["eave"] == i)


## Whether the right pupil has this roof.
func well_kept(roof: int) -> bool:
	return _game.record.story.flags.has(str(_about["right"][roof]))


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not busy() or part > WATCHES:
		return made
	for i: int in _there():
		if time > float(_plans[i]["at"]) + RING_AFTER:
			made.append(LeadMark.sign_over(eave(_plans[i]["eave"]) + Vector3(0, 2.4, 0), "静", "Quiet"))
	return made


# --- Every frame

func tick(delta: float) -> void:
	for i: int in bands():
		band(i).absent = not on() or int(band(i).about["wave"]) > part or band(i).about.has("if") and not Story.all_hold(band(i).about["if"], _game.record)
	for one: Person in _rolling:
		one.tick(delta)
	_clock += delta
	if _rain == null:
		_build()
	_fall()
	_game.hero.light_feet = true
	if not on():
		return
	if _game.tide != _tide and _game.tide >= FIRST and _game.tide < FIRST + NIGHTS * 5 * PARTS:
		_follow(_game.tide)
	if part < 0:
		if _game.shared.keeps():
			night = randi() % NIGHTS if again() else 0
			_go_to(_first() + (PARTS if _game.record.story.flags.has(str(_about["learnt"])) else 0))
		return
	time += delta
	_game.hero.given_leap = false
	_ring()
	_drip()
	if fallen() > 0:
		_say("plain", "", trick())
	if part in range(1, WATCHES + 1):
		_send()
		_get_in()
	if _game.shared.keeps():
		_keep()


func _keep() -> void:
	if part == 0:
		if _plans[0]["done"] and time > 3.5:
			_go_to(_first() + PARTS)
	elif part <= WATCHES:
		var over: bool = time > _long() and (not _open_fight() or time > _long() + 25.0)
		if over or _plans.all(func(one: Dictionary) -> bool: return one["done"]) and not _open_fight():
			_go_to(_first() + (part + 1) * PARTS)
	elif time > LULL:
		_end()


func _open_fight() -> bool:
	for i: int in bands():
		if int(band(i).about["wave"]) == part and not band(i).absent and not band(i).gone and not band(i).paid and (not band(i).here or band(i).up()):
			return true
	return false


## Some of them don't bother to hide.
func _send() -> void:
	if time < 6.0:
		return
	for i: int in bands():
		var all: Band = band(i)
		if all.absent or all.gone or all.here or int(all.about["wave"]) != part:
			continue
		while not all.here:
			var foe: Foe = all.gather()
			if foe != null:
				_game.add_foe(foe)
				var way: Leap = Leap.new()
				way.to = foe.position
				way.from = way.to + Vector3(0, 9, 12)
				way.seconds = 1.6
				way.high = 0.8
				foe.position = way.from
				foe.fly(way)
		all.alarm = 90.0
		all.notice()
		_game.hud.toast("Some of them aren't hiding. They're on the great hall!", PaperTheme.SEAL, 4.0)


## Whoever has not been struck is in the house now, unless the right pupil stands on that roof and hears every other one.
func _get_in() -> void:
	for i: int in _plans.size():
		var one: Dictionary = _plans[i]
		if one["done"] or time < float(one["at"]) + STAYS:
			continue
		one["done"] = true
		var roof: int = int(one["eave"]) / TO_A_ROOF
		if well_kept(roof) and i % 2 == 0:
			caught += 1
			_reveal(eave(one["eave"]))
			_say("kept%d" % roof, ["shu", "yan", "shuang", "zhu"][roof], _about["say"]["kept"][roof])
		else:
			lost += 1
			_game.impact.sound.play("shatter", -6.0, 0.8)
			_say("lost", "", _about["say"]["lost"])


func did(what: String) -> void:
	if not busy() or part > WATCHES or not what in ["strike", "strong", "ultimate", "chain"]:
		return
	for i: int in _there():
		if eave(_plans[i]["eave"]).distance_to(_game.hero.position) < REACH:
			_go_to(_first() + part * PARTS + (struck | (1 << i)))


func _follow(tide: int) -> void:
	super(tide)
	night = (tide - FIRST) / (5 * PARTS)
	var next: int = (tide - FIRST) / PARTS % 5
	var mask: int = (tide - FIRST) % PARTS
	if next != part:
		part = next
		time = 0.0
		struck = 0
		_plans.clear()
		if part == 0:
			_plans.append({"at": 2.5, "eave": int(_about["hen"]), "done": false})
		elif part <= WATCHES:
			_plans = plan_for(part, night)
		_announce()
	for i: int in _plans.size():
		if mask & (1 << i) != 0 and struck & (1 << i) == 0:
			struck |= 1 << i
			if _plans[i]["done"]:
				continue
			_plans[i]["done"] = true
			_hit(i)


func _hit(i: int) -> void:
	var at: Vector3 = eave(_plans[i]["eave"])
	_game.impact.sound.play("finisher", -2.0, 1.1)
	_game.camera.kick(Vector3.DOWN, 0.6)
	if part > 0:
		_reveal(at)
		_game.hero.heal(_game.hero.most_health * 0.08)
		_say("hit", "", _about["say"]["hit"])
		return
	time = 0.0
	if _hen != null:
		_game.impact.sound.play("goose", 0.0, 1.6)
		var off: Tween = _hen.create_tween()
		off.tween_property(_hen, "position", _hen.position + Vector3(2.0, 1.4, -2.2), 0.5)
		off.tween_property(_hen, "position", _hen.position + Vector3(4.0, 0.9, -4.0), 0.6)
	_say("hen", "", _about["say"]["hen"])
	_game._after_talk(_game.record.story.act(["flag:" + str(_about["learnt"])] + _about["knows" if not _game.record.art(str(_about["art"])).is_empty() else "learns"], _game.record))


func _announce() -> void:
	match part:
		0:
			_game.hud.announce("Listen to the rain", "Every eave drips. One of them has stopped. Go there, and strike.")
			_hen = CellarRoom.made_of(_hen_paint())
			_game.scenery.add_child(_hen)
			_hen.position = eave(int(_about["hen"])) + Vector3(0.2, 0, 0.3)
		1, 2, 3:
			_game.hud.announce(Words.say("Watch %d of %d") % [part, WATCHES], ["You can't see them. Strike where it's quiet.", "More of them. Mind all four roofs.", "The last watch. They're in a hurry now."][part - 1])
			if not again():
				_say("gray", "", _about["say"]["gray"])
		_:
			_say("silence", "", _about["say"]["silence"])


func _end() -> void:
	if again():
		finish({"gives": _about["ends"] + ["silver:%d" % maxi(90 - lost * 10, 20)], "gear": 2 if lost == 0 else 1 if lost <= 4 else 0})
		_game.hud.announce("Nothing but rain", Words.say("Got away with books: %d") % lost)
		return
	var flags: Array = []
	if lost <= 4:
		flags.append("flag:roofs_whole" if lost == 0 else "flag:roofs_most")
	finish({"gives": flags + _about["ends"]})


# --- How it looks and sounds

func _build() -> void:
	_drops = _many(12 * DROPS, Vector3(0.1, 0.52, 0.1))
	_rain = _many(RAIN, Vector3(0.022, 0.9, 0.022))


func _many(count: int, size: Vector3) -> MultiMeshInstance3D:
	var made: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var shape: BoxMesh = BoxMesh.new()
	shape.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = WATER
	shape.material = paint
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.mesh = shape
	made.multimesh.instance_count = count
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
	_game.scenery.add_child(made)
	return made


static func _pace(i: int) -> float:
	return 0.8 + 0.07 * (i * 5 % 7)


func _fall() -> void:
	for i: int in 12:
		var at: Vector3 = eave(i) + Vector3(0, -0.15, float(_about["edge"]))
		var silent: bool = quiet(i) and busy()
		for j: int in DROPS:
			var share: float = fposmod(_clock * _pace(i) + float(j) / DROPS, 1.0)
			_drops.multimesh.set_instance_transform(i * DROPS + j, Transform3D(Basis.IDENTITY if not silent else Basis.from_scale(Vector3.ZERO), at - Vector3(0, FALLS * share * share, 0)))
	var here: Vector3 = _game.hero.position
	for i: int in RAIN:
		var x: float = fposmod(i * 7.37 - here.x, AROUND * 2.0) - AROUND
		var z: float = fposmod(i * 11.93 - here.z, AROUND * 2.0) - AROUND
		_rain.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, here + Vector3(x, 9.0 - fposmod(_clock * 13.0 + i * 3.1, 11.0), z)))


## The nearest eaves can be heard, each at its own beat.
func _drip() -> void:
	if part > WATCHES:
		return
	for i: int in 12:
		var beat: int = int(_clock * _pace(i))
		if beat == _beat.get(i, -1):
			continue
		_beat[i] = beat
		var far: float = eave(i).distance_to(_game.hero.position)
		if far < 11.0 and not quiet(i):
			_game.impact.sound.play("splash", -16.0 - far * 0.7, 2.0 + 0.16 * (i % 5))


func _ring() -> void:
	for i: int in 12:
		var shown: bool = part <= WATCHES and _there().any(func(j: int) -> bool: return _plans[j]["eave"] == i and time > float(_plans[j]["at"]) + RING_AFTER)
		if shown and not _rings.has(i):
			_rings[i] = LeadMark.spot(_game.scenery, eave(i))
		elif not shown and _rings.has(i):
			_rings[i].queue_free()
			_rings.erase(i)


## There he is, all of a sudden. He bows, and rolls off the roof.
func _reveal(at: Vector3) -> void:
	var him: Person = Person.new("Assassin")
	_game.scenery.add_child(him)
	him.position = at
	him.play("hands_sleeves", 0.0)
	_rolling.append(him)
	var away: Tween = him.create_tween()
	away.tween_property(him, "rotation:x", 0.75, 0.35)
	away.tween_interval(0.35)
	away.tween_property(him, "position", at + Vector3(0, 0.2, 2.2), 0.3)
	away.parallel().tween_property(him, "rotation:x", TAU, 0.9)
	away.parallel().tween_property(him, "position", at + Vector3(0, -7.0, 3.4), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	away.tween_callback(func() -> void:
		_game.impact.sound.play("splash", -6.0, 0.7)
		_rolling.erase(him)
		him.queue_free())


static func _hen_paint() -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	var brown: Color = Color("a8653a")
	paint._cone(Vector3(0, 0.1, -0.22), 0.05, Vector3(0, 0.26, 0.02), 0.2, brown, 7)
	paint._cone(Vector3(0, 0.26, 0.02), 0.2, Vector3(0, 0.42, 0.2), 0.07, brown, 7)
	paint._cone(Vector3(0, 0.42, 0.2), 0.08, Vector3(0, 0.56, 0.22), 0.05, brown.lightened(0.1), 6)
	paint.box(Vector3(-0.015, 0.55, 0.16), Vector3(0.015, 0.63, 0.28), Color("c03a2a"), 0.1)
	paint._cone(Vector3(0, 0.5, 0.26), 0.025, Vector3(0, 0.48, 0.35), 0.0, Color("e0b040"), 4)
	return paint


func leave() -> void:
	if again():
		_game.zone.my["used"].erase(_index)
		for i: int in _game.zone.layout["spots"][_index]["bands"]:
			World.unbeat("rain", i, _game.record)
	_game.hero.light_feet = false
	_rings.clear()
	_rolling.clear()
	_drops = null
	_rain = null
	_hen = null
