class_name Captives
extends SetPiece
## Those of the forty who were dragged off, tied to a post in the hideout of the raiders. Whoever is cut loose takes a shovel and stays
## down until the fight begins, and then each of them knocks one raider over. It is wiser to free them first, and quietly.
## How many there are is what the march has lost, see March: "column_lost_3".   "post": where they sit   "gives": for having them all

const FIRST: int = 170000  ## the tide says who is free, one bit for each, see SetPiece.MOST
const MOST_SEEN: int = 6
const LOST: String = "column_lost_"
const REACH: float = 2.6
const SEEN: float = 30.0
const PACE: float = 5.6
const STRIKES_AT: float = 1.5
const SWING: float = 0.42  ## seconds until the shovel comes down
const RESTS: float = 5.5  ## and until it can come down again
const GOES_FOR: float = 9.0  ## seconds that they can be seen walking home

var free: int = 0
var home: bool = false
var _who: Array[Person] = []
var _shovels: Array[MeshInstance3D] = []
var _rest: PackedFloat32Array = []
var _aims: Array[Foe] = []
var _post: MeshInstance3D
var _gone: float = 0.0


func on() -> bool:
	return Story.all_hold(_about.get("if", []), _game.record) and not spent()


func many() -> int:
	for flag: String in _game.record.story.flags:
		if flag.begins_with(LOST):
			return clampi(int(flag.trim_prefix(LOST)), 1, MOST_SEEN)
	return 3


func freed() -> int:
	return range(_who.size()).filter(func(i: int) -> bool: return is_free(i)).size()


func is_free(i: int) -> bool:
	return free & (1 << i) != 0


func post() -> Vector3:
	return place(_about["post"])


func busy() -> bool:
	return on() and (fights() or freed() > 0) and _near(post(), SEEN)


func status() -> String:
	return Words.say("Cut loose: %d of %d") % [freed(), _who.size()] if busy() else ""


func trick() -> String:
	return "Cut the walkers loose. Each of them knocks a raider over."


func signs() -> Array[Dictionary]:
	if not on() or _who.is_empty() or freed() == _who.size() or post().distance_to(_game.hero.position) > 20.0:
		return []
	return [LeadMark.sign_over(post() + Vector3(0, 2.7, 0), "救", "Cut them loose")]


func tick(delta: float) -> void:
	if not on() and not home:
		if not _who.is_empty():
			leave()
		return
	if home:
		_walk_home(delta)
		return
	if not _near(post(), SEEN):
		return
	if _who.is_empty():
		_sit_them_down()
	if _game.tide != _tide:
		if _game.tide > FIRST and _game.tide < FIRST + (1 << MOST_SEEN):
			_follow(_game.tide)
		_tide = _game.tide
	if _near(post(), 15.0):
		_say("near", "", "Somebody up ahead was counting under their breath, slow and low, the way you count when you're scared of falling asleep. There were people tied to a post in there.")
	for i: int in _who.size():
		_rest[i] = maxf(_rest[i] - delta, 0.0)
		if is_free(i):
			_help(i, delta)
		_who[i].tick(delta)
	if freed() == _who.size() and not fights() and (band().gone or band().paid):
		home = true
		_say("home", "", "“Is it far?” one of them asked. “Home, I mean.” You said no, it wasn't far. They went off through the reeds in a line, and each of them held on to the next one's sleeve.")
		finish(_about)


func at_hand() -> Dictionary:
	if not on() or not _game.hero.alive() or _next() < 0 or post().distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Cut the rope"), "call": _cut}


## Whoever is still tied and sits nearest to the hero.
func _next() -> int:
	var found: int = -1
	for i: int in _who.size():
		if not is_free(i) and (found < 0 or _who[i].position.distance_to(_game.hero.position) < _who[found].position.distance_to(_game.hero.position)):
			found = i
	return found


func _cut() -> void:
	var i: int = _next()
	if i >= 0:
		_go_to(FIRST + (free | (1 << i)))


func _follow(tide: int) -> void:
	super(tide)
	var now: int = tide - FIRST
	for i: int in _who.size():
		if now & (1 << i) != 0 and not is_free(i):
			_who[i].play("hold_low", 0.25)
			_shovels[i].visible = true
			_game.impact.sound.play("swap", 0.0, 1.2)
			if not fights() and not band().gone:
				_say("quiet", "", "“Not yet,” she whispered. She felt around for her shovel until she had it, and she stayed right where she was. “You start,” she said. “Then us.”")
	free |= now


# --- What they do

