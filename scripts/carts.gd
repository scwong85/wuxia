class_name Carts
extends SetPiece
## Three Carts: three carts of rice go along a road, and the mule goes only while somebody walks beside them. Enemies come for the rice, not for the hero.
## Who else is there depends on what the hero has done in the valley:
##   Big Luo and seven of his men form a wall when they are told to, and push when they are told to, see Order.
##   His men who went home stand at their own gates and tell what waits further on, so that some of the bands do not come ("told").
##   The people with the shovels lift a wheel out by themselves and mend what was broken.
## Places are metres from the middle of the piece.
##   "path": the road   "stuck": metres after which a wheel sticks   "gates": [{"at", "turn"}] of the old men   "ends": effects, and "carts_3" for how many there are
##   "gap": {"after": metres, "planks": [[x, z], ...], "solid": what lies there again}
## Its bands have "after": metres that the first cart has gone before they come, and some "told".

enum Order { NONE, STAND, PUSH, DOWN }

const FIRST: int = 180000  ## the tide says all of it, see _code() and SetPiece.MOST
const CARTS: int = 3
const APART: float = 5.4
const PACE: float = 2.7
const BESIDE: float = 15.0  ## metres from the carts within which the mule believes in you
const LIFE: float = 260.0
const HEEDS: float = 3.4
const PRESSED: float = 4.2  ## an enemy this near stops them
const SEEN: float = 40.0
const ROUND: float = 24.0  ## an enemy further away than this has lost the carts
const LIFTS: int = 3  ## times that one has to lift
const DIG_FOR: float = 3.6
const REACH: float = 2.7
const MEN: int = 8
const WALL_WIDE: float = 4.4  ## half of it
const WALL_FAR: float = 3.0
const STANDS_FOR: float = 10.0
const PUSHES: float = 3.6
const RESTS: float = 5.0
const DOWN_FOR: float = 4.6
const MENDS: float = 3.0  ## health of a cart in a second, with the shovels; a third of it without
const ROLL: float = 0.5  ## metres from the axle to the ground

var started: bool = false
var over: bool = false
var gone: int = 0  ## a bit for each cart that is lost
var freed: int = 0  ## wheels that were lifted out
var planks: int = 0  ## a bit for each that was found
var laid: bool = false
var order: Order = Order.NONE
var orders: int = 0
var held: float = 0.0  ## seconds since the last order
var head: float = 0.0
var _path: PackedVector2Array = []
var _sums: PackedFloat32Array = []
var _carts: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _tipped: PackedFloat32Array = []
var _mules: Array[MeshInstance3D] = []
var _baits: Array[Follower] = []
var _men: Array[Person] = []
var _diggers: Array[Person] = []
var _driver: Person
var _gates: Array[Person] = []
var _boards: Array[Node3D] = []
var _wall_at: Vector2
var _wall_way: Vector2 = Vector2(0, 1)
var _lifted: int = 0
var _digs: float = 0.0
var _walking: bool = false


## Once the land is there.
func _set_up() -> void:
	for one: Array in _about["path"]:
		var at: Vector2 = middle() + Terrain.pair(one)
		_sums.append(0.0 if _path.is_empty() else _sums[-1] + _path[-1].distance_to(at))
		_path.append(at)
	head = APART * CARTS
	if on():
		_remember()
	elif _about.has("gap") and _game.record.story.flags.has("carts_home"):  # it was mended then, and it stays mended
		laid = true
		(_game.scenery as Place).add_solid(_moved_solid(_about["gap"]["solid"]))


## What this hero has done of it already, after they have been somewhere else.
func _remember() -> void:
	head = float(_game.zone.my.get("carts_head", head))
	var it: int = int(_game.zone.my.get("carts", 0))
	gone = it & 7
	freed = it >> 3 & 3
	planks = it >> 5 & 3
	started = it & 4096 != 0
	if it & 128 != 0:
		laid = true
		(_game.scenery as Place).add_solid(_moved_solid(_about["gap"]["solid"]))


func on() -> bool:
	return not over and not spent() and not _game.record.story.flags.has("carts_home") and Story.all_hold(_about.get("if", []), _game.record)


## The planks lie further away than the carts can be seen.
func _far() -> float:
	return 95.0 if at_gap() else SEEN


func busy() -> bool:
	return on() and started and not _path.is_empty() and _near(front(), _far())


func has_flag(flag: String) -> bool:
	return _game.record.story.flags.has(flag)


## Big Luo and his men came along.
func with_men() -> bool:
	return has_flag("luo_asked") and not has_flag("luo_sent")


func with_shovels() -> bool:
	return has_flag("column_all")


