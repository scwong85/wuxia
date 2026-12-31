class_name Tides
extends RefCounted
## The rule of a land at a river that breathes: most of the time its bed is dry and people walk about on it. Then a bell rings, everybody
## climbs a ladder, and the river comes in for a while. It carries whoever is late to a pier, and enemies in a fight it carries off for good.
## Boats that lay in the mud float somewhere else meanwhile, and one can stand on them.
## "tides" of a zone: "from", "to": z of the water's edge when it is low and when it is high   "bell": [x, z]
##   "refuges": [[x, z], ...]   "boats": [{"low": [x, z, turn], "high": [x, z, turn]}, ...]
## In a party the keeper's clock counts, and the others hear of it by the tide of the place, see SetPiece.

enum Part { LOW, BELL, RISES, HIGH, FALLS }

const FIRST: int = 230000
const LASTS: PackedFloat32Array = [62.0, 8.0, 10.0, 32.0, 9.0]
const HURTS: float = 0.06
const BOAT: Vector2 = Vector2(5.6, 2.4)
const FLOATS: float = 0.55
const RINGS: int = 7

var part: Part = Part.LOW
var time: float = 0.0
var edge: float = 0.0
var boats: Array[Dictionary] = []  ## {node, solid, low, high}
var _game: Journey
var _about: Dictionary
var _water: Dictionary
var _sheet: MeshInstance3D
var _seen_tide: int = 0
var _rung: int = 0
var _hid: Array[Band] = []
var _soaked: float = 0.0


func _init(game: Journey, about: Dictionary) -> void:
	_game = game
	_about = about
	edge = float(about["from"])
	var land: Terrain = Fighter.land
	_water = {"at": Vector2(0, edge), "half": Vector2(land.half.x + 40.0, 0.01), "turn": 0.0, "round": false, "swift": true, "within": Rect2(-land.half.x - 40.0, float(about["to"]) - 2.0, land.half.x * 2.0 + 80.0, land.half.y + 42.0 - float(about["to"]))}
	land.waters.append(_water)
	_sheet = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	_sheet.mesh = plane
	_sheet.material_override = Ink.material("water")
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_game.scenery.add_child(_sheet)
	for one: Dictionary in about["boats"]:
		var node: MeshInstance3D = Place.single("Boat")
		node.scale = Vector3(1.5, 1.3, 1.6)
		_game.scenery.add_child(node)
		var low: Vector3 = _three(one["low"])
		var high: Vector3 = _three(one["high"])
		var solid: Dictionary = land.add({"kind": "boat", "at": [low.x, low.y], "size": [BOAT.x, BOAT.y], "top": FLOATS, "turn": low.z})
		var from: Vector2 = Vector2(minf(low.x, high.x), minf(low.y, high.y)) - Vector2(3, 3)
		solid["within"] = Rect2(from, Vector2(absf(low.x - high.x), absf(low.y - high.y)) + Vector2(6, 6))
		boats.append({"node": node, "solid": solid, "low": low, "high": high})
	land.sort_again()
	_flood()
	_float(0.0)


static func _three(list: Array) -> Vector3:
	return Vector3(float(list[0]), float(list[1]), float(list[2]))


## Whether the bed is under water now, or about to be.
func is_in() -> bool:
	return part in [Part.RISES, Part.HIGH, Part.FALLS]


## 0 when the river is out, 1 when it is all the way in.
func share() -> float:
	match part:
		Part.RISES:
			return smoothstep(0.0, 1.0, time / LASTS[part])
		Part.HIGH:
			return 1.0
		Part.FALLS:
			return 1.0 - smoothstep(0.0, 1.0, time / LASTS[part])
	return 0.0


## Seconds until the river comes, or 0 while it is there.
func until() -> float:
	return LASTS[0] - time + LASTS[1] if part == Part.LOW else LASTS[1] - time if part == Part.BELL else 0.0


## Somebody has woken the river: the bell rings within `seconds`.
func hurry(seconds: float) -> void:
	if part == Part.LOW and _game.shared.keeps():
		time = maxf(time, LASTS[0] - seconds)


func under_water(at: Vector3) -> bool:
	return Fighter.land.swift(Fighter.flat(at), at.y)


func tick(delta: float) -> void:
	time += delta
	_soaked = maxf(_soaked - delta, 0.0)
	if _game.shared.keeps():
		if time >= LASTS[part]:
			_be(((part + 1) % 5) as Part)
			_game.set_tide(FIRST + part)
	elif _game.tide != _seen_tide and _game.tide >= FIRST and _game.tide < FIRST + 5:
		_be((_game.tide - FIRST) as Part)
	_seen_tide = _game.tide
	if part == Part.BELL and time > _rung * 1.0 and _rung < RINGS:
		_rung += 1
		_game.impact.sound.play("parry", 1.0, 0.55)
	if part in [Part.RISES, Part.FALLS]:
		_flood()
		_float(delta)
	elif part == Part.HIGH:
		_float(delta)
	if is_in():
		_carry_off()