func _sit_them_down() -> void:
	_post = _make_post()
	_game.scenery.add_child(_post)
	_post.position = post()
	for i: int in many():
		var turn: float = TAU * (i + 0.5) / many()
		var one: Person = Person.new("Hero")
		_game.scenery.add_child(one)
		one.dress(Appearance.stranger(60 + (i * 7 + 5) % Crowd.LOOKS), {}, Color("#8d8a80"))
		one.position = Fighter.land.footing(Fighter.flat(post()) + Vector2(sin(turn), cos(turn)) * 0.95, 0.6)
		one.rotation.y = turn
		one.live("sit_floor")
		var hand: BoneAttachment3D = BoneAttachment3D.new()
		one.skeleton.add_child(hand)
		hand.bone_name = "weapon.R"
		var shovel: MeshInstance3D = March._shovel()
		hand.add_child(shovel)
		shovel.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0))
		shovel.visible = false
		_who.append(one)
		_shovels.append(shovel)
		_rest.append(0.0)
		_aims.append(null)


func _help(i: int, delta: float) -> void:
	var one: Person = _who[i]
	if _aims[i] != null and (not is_instance_valid(_aims[i]) or not _aims[i].alive()):
		_aims[i] = null
	if _rest[i] > RESTS - SWING:  # the shovel is still coming down
		return
	if _rest[i] > 0.0 and _aims[i] != null:
		_hit(_aims[i])
		_aims[i] = null
	if not fights():
		if one.player.assigned_animation == "run":
			one.play("hold_low", 0.2)
		return
	var foe: Foe = _nearest(one)
	if foe == null or _rest[i] > 1.2:
		if one.player.assigned_animation == "run":
			one.play("staff_idle", 0.2)
		return
	var way: Vector3 = (foe.position - one.position) * Vector3(1, 0, 1)
	one.rotation.y = lerp_angle(one.rotation.y, atan2(way.x, way.z), minf(delta * 12.0, 1.0))
	if way.length() > STRIKES_AT:
		if one.player.assigned_animation != "run":
			one.play("run", 0.12)
		one.position = Fighter.land.footing(Fighter.flat(one.position + way.normalized() * PACE * delta), one.position.y + 0.4)
	elif _rest[i] <= 0.0:
		one.play("staff_smash", 0.08)
		_rest[i] = RESTS
		_aims[i] = foe


func _hit(foe: Foe) -> void:
	_game.impact.sound.play("contact_pole", 2.0, 0.8)
	foe.flash_white()
	if foe.state != Fighter.Kind.BROKEN:
		foe.break_open()
	_say("shovel", "", "He'd carried that shovel for three weeks so he could help somebody with it. It made a noise like a dropped pan. “There,” he said.")


## Somebody who still stands, and whom no other of them goes for.
func _nearest(one: Person) -> Foe:
	var found: Foe = null
	for foe: Foe in band().foes:
		if not foe.alive() or foe.state == Fighter.Kind.BROKEN or _aims.has(foe) or foe.position.distance_to(post()) > 16.0:
			continue
		if found == null or foe.position.distance_to(one.position) < found.position.distance_to(one.position):
			found = foe
	return found


func _walk_home(delta: float) -> void:
	if _who.is_empty():
		return
	_gone += delta
	var goal: Vector2 = middle() + Terrain.pair(_about["home"])
	for i: int in _who.size():
		var one: Person = _who[i]
		if _gone > 1.0 + i * 0.55:
			var way: Vector2 = goal - Fighter.flat(one.position)
			if one.player.assigned_animation != "walk":
				one.play("walk", 0.2, 1.3)
			one.rotation.y = lerp_angle(one.rotation.y, atan2(way.x, way.y), minf(delta * 7.0, 1.0))
			one.position = Fighter.land.footing(Fighter.flat(one.position) + way.normalized() * 2.0 * delta, one.position.y + 0.4)
		one.tick(delta)
	if _gone > GOES_FOR and not _near(_who[0].position, 14.0) or _gone > GOES_FOR * 3.0:
		leave()


static func _make_post() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	paint.box(Vector3(-0.13, 0, -0.13), Vector3(0.13, 2.0, 0.13), Brushwork.WOOD)
	for high: float in [0.45, 0.62, 0.8]:
		paint.box(Vector3(-0.17, high, -0.17), Vector3(0.17, high + 0.07, 0.17), Brushwork.PLANK, 0.4)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = paint.mesh()
	made.material_override = Ink.material("scenery")
	return made


func leave() -> void:
	for one: Person in _who:
		one.queue_free()
	_who.clear()
	_shovels.clear()
	_rest.clear()
	_aims.clear()
	free = 0
	_tide = 0
	if is_instance_valid(_post):
		_post.queue_free()