func left() -> int:
	return CARTS - (gone & 1) - (gone >> 1 & 1) - (gone >> 2 & 1)


func is_lost(i: int) -> bool:
	return gone & (1 << i) != 0


func long() -> float:
	return _sums[-1]


func at(metres: float) -> Vector2:
	metres = clampf(metres, 0.0, long())
	var i: int = clampi(_sums.bsearch(metres), 1, _path.size() - 1)
	return _path[i - 1].lerp(_path[i], (metres - _sums[i - 1]) / maxf(_sums[i] - _sums[i - 1], 0.001))


func _on_land(p: Vector2) -> Vector3:
	return Vector3(p.x, maxf(Fighter.land.surface(p, 9.0), 0.0), p.y)


func front() -> Vector3:
	return _on_land(at(head))


func spot_of(i: int) -> Vector3:
	return _on_land(at(head - i * APART))


# --- What stands in the way

func _holes() -> Array:
	return _about.get("stuck", [])


func is_stuck() -> bool:
	return freed < _holes().size() and head >= float(_holes()[freed])


## The wheel that sticks belongs to the cart in the middle, or to whichever is still there.
func stuck_cart() -> int:
	for i: int in [1, 2, 0]:
		if not is_lost(i):
			return i
	return 0


func at_gap() -> bool:
	return _about.has("gap") and not laid and head >= float(_about["gap"]["after"])


func _plank(i: int) -> Vector3:
	return place(_about["gap"]["planks"][i])


func planks_needed() -> int:
	return _about["gap"]["planks"].size() if _about.has("gap") else 0


# --- Every frame

func tick(delta: float) -> void:
	if _path.is_empty():
		_set_up()
	if not on() or not _near(front(), _far()):
		_hold_back()
		if not _carts.is_empty() and not over:
			_clear()
		if over and not _carts.is_empty() and not _near(front(), _far()):
			_clear()
		_lay_out_planks()
		_stand_at_gates(delta)
		return
	if _carts.is_empty():
		_line_up()
	if _game.tide != _tide:
		if _game.tide >= FIRST and _game.tide < FIRST + (1 << 14):
			_follow(_game.tide)
		_tide = _game.tide
	held += delta
	_lay_out_planks()
	_hold_back()
	_go(delta)
	_show(delta)
	_stand_at_gates(delta)
	if not started:
		return
	_guard(delta)
	_command(delta)
	if _game.shared.keeps():
		_keep(delta)
	_tell()


func _hold_back() -> void:
	for i: int in bands():
		var it: Band = band(i)
		if not it.here and not it.paid:
			it.gone = not (on() and started and head >= float(it.about["after"])) or it.about.get("told", false) and has_flag("luo_sent")


func pressed() -> bool:
	return _ours().any(func(foe: Foe) -> bool: return _nearest_cart(foe.position)[1] < PRESSED)


func _go(delta: float) -> void:
	_walking = started and not over and not is_stuck() and not at_gap() and not pressed() and _heroes().any(func(one: Fighter) -> bool: return _nearest_cart(one.position)[1] < BESIDE)
	if _walking:
		head = minf(head + PACE * delta, long())
		_game.zone.my["carts_head"] = head


## [index, metres] of the cart that is nearest to a place.
func _nearest_cart(to: Vector3) -> Array:
	var found: int = 0
	var least: float = INF
	for i: int in CARTS:
		if not is_lost(i):
			var far: float = Fighter.flat(spot_of(i)).distance_to(Fighter.flat(to))
			if far < least:
				least = far
				found = i
	return [found, least]


## Everybody who has come for the carts and still stands.
func _ours() -> Array[Foe]:
	var made: Array[Foe] = []
	for i: int in bands():
		for foe: Foe in band(i).foes:
			if foe.alive():
				made.append(foe)
	return made


## Whoever was left behind on the road doesn't count.
func fights() -> bool:
	return _ours().any(func(foe: Foe) -> bool: return _nearest_cart(foe.position)[1] < ROUND and _game.band_of(foe).mood == Band.Mood.FIGHT)


func _guard(delta: float) -> void:
	if _baits.is_empty():
		for i: int in CARTS:
			var who: Follower = Follower.new("villager", LIFE)
			_game.add_child(who)
			who.visible = false
			_baits.append(who)
			_game.everyone.append(who)
	for i: int in CARTS:
		var one: Follower = _baits[i]
		one.posture.value = 0.0
		one.push = Vector3.ZERO
		one.position = spot_of(i) if not is_lost(i) else Vector3(0, -40, 0)
		if order == Order.DOWN and held < DOWN_FOR or not _game.shared.keeps():
			one.health = maxf(one.health, float(one.get_meta("kept", LIFE)))
		one.set_meta("kept", one.health)
		if not fights() and one.alive():
			one.health = minf(one.health + MENDS * delta * (1.0 if with_shovels() else 0.33), LIFE)
		one.advance(delta, _game.now, _game.camera.basis.z)
	for foe: Foe in _ours():
		for i: int in CARTS:
			if not is_lost(i) and not foe.foes.has(_baits[i]):
				foe.foes.append(_baits[i])