func _be(next: Part) -> void:
	part = next
	time = 0.0
	_rung = 0
	match part:
		Part.BELL:
			_game.hud.toast("The bell. The river is coming in. Get up on a pier, a boat or a rock.", PaperTheme.SEAL, 7.0)
		Part.RISES:
			_game.impact.sound.play("splash", 2.0, 0.6)
			_climb_out()
			_game.zone._remark("firsttide", "", "Somebody rang a bell, out on the piers, and everybody who was down on the mud picked up what they had and climbed a ladder, without hurrying. And then the river came. It slid in between the posts as quietly as a cat, and it lifted the boats up, one after another, and looked at them, and put them down again somewhere else.")
		Part.LOW:
			for one: Band in _hid:
				if not one.paid:
					one.gone = false
			_hid.clear()
	_flood()
	_float(0.0)


func _flood() -> void:
	edge = lerpf(float(_about["from"]), float(_about["to"]), share())
	var far: float = Fighter.land.half.y + 40.0
	_water["at"] = Vector2(0, (edge + far) * 0.5)
	_water["half"] = Vector2(Fighter.land.half.x + 40.0, (far - edge) * 0.5)
	_sheet.position = Vector3(0, 0.02, (edge + far) * 0.5)
	_sheet.scale = Vector3(Fighter.land.half.x * 2.0 + 80.0, 1, far - edge)


## Each boat goes when the water has reached it, and takes along whoever stands on it.
func _float(_delta: float) -> void:
	for i: int in boats.size():
		var one: Dictionary = boats[i]
		var low: Vector3 = one["low"]
		var high: Vector3 = one["high"]
		var there: float = smoothstep(0.45, 1.0, share())
		var solid: Dictionary = one["solid"]
		var before: Vector2 = solid["at"]
		var at: Vector2 = Vector2(low.x, low.y).lerp(Vector2(high.x, high.y), there)
		var turn: float = lerp_angle(deg_to_rad(low.z), deg_to_rad(high.z), there)
		if at != before:
			for who: Fighter in _game.everyone:
				if who.leap == null and absf(who.position.y - FLOATS) < 0.25 and Terrain.covers(solid, Fighter.flat(who.position), 0.1):
					who.position += Vector3(at.x - before.x, 0, at.y - before.y)
		solid["at"] = at
		solid["turn"] = turn
		var node: Node3D = one["node"]
		var bob: float = sin(_game.now * 0.0011 + i * 1.7) * 0.05 * share()
		node.position = Vector3(at.x, bob - 0.12 * (1.0 - share()), at.y)
		node.rotation = Vector3((0.16 if i % 2 == 0 else -0.14) * (1.0 - share()) + bob * 0.6, turn, 0)


func _carry_off() -> void:
	for one: Fighter in _game.everyone.duplicate():
		if one.leap != null or not one.alive() or one.position.y > 0.3 or not under_water(one.position):
			continue
		if one is Foe:
			if _game.shared.keeps():
				_game.impact.sound.play("splash", -4.0, 1.2)
				one.health = 0.0
				one.fall()
				Events.felled.emit(one)
			_game.zone._remark("swept", "", "The river took him by the feet, quite gently, and carried him off between the posts. You could hear him cursing for a long while.")
		elif one == _game.hero:
			if _soaked <= 0.0:
				_soaked = 1.5
				one.health = maxf(one.health - one.most_health * HURTS, 1.0)
				one.safe_at(refuge(one.position))
				one.go_back()
				_game.impact.sound.play("splash", 0.0, 0.9)
				_game.hud.toast("The river carried you to a pier.", PaperTheme.SEAL, 4.0)
		elif one is Follower:
			one.position = refuge(one.position)


func refuge(from: Vector3) -> Vector3:
	var best: Vector2 = Vector2.ZERO
	var least: float = INF
	for one: Array in _about["refuges"]:
		var far: float = Terrain.pair(one).distance_to(Fighter.flat(from))
		if far < least:
			least = far
			best = Terrain.pair(one)
	return Fighter.land.footing(best, 9.0)


## Whoever isn't busy knows the bell as well as you do.
func _climb_out() -> void:
	for one: Band in _game.bands:
		if one.gone or one.about.has("wave") or one.spot.z < float(_about["to"]) or one.spot.y > 0.4 or one.mood in [Band.Mood.FIGHT, Band.Mood.BACK]:
			continue
		one.gone = true
		_hid.append(one)
		_game.take_away(one.scatter())


func status() -> String:
	if part == Part.BELL:
		return Words.say("The river comes in %d") % ceili(until())
	if part == Part.LOW and until() < 25.0:
		return Words.say("Low water, %d more") % ceili(until())
	return Words.say("The river is in") if part == Part.HIGH else ""


func leave() -> void:
	Fighter.land.waters.erase(_water)
	Fighter.land.sort_again()
	boats.clear()