func wanted(foe: Foe) -> Fighter:
	if _baits.is_empty() or not has(_game.band_of(foe)):
		return null
	for one: Fighter in _heroes():
		if one.position.distance_to(foe.position) < (HEEDS if foe.health >= foe.most_health else HEEDS * 2.2):
			return null
	return _baits[_nearest_cart(foe.position)[0]]


func in_the_way() -> Array[Fighter]:
	var made: Array[Fighter] = []
	for i: int in _baits.size():
		if not is_lost(i):
			made.append(_baits[i])
	return made


func _keep(delta: float) -> void:
	for i: int in CARTS:
		if not is_lost(i) and (not _baits[i].alive() or _baits[i].health <= 1.0):
			_baits[i].rise()
			_baits[i].health = LIFE
			if left() > 1:
				_go_to(_code({"gone": gone | (1 << i)}))
	if is_stuck() and with_shovels() and not pressed():
		_digs += delta
		if _digs > DIG_FOR:
			_free_it()
	if head >= long() - 0.1 and not fights() and not over:
		_go_to(_code({"over": true}))


func _code(change: Dictionary) -> int:
	var it: Dictionary = {"gone": gone, "freed": freed, "planks": planks, "laid": laid, "order": int(order), "orders": orders, "started": started, "over": over}
	it.merge(change, true)
	return FIRST + int(it["gone"]) + int(it["freed"]) * 8 + int(it["planks"]) * 32 + int(it["laid"]) * 128 + int(it["order"]) * 256 + int(it["orders"]) % 4 * 1024 + int(it["started"]) * 4096 + int(it["over"]) * 8192


func _follow(tide: int) -> void:
	super(tide)
	var it: int = tide - FIRST
	_game.zone.my["carts"] = it
	if it & 4096 != 0 and not started:
		started = true
		_game.hud.announce("Three carts of rice", "Stay beside them, or the mule stops. They'll come for the rice, not for you.")
	for i: int in CARTS:
		if it & (1 << i) != 0 and not is_lost(i):
			_lose(i)
	if (it >> 3 & 3) > freed:
		freed = it >> 3 & 3
		_lifted = 0
		_digs = 0.0
		_game.impact.sound.play("land", 2.0, 0.8)
		_say("out", "", "It came up with a noise like a boot out of a bog." if not with_shovels() else "Feng looked at the hole the way a doctor looks at a tongue. Then twelve shovels went in, and it was over before the muleteer had finished his sentence.")
	planks = it >> 5 & 3
	if it & 128 != 0 and not laid:
		_mend_the_bridge()
	if (it >> 10 & 3) != orders % 4:
		orders += 1
		_obey((it >> 8 & 3) as Order)
	if it & 8192 != 0 and not over:
		_arrive()


func _lose(i: int) -> void:
	gone |= 1 << i
	_game.impact.sound.play("burst", 2.0, 0.6)
	_game.camera.kick(Vector3.DOWN, 0.8)
	for foe: Foe in _ours():
		if i < _baits.size():
			foe.foes.erase(_baits[i])
	_game.hud.toast(Words.say("A cart is lost. %d of %d are left") % [left(), CARTS], PaperTheme.SEAL, 6.0)
	_say("lost", "", "It went over slowly. The rice ran out of it for a long time.")


func _arrive() -> void:
	over = true
	order = Order.NONE
	_drop_baits()
	_say("home", "", "You could smell the lotus. The mule started to trot. Nobody had asked it to.")
	finish({"gives": _about["ends"] + ["flag:carts_%d" % left()]})


# --- What the hero can do

func at_hand() -> Dictionary:
	if not on() or not _game.hero.alive() or _path.is_empty():
		return {}
	var hero: Vector3 = _game.hero.position
	if started and not laid:
		for i: int in planks_needed():
			if planks & (1 << i) == 0 and _plank(i).distance_to(hero) < REACH:
				return {"text": Words.say("Pick up the plank"), "call": _take_plank.bind(i)}
	if _carts.is_empty():
		return {}
	if not started:
		return {"text": Words.say("Set off with the carts"), "call": func() -> void: _go_to(_code({"started": true}))} if _nearest_cart(hero)[1] < 5.0 else {}
	if with_men() and fights():
		match _fitting():
			Order.STAND:
				return {"text": Words.say("Call: “Stand!”"), "call": _call.bind(Order.STAND)}
			Order.PUSH:
				return {"text": Words.say("Call: “Push!”"), "call": _call.bind(Order.PUSH)}
			Order.DOWN:
				return {"text": Words.say("Call: “Down!”"), "call": _call.bind(Order.DOWN)}
	if is_stuck() and spot_of(stuck_cart()).distance_to(hero) < REACH + 0.6:
		return {"text": Words.say("Lift the wheel"), "call": _lift}
	if at_gap():
		if planks == (1 << planks_needed()) - 1 and _on_land(Terrain.pair(_about["gap"]["edge"]) + middle()).distance_to(hero) < 5.0:
			return {"text": Words.say("Lay the planks"), "call": func() -> void: _go_to(_code({"laid": true}))}
	return {}


func _take_plank(i: int) -> void:
	var is_last: bool = planks != 0
	_go_to(_code({"planks": planks | (1 << i)}))
	_say("plank%d" % int(is_last), "", "That made two. The muleteer looked at them, and at the hole, and he held up his thumb with one eye shut." if is_last else "It was heavier than it looked. They always are.")
	_game.hud.toast(Words.say("Planks: %d of %d") % [(planks & 1) + (planks >> 1 & 1), planks_needed()], SignGauge.GOLD, 4.0)


## Once they have set off, the quest points to the carts, wherever they stand, or to what they need.
func quest_step(id: String) -> Array:
	if id != "carts" or not on() or not started or _path.is_empty():
		return []
	if at_gap():
		var hero: Vector3 = _game.hero.position
		var next: Vector3 = Vector3.INF
		for i: int in planks_needed():
			if planks & (1 << i) == 0 and (next == Vector3.INF or _plank(i).distance_to(hero) < next.distance_to(hero)):
				next = _plank(i)
		if next != Vector3.INF:
			return [next, Words.say("The bridge is out. Planks found: %d of %d") % [(planks & 1) + (planks >> 1 & 1), planks_needed()]]
		return [_on_land(Terrain.pair(_about["gap"]["edge"]) + middle()), Words.say("You have both planks. Lay them at the broken bridge")]
	if _near(front(), BESIDE * 1.5):
		return [front(), Words.say("Stay beside the carts to the end of the road")]
	return [front(), Words.say("The carts are waiting where you left them. Go back to them")]


func _lift() -> void:
	_lifted += 1
	_game.impact.sound.play("body_heavy", 0.0, 1.0 + 0.1 * _lifted)
	_game.hero.show_art("firm", spot_of(stuck_cart()), Vector3.BACK, 0.8)
	if _lifted >= LIFTS:
		_free_it()


func _free_it() -> void:
	_digs = 0.0
	_go_to(_code({"freed": freed + 1}))


func _mend_the_bridge() -> void:
	laid = true
	(_game.scenery as Place).add_solid(_moved_solid(_about["gap"]["solid"]))
	_game.impact.sound.play("land", 3.0, 0.7)
	_game.hud.small_map.look_again()
	_game.hud.toast("The planks are down. The carts can cross.", SignGauge.GOLD, 5.0)


func _moved_solid(plain: Dictionary) -> Dictionary:
	var made: Dictionary = plain.duplicate()
	var there: Vector2 = Terrain.pair(plain["at"]) + middle()
	made["at"] = [there.x, there.y]
	return made


# --- The old soldiers

## The order that makes sense now, so that one button is enough.
func _fitting() -> Order:
	if order == Order.STAND and held < STANDS_FOR:
		return Order.PUSH if held > 0.7 and _before_the_wall().size() > 0 else Order.NONE
	if order in [Order.PUSH, Order.DOWN] and held < RESTS:
		return Order.NONE
	var near: int = 0
	var far: int = 0
	for foe: Foe in _ours():
		var gap: float = _nearest_cart(foe.position)[1]
		if foe.about.get("body", "") == "Archer":
			far += int(gap < 20.0)
		else:
			near += int(gap < 14.0)
	return Order.STAND if near > 0 else Order.DOWN if far > 0 else Order.NONE


func _call(which: Order) -> void:
	if _fitting() == which:
		_go_to(_code({"order": int(which), "orders": orders + 1}))


func _obey(which: Order) -> void:
	var before: Order = order
	order = which
	held = 0.0
	match which:
		Order.STAND:
			var middle_of: Vector2 = Vector2.ZERO
			var count: int = 0
			for foe: Foe in _ours():
				if foe.about.get("body", "") != "Archer" and _nearest_cart(foe.position)[1] < 18.0:
					middle_of += Fighter.flat(foe.position)
					count += 1
			var foes_at: Vector2 = middle_of / maxi(count, 1) if count > 0 else Fighter.flat(front()) + Vector2(0, 5)
			var cart: Vector2 = Fighter.flat(spot_of(_nearest_cart(Vector3(foes_at.x, 0, foes_at.y))[0]))
			_wall_way = (foes_at - cart).normalized() if foes_at.distance_to(cart) > 0.3 else Vector2(0, 1)
			_wall_at = cart + _wall_way * WALL_FAR
			_game.impact.sound.play("finisher", 0.0, 0.7)
			_game.hud.caption(_game.record.name, "STAND!")
			_say("wall", "", "They stood there in the dust, shoulder to shoulder, eight of them, and nothing got by. The youngest was fifty-eight.")
		Order.PUSH:
			if before != Order.STAND:
				return
			_game.hud.caption(_game.record.name, "PUSH!")
			_game.impact.sound.play("body_heavy", 3.0, 0.6)
			_game.camera.kick(Vector3(_wall_way.x, 0, _wall_way.y), 1.0)
			for foe: Foe in _before_the_wall():
				foe.flash_white()
				if _game.shared.keeps():
					foe.push += Vector3(_wall_way.x, 0, _wall_way.y) * 9.0
				foe.break_open()
		Order.DOWN:
			_game.hud.caption(_game.record.name, "DOWN!")
			_game.impact.sound.play("swap", 0.0, 0.7)


## {along, before} of a place, seen from the wall.
func _from_wall(p: Vector2) -> Vector2:
	var way: Vector2 = p - _wall_at
	return Vector2(way.dot(_wall_way.orthogonal()), way.dot(_wall_way))


func _before_the_wall() -> Array[Foe]:
	return _ours().filter(func(foe: Foe) -> bool:
		var there: Vector2 = _from_wall(Fighter.flat(foe.position))
		return absf(there.x) < WALL_WIDE + 0.6 and there.y > -0.6 and there.y < PUSHES)


## Nobody gets through while they stand.
func _command(_delta: float) -> void:
	if not with_men() or order != Order.STAND:
		return
	if held > STANDS_FOR or not fights() and held > 2.0:
		order = Order.NONE
		return
	if held < 0.35 or not _game.shared.keeps():
		return
	for foe: Foe in _ours():
		var there: Vector2 = _from_wall(Fighter.flat(foe.position))
		if absf(there.x) < WALL_WIDE and there.y < 0.9 and there.y > -1.6:
			var out: Vector2 = Fighter.flat(foe.position) + _wall_way * (0.9 - there.y)
			foe.position = Vector3(out.x, foe.position.y, out.y)


func _spot_of_man(i: int) -> Vector2:
	if order == Order.STAND or order == Order.PUSH and held < 0.8:
		return _wall_at + _wall_way.orthogonal() * (i - (MEN - 1) * 0.5) * (WALL_WIDE * 2.0 / MEN) + _wall_way * (1.5 if order == Order.PUSH else 0.0)
	var along: float = head + 3.4 - (i / 2) * 4.4
	var here: Vector2 = at(along)
	var way: Vector2 = (at(along + 0.5) - at(along - 0.5)).normalized()
	return here + way.orthogonal() * (2.0 if i % 2 == 0 else -2.0)


func _tell() -> void:
	if is_stuck():
		_say("stuck%d" % freed, "", "“There!” said the muleteer. “What did I tell you? Square!”" if freed == 0 else "“And that one's round,” said the muleteer. “It just doesn't like it here.”")
	if at_gap():
		_say("gap", "", "The bridge was out, as promised. There were two of the long planks lying about somewhere on this side. Whoever had taken them up hadn't wanted to carry them far.")
	if has_flag("luo_sent"):
		return
	if fights() and with_men() and orders == 0:
		_say("teach", "luo", "You'd have to say it, though. When to stand, and when to push.")


# --- The ones who went home

func _stand_at_gates(delta: float) -> void:
	var here: bool = has_flag("luo_sent") and Story.all_hold(_about.get("if", []), _game.record)
	if here and _gates.is_empty():
		for one: Dictionary in _about.get("gates", []):
			var man: Person = Person.new("Soldier" if _gates.size() % 2 == 0 else "Shieldman")
			_game.scenery.add_child(man)
			man.position = place(one["at"])
			man.rotation.y = deg_to_rad(float(one.get("turn", 0.0)))
			man.live(["arms_folded", "hands_back", "idle"][_gates.size() % 3])
			_gates.append(man)
			var gate: MeshInstance3D = _make_gate()
			_game.scenery.add_child(gate)
			gate.position = man.position + Vector3(0.95, 0, -0.2).rotated(Vector3.UP, man.rotation.y)
			gate.rotation.y = man.rotation.y
	if not here:
		return
	for i: int in _gates.size():
		if _gates[i].position.distance_to(_game.hero.position) < SEEN * 0.6:
			_gates[i].tick(delta)
			if _gates[i].position.distance_to(_game.hero.position) < 7.0:
				_say("gate%d" % i, "", ["He had no helmet on, and it took you a moment. “Three of them, behind the willows,” he said, out of the corner of his mouth. “I thought I'd report it. They've gone.” And then, as if it were a wonderful thing, “This is my gate.”", "“There were some fellows here with hooks,” said the next old man. “They wanted to know who I thought I was.” He considered it. “So I told them,” he said.", "The third one only stood up straight as you went by, and then he remembered, and leaned on his fence again."][i % 3])


static func _make_gate() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	for x: float in [-0.7, 0.7]:
		paint.box(Vector3(x - 0.06, 0, -0.06), Vector3(x + 0.06, 1.35, 0.06), Brushwork.WOOD)
	for y: float in [0.35, 0.72, 1.08]:
		paint.box(Vector3(-0.7, y, -0.03), Vector3(0.7, y + 0.1, 0.03), Brushwork.PLANK, 0.5)
	return _mesh_of(paint)


# --- What is seen

func _line_up() -> void:
	for i: int in CARTS:
		var cart: MeshInstance3D = _make_cart(i)
		_game.scenery.add_child(cart)
		_carts.append(cart)
		var wheels: MeshInstance3D = _make_wheels(4 if i == 1 else 12)
		cart.add_child(wheels)
		wheels.position = Vector3(0, ROLL, -0.1)
		_wheels.append(wheels)
		_tipped.append(1.0 if is_lost(i) else 0.0)
		var mule: MeshInstance3D = Place.single("Mule")
		_game.scenery.add_child(mule)
		_mules.append(mule)
	_driver = _puppet(77, 1.0)
	if with_men():
		for i: int in MEN:
			var man: Person = Person.new("Giant" if i == 0 else "Shieldman" if i % 2 == 0 else "Soldier", "" if i == 0 else "Sabre" if i % 2 == 0 else "Spear")
			_game.scenery.add_child(man)
			man.position = _on_land(_spot_of_man(i))
			man.scale = Vector3.ONE * (1.12 if i == 0 else 1.0)
			_men.append(man)
	if with_shovels():
		for i: int in 4:
			var one: Person = _puppet(61 + i * 4, 0.95 + 0.03 * i)
			_diggers.append(one)
	_place_all(0.0)


## The planks lie there from the beginning, however far away the carts are. One that was picked up stays picked up.
func _lay_out_planks() -> void:
	if _boards.is_empty() and on() and _about.has("gap") and not laid:
		for i: int in planks_needed():
			var paint: Brushwork = Brushwork.new()
			paint.box(Vector3(-0.28, 0.02, -2.6), Vector3(0.28, 0.16, 2.6), Brushwork.PLANK)
			var board: MeshInstance3D = _mesh_of(paint)
			_game.scenery.add_child(board)
			board.position = _plank(i)
			board.rotation.y = 0.7 + i
			_boards.append(board)
	for i: int in _boards.size():
		_boards[i].visible = planks & (1 << i) == 0 and not laid


func _puppet(look: int, size: float) -> Person:
	var one: Person = Person.new("Hero")
	_game.scenery.add_child(one)
	one.dress(Appearance.stranger(look), {}, Color("#8d8a80"))
	one.scale = Vector3.ONE * size
	one.position = front()
	one.play("idle", 0.0)
	return one


func _place_all(delta: float) -> void:
	for i: int in CARTS:
		if is_lost(i):
			_tipped[i] = minf(_tipped[i] + delta * 0.7, 1.0)
			_carts[i].rotation.z = _tipped[i] * 1.25
			_mules[i].visible = _tipped[i] < 1.0
			continue
		var here: Vector2 = at(head - i * APART)
		var way: Vector2 = (at(head - i * APART + 0.6) - at(head - i * APART - 0.6)).normalized()
		_carts[i].position = _on_land(here)
		_carts[i].rotation.y = atan2(way.x, way.y)
		var bumps: float = absf(sin(head * 1.4 + i)) * (0.07 if i == 1 else 0.02) if _walking else 0.0
		_carts[i].position.y += bumps - (0.16 if is_stuck() and i == stuck_cart() else 0.0)
		_carts[i].rotation.z = 0.12 if is_stuck() and i == stuck_cart() else 0.0
		_wheels[i].rotation.x = head / ROLL
		_mules[i].position = _on_land(here + way * 1.95) + Vector3(0, absf(sin(head * 2.6 + i * 1.3)) * 0.05 if _walking else 0.0, 0)
		_mules[i].rotation.y = atan2(way.x, way.y)


func _show(delta: float) -> void:
	_place_all(delta)
	var way: Vector2 = (at(head + 0.6) - at(head - 0.6)).normalized()
	_lead(_driver, Fighter.flat(front()) + way * 2.2 + way.orthogonal() * 1.0, delta, "walk", "idle")
	for i: int in _men.size():
		var stands: bool = order == Order.STAND or order == Order.PUSH and held < 0.8
		var down: bool = order == Order.DOWN and held < DOWN_FOR
		_lead(_men[i], _spot_of_man(i), delta, "run" if stands else "walk", "broken" if down else "spear_idle" if stands and i % 2 == 1 else "hold_low" if i % 2 == 0 else "hold_tall", 7.5 if stands else PACE * 1.35, _wall_way if stands else Vector2.ZERO)
	for i: int in _diggers.size():
		var digging: bool = is_stuck()
		var goal: Vector2 = Fighter.flat(spot_of(stuck_cart())) + Vector2.RIGHT.rotated(TAU * i / 4.0 + 0.6) * 1.5 if digging else at(head - APART * CARTS - 0.6 - (i / 2) * 1.3) + way.orthogonal() * (0.6 if i % 2 == 0 else -0.6)
		_lead(_diggers[i], goal, delta, "run" if digging else "walk", "staff_smash" if digging else "idle", 4.6 if digging else PACE * 1.4, Fighter.flat(spot_of(stuck_cart())) - goal if digging else Vector2.ZERO)


## Walks a puppet to where it belongs.
func _lead(one: Person, goal: Vector2, delta: float, going: String, resting: String, pace: float = PACE * 1.35, looks: Vector2 = Vector2.ZERO) -> void:
	var way: Vector2 = goal - Fighter.flat(one.position)
	var goes: bool = way.length() > (0.25 if one.player.assigned_animation == going else 0.7)
	var clip: String = going if goes else resting
	if one.player.assigned_animation != clip or not one.player.is_playing() and clip == "staff_smash":
		one.play(clip, 0.15, 1.5 if clip == "walk" else 1.0)
	if goes:
		var next: Vector2 = Fighter.flat(one.position).move_toward(goal, pace * delta * (3.0 if way.length() > 8.0 else 1.0))
		one.position = _on_land(next)
	var look: Vector2 = way if goes else looks if looks != Vector2.ZERO else at(head + 0.6) - at(head - 0.6)
	one.rotation.y = lerp_angle(one.rotation.y, atan2(look.x, look.y), minf(delta * 9.0, 1.0))
	one.tick(delta)


static func _mesh_of(paint: Brushwork) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = Ink.material("scenery")
	return made


static func _make_cart(number: int) -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.62, 0.62, -1.15), Vector3(0.62, 0.74, 0.95), Brushwork.PLANK)
	for x: float in [-0.62, 0.54]:
		paint.box(Vector3(x, 0.74, -1.15), Vector3(x + 0.08, 0.98, 0.95), Brushwork.WOOD, 0.6)
		paint.box(Vector3(x * 0.72, 0.64, 0.95), Vector3(x * 0.72 + 0.07, 0.72, 2.3), Brushwork.WOOD, 0.5)
	for i: int in 9:
		var row: int = i / 6
		var x: float = [-0.30, 0.30][i % 2] if row == 0 else 0.0
		var z: float = -0.80 + (i / 2) * 0.66 if row == 0 else -0.62 + (i - 6) * 0.55
		var y: float = 0.74 + row * 0.33
		var ink: Color = Brushwork.WALL.darkened(0.05 * ((i + number) % 3))
		paint.box(Vector3(x - 0.27, y, z - 0.29), Vector3(x + 0.27, y + 0.32, z + 0.29), ink, 0.7)
		paint.box(Vector3(x - 0.07, y + 0.32, z - 0.05), Vector3(x + 0.07, y + 0.37, z + 0.05), Brushwork.RUSH, 0.3)
	return _mesh_of(paint)


## Both on one axle, around which they turn. One cart has square ones, whatever the muleteer says about it.
static func _make_wheels(sides: int) -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	for x: float in [-0.72, 0.72]:
		var near: PackedVector3Array = []
		var far: PackedVector3Array = []
		for i: int in sides:
			var turn: float = TAU * (i + 0.5) / sides
			near.append(Vector3(x - 0.05, cos(turn) * ROLL, sin(turn) * ROLL))
			far.append(Vector3(x + 0.05, cos(turn) * ROLL, sin(turn) * ROLL))
		for i: int in sides:
			paint._face([near[i], near[(i + 1) % sides], far[(i + 1) % sides], far[i]], Brushwork.WOOD, 0.5)
			paint._face([far[i], near[i], near[(i + 1) % sides], far[(i + 1) % sides]], Brushwork.WOOD, 0.5)
		paint._face(near, Brushwork.PLANK, 0.8)
		var back_side: PackedVector3Array = far.duplicate()
		back_side.reverse()
		paint._face(back_side, Brushwork.PLANK, 0.8)
		near.reverse()
		paint._face(near, Brushwork.PLANK, 0.8)
		paint._face(far, Brushwork.PLANK, 0.8)
	paint.box(Vector3(-0.8, -0.06, -0.06), Vector3(0.8, 0.06, 0.06), Brushwork.DARK, 0.4)
	return _mesh_of(paint)


func status() -> String:
	if not busy():
		return ""
	var carts: String = Words.say("Carts: %d of %d") % [left(), CARTS]
	var what: String = Words.say("%d steps to go") % ceili(maxf(long() - head, 0.0) * 1.4)
	if is_stuck():
		what = Words.say("The people with the shovels dig it out") if with_shovels() else Words.say("A wheel is stuck. Lift it: %d of %d") % [_lifted, LIFTS]
	elif at_gap():
		what = Words.say("The bridge is out. Planks found: %d of %d") % [(planks & 1) + (planks >> 1 & 1), planks_needed()]
	elif not _walking and not pressed():
		what = Words.say("The mule waits for you")
	return "%s   ·   %s" % [carts, what]


func trick() -> String:
	return "They go for the rice. Stay beside the carts, and call “Stand!” and then “Push!” when they are close to the shields." if with_men() else "They go for the rice. Strike whoever stands at a cart, and don't run after the others."


func back() -> float:
	return 3.5


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not on() or _carts.is_empty():
		return made
	if not started:
		return [LeadMark.sign_over(front() + Vector3(0, 2.6, 0), "车", "Set off with the carts")]
	for i: int in _baits.size():
		if not is_lost(i) and _baits[i].health < LIFE * 0.45:
			made.append({"at": spot_of(i) + Vector3(0, 2.5, 0), "seal": "车", "ink": PaperTheme.SEAL, "text": Words.say("This cart is nearly gone"), "always": true})
	for foe: Foe in _ours():
		if _nearest_cart(foe.position)[1] < 2.6 and made.size() < 4:
			made.append({"at": foe.position + Vector3(0, 2.8, 0), "seal": "打", "ink": PaperTheme.SEAL, "text": "He's after the rice. Strike him down", "always": true})
	if is_stuck() and not with_shovels():
		made.append(LeadMark.sign_over(spot_of(stuck_cart()) + Vector3(0, 2.4, 0), "抬", "Lift the wheel"))
	if at_gap():
		for i: int in planks_needed():
			if planks & (1 << i) == 0:
				made.append(LeadMark.sign_over(_plank(i) + Vector3(0, 1.4, 0), "板", "A long plank"))
		if planks == (1 << planks_needed()) - 1:
			made.append(LeadMark.sign_over(_on_land(Terrain.pair(_about["gap"]["edge"]) + middle()) + Vector3(0, 1.6, 0), "桥", "Lay the planks"))
	return made


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if on() and not _path.is_empty():
		made.append({"at": front(), "kind": "friend"})
		if started and at_gap():
			for i: int in planks_needed():
				if planks & (1 << i) == 0:
					made.append({"at": _plank(i), "kind": "news"})
	return made


func _drop_baits() -> void:
	for foe: Foe in _game.foes:
		for one: Follower in _baits:
			foe.foes.erase(one)
	for one: Follower in _baits:
		_game.everyone.erase(one)
		one.queue_free()
	_baits.clear()


func _clear() -> void:
	_drop_baits()
	for one: Node3D in _carts + _mules + _men + _diggers + _boards + ([_driver] if _driver != null else []):
		one.queue_free()
	_carts.clear()
	_wheels.clear()
	_mules.clear()
	_men.clear()
	_diggers.clear()
	_boards.clear()
	_tipped.clear()
	_driver = null


func leave() -> void:
	_clear()
	_gates.clear()
