class_name Sluices
extends RefCounted
## The rule of a land with one creek that people have split into several: the water goes where somebody lets it go. One channel has all of
## it, and the beds of the others are roads. Gates stand on both banks. Where the water runs, its wheels turn and its hammers go up and
## down, and whoever is in a bed when it comes is carried off.
## "sluices" of a zone: "first": the channel that has the water to begin with   "wide": metres   "channels": [{"id", "name", "points": [[x, z], ...],
##   "gates": [[x, z, degrees], ...], "hammers": [[x, z, degrees], ...], "wheels": [[x, z, degrees], ...]}]
## In a party the tide of the place says which channel it is, see SetPiece.

const FIRST: int = 240000
const PACE: float = 24.0  ## metres a second that the front of the water runs
const HURTS: float = 0.06
const REACH: float = 2.4
const BEAT: float = 1.5  ## seconds from one blow of a hammer to the next
const WARNS: float = 0.75
const WIDE: float = 1.45
const CRUSHES: float = 0.34  ## of the health of an enemy
const SEEN: float = 26.0

var now: int = -1  ## the channel that has the water
var hammered: int = 0
var swept: int = 0
var _game: Journey
var _about: Dictionary
var _channels: Array[Dictionary] = []  ## {about, legs: [{from, to, long, water, sheet}], long, filled, drained}
var _gates: Array[Dictionary] = []  ## {at, channel, board}
var _hammers: Array[Dictionary] = []  ## {at, channel, along, beam, late, struck}
var _wheels: Array[Dictionary] = []  ## {node, channel, along}
var _seen_tide: int = 0
var _soaked: float = 0.0
var _time: float = 0.0
var _danger: Danger


func _init(game: Journey, about: Dictionary) -> void:
	_game = game
	_about = about
	var wide: float = about["wide"]
	for one: Dictionary in about["channels"]:
		var made: Dictionary = {"about": one, "legs": [], "long": 0.0, "filled": 0.0, "drained": 0.0}
		for i: int in one["points"].size() - 1:
			var from: Vector2 = Terrain.pair(one["points"][i])
			var to: Vector2 = Terrain.pair(one["points"][i + 1])
			var way: Vector2 = (to - from).normalized()
			to += way * wide * 0.3
			var leg: Dictionary = {"from": from, "way": way, "long": from.distance_to(to), "starts": made["long"]}
			made["long"] += from.distance_to(Terrain.pair(one["points"][i + 1]))
			var whole: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(wide)
			leg["water"] = {"at": from, "half": Vector2(0.01, wide * 0.5), "turn": -way.angle(), "round": false, "swift": true, "within": whole}
			var sheet: MeshInstance3D = MeshInstance3D.new()
			var plane: PlaneMesh = PlaneMesh.new()
			plane.size = Vector2.ONE
			sheet.mesh = plane
			sheet.material_override = Ink.material("water")
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sheet.visible = false
			_game.scenery.add_child(sheet)
			leg["sheet"] = sheet
			leg["high"] = 0.02 + 0.006 * (i % 3) + 0.003 * _channels.size()
			made["legs"].append(leg)
		_channels.append(made)
	for c: int in _channels.size():
		for one: Array in _channels[c]["about"]["gates"]:
			_gates.append(_make_gate(one, c))
		for one: Array in _channels[c]["about"].get("hammers", []):
			_hammers.append(_make_hammer(one, c))
		for one: Array in _channels[c]["about"].get("wheels", []):
			_wheels.append(_make_wheel(one, c))
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	_send(_number(str(about["first"])))
	_channels[now]["filled"] = _channels[now]["long"] + 20.0
	_lay_out(_channels[now])
	Fighter.land.sort_again()


func _number(id: String) -> int:
	for c: int in _channels.size():
		if _channels[c]["about"]["id"] == id:
			return c
	return 0


## Whether there is water in this one, or has just been let in.
func flows(id: String) -> bool:
	return now == _number(id)


## Whether the water has already come as far as this spot of a channel.
func _wet_at(c: int, along: float) -> bool:
	return _channels[c]["filled"] > along and _channels[c]["drained"] < along


func _along(c: int, at: Vector2) -> float:
	var best: float = 0.0
	var least: float = INF
	for leg: Dictionary in _channels[c]["legs"]:
		var t: float = clampf((at - (leg["from"] as Vector2)).dot(leg["way"]), 0.0, leg["long"])
		var far: float = ((leg["from"] as Vector2) + (leg["way"] as Vector2) * t).distance_to(at)
		if far < least:
			least = far
			best = float(leg["starts"]) + t
	return best


func tick(delta: float) -> void:
	_time += delta
	_soaked = maxf(_soaked - delta, 0.0)
	if _game.tide != _seen_tide:
		_seen_tide = _game.tide
		if _seen_tide >= FIRST and _seen_tide < FIRST + _channels.size() and _seen_tide - FIRST != now:
			_send(_seen_tide - FIRST)
	var moved: bool = false
	for c: int in _channels.size():
		var one: Dictionary = _channels[c]
		if c == now and one["filled"] < one["long"] + 20.0:
			one["filled"] += PACE * delta
			moved = true
			_lay_out(one)
		elif c != now and one["filled"] > 0.0:
			one["drained"] += PACE * 1.4 * delta
			moved = true
			if one["drained"] > one["long"] + 20.0:
				one["filled"] = 0.0
				one["drained"] = 0.0
			_lay_out(one)
	if moved:
		_carry_off()
	_work(delta)


func _send(c: int) -> void:
	now = c
	_channels[c]["filled"] = 0.0
	_channels[c]["drained"] = 0.0
	for gate: Dictionary in _gates:
		var board: Node3D = gate["board"]
		board.position.y = 0.95 if gate["channel"] == now else 0.0
	_stamp()


## The map shows it too.
func _stamp() -> void:
	var map: Image = Fighter.land.picture
	if map == null:
		return
	for c: int in _channels.size():
		for leg: Dictionary in _channels[c]["legs"]:
			var shape: Dictionary = {"at": (leg["from"] as Vector2) + (leg["way"] as Vector2) * float(leg["long"]) * 0.5, "half": Vector2(float(leg["long"]) * 0.5, float(_about["wide"]) * 0.5), "turn": -(leg["way"] as Vector2).angle(), "round": false}
			ZonePaint.stamp(map, shape, Fighter.land.half, ZonePaint.WATER if c == now else ZonePaint.PATH)


func _lay_out(one: Dictionary) -> void:
	for leg: Dictionary in one["legs"]:
		var from: float = clampf(float(one["drained"]) - float(leg["starts"]), 0.0, leg["long"])
		var to: float = clampf(float(one["filled"]) - float(leg["starts"]), 0.0, leg["long"])
		var water: Dictionary = leg["water"]
		var there: bool = to - from > 0.1
		var sheet: MeshInstance3D = leg["sheet"]
		if there != sheet.visible:
			sheet.visible = there
			if there:
				Fighter.land.waters.append(water)
			else:
				Fighter.land.waters.erase(water)
			Fighter.land.sort_again()
		if not there:
			continue
		var at: Vector2 = (leg["from"] as Vector2) + (leg["way"] as Vector2) * (from + to) * 0.5
		water["at"] = at
		water["half"] = Vector2((to - from) * 0.5, float(_about["wide"]) * 0.5)
		sheet.position = Vector3(at.x, leg["high"], at.y)
		sheet.rotation.y = water["turn"]
		sheet.scale = Vector3(to - from, 1, _about["wide"])


## Nobody can stand in it when it comes.
func _carry_off() -> void:
	for one: Fighter in _game.everyone.duplicate():
		if one.leap != null or not one.alive() or one.position.y > 0.3 or not Fighter.land.swift(Fighter.flat(one.position), one.position.y):
			continue
		if one is Foe:
			if _game.shared.keeps() and (one as Foe).rank() != "boss":
				_take_away(one as Foe)
			swept += 1
			_game.zone._remark("swept", "", "You could hear it before you saw it. It came around the bend with sticks in its teeth, and it picked up the raider and his bedroll and his breakfast, and took them all downstream.")
		elif one == _game.hero:
			if _soaked <= 0.0:
				_soaked = 1.0
				one.health = maxf(one.health - one.most_health * HURTS, 1.0)
				_ashore(one)
				_game.impact.sound.play("splash", 0.0, 0.9)
				_game.hud.toast("The water put you out on the bank.", PaperTheme.SEAL, 4.0)
		elif one is Follower:
			_ashore(one)


func _take_away(foe: Foe) -> void:
	_game.impact.sound.play("splash", -4.0, 1.2)
	foe.health = 0.0
	foe.fall()
	Events.felled.emit(foe)


func _ashore(one: Fighter) -> void:
	var p: Vector2 = Fighter.flat(one.position)
	for c: int in _channels.size():
		for leg: Dictionary in _channels[c]["legs"]:
			if Terrain.covers(leg["water"], p):
				var side: Vector2 = (leg["way"] as Vector2).orthogonal()
				var off: float = (p - (leg["from"] as Vector2)).dot(side)
				p += side * ((1.0 if off >= 0.0 else -1.0) * (float(_about["wide"]) * 0.5 + 1.1) - off)
	one.position = Fighter.land.footing(Fighter.land.push_out(p, 0.0, 0.5), 0.6)


# --- What it drives

func _work(delta: float) -> void:
	var shown: Array[Dictionary] = []
	for wheel: Dictionary in _wheels:
		if _wet_at(wheel["channel"], wheel["along"]):
			(wheel["node"] as Node3D).rotate_object_local(Vector3.BACK, delta * 1.5)
	for one: Dictionary in _hammers:
		var beam: Node3D = one["beam"]
		if not _wet_at(one["channel"], one["along"]):
			beam.rotation.z = move_toward(beam.rotation.z, 0.5, delta * 0.8)
			one["phase"] = 0.0
			continue
		var before: float = one["phase"]
		one["phase"] = fposmod((_time + float(one["late"])) / BEAT, 1.0)
		var phase: float = one["phase"]
		beam.rotation.z = lerpf(0.0, 0.5, smoothstep(0.06, 0.8, phase)) if phase < 0.9 else lerpf(0.5, 0.0, (phase - 0.9) / 0.1)
		var at: Vector3 = one["at"]
		var far: float = at.distance_to(_game.hero.position)
		if far < SEEN and (1.0 - phase) * BEAT < WARNS:
			shown.append({"at": at, "wide": WIDE, "share": 1.0 - (1.0 - phase) * BEAT / WARNS})
		if before > phase and before > 0.5:
			_come_down(one, far)
	_danger.show_all(shown)


func _come_down(one: Dictionary, far: float) -> void:
	var at: Vector3 = one["at"]
	if far < SEEN:
		_game.impact.sound.play("body_heavy", -2.0 - far * 0.35, 0.6)
	for who: Fighter in _game.everyone.duplicate():
		if who is Follower or not who.alive() or who.leap != null or Fighter.flat(who.position - at).length() > WIDE or absf(who.position.y - at.y) > 1.2:
			continue
		if who is Foe:
			hammered += 1
			(one["beam"] as Node3D).rotation.z = 0.06
			if _game.shared.keeps():
				var foe: Foe = who
				foe.flash_white()
				if foe.health > foe.most_health * CRUSHES:
					foe.health -= foe.most_health * CRUSHES
					if foe.state != Fighter.Kind.BROKEN:
						foe.break_open()
				else:
					_take_away(foe)
			_game.impact.sound.play("contact_pole", 2.0, 0.6)
			_game.camera.kick(Vector3.DOWN, 0.5)
			_game.zone._remark("hammer", "", _about["hammer"])
		elif who == _game.hero:
			var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
			move["damage"] = _game.hero.most_health * 0.1 / (Damage.BASE * _game.hero.vigour())
			move["unparryable"] = true
			HitResolver.settle(_game.hero, _game.hero, move, Vector3.BACK, true)


# --- The gates

func _gate_here() -> Dictionary:
	for gate: Dictionary in _gates:
		if (gate["at"] as Vector3).distance_to(_game.hero.position) < REACH:
			return gate
	return {}


func _next_after(c: int) -> int:
	return (c + 1) % _channels.size()


func at_hand() -> Dictionary:
	var gate: Dictionary = _gate_here() if _game.hero.alive() else {}
	if gate.is_empty():
		return {}
	var to: int = _next_after(now) if gate["channel"] == now else int(gate["channel"])
	var text: String = Words.say("Close the gate   ·   the water goes to %s") % Words.say(_channels[to]["about"]["name"]) if gate["channel"] == now else Words.say("Open the gate   ·   the water comes here")
	return {"text": text, "call": _turn.bind(to)}


func _turn(to: int) -> void:
	_game.impact.sound.play("swap", 1.0, 0.6)
	_game.impact.sound.play("splash", -3.0, 0.5)
	_game.set_tide(FIRST + to)
	_seen_tide = FIRST + to
	if to != now:
		_send(to)


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for gate: Dictionary in _gates:
		var at: Vector3 = gate["at"]
		if at.distance_to(_game.hero.position) < 15.0:
			made.append({"at": at + Vector3(0, 2.7, 0), "seal": "闸", "ink": PaperTheme.INK, "text": "Gate"})
	return made


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for gate: Dictionary in _gates:
		made.append({"at": gate["at"], "kind": "gate"})
	return made



# --- How it looks

func _make_gate(one: Array, c: int) -> Dictionary:
	var node: Node3D = CellarRoom.made_of(_gate_paint())
	_game.scenery.add_child(node)
	node.position = Vector3(one[0], 0, one[1])
	node.rotation.y = deg_to_rad(float(one[2]))
	var plank: Brushwork = Brushwork.new()
	plank.box(Vector3(-0.72, 0.1, -0.06), Vector3(0.72, 1.15, 0.06), Brushwork.PLANK)
	plank.box(Vector3(-0.07, 1.15, -0.05), Vector3(0.07, 1.9, 0.05), Brushwork.WOOD)
	var board: Node3D = CellarRoom.made_of(plank)
	node.add_child(board)
	return {"at": node.position, "channel": c, "board": board}


static func _gate_paint() -> Brushwork:
	var paint: Brushwork = Brushwork.new()
	for side: float in [-1.0, 1.0]:
		paint.box(Vector3(side * 0.86 - 0.12, 0, -0.14), Vector3(side * 0.86 + 0.12, 2.3, 0.14), Brushwork.WOOD)
	paint.box(Vector3(-1.1, 2.05, -0.1), Vector3(1.1, 2.24, 0.1), Brushwork.WOOD)
	paint._cone(Vector3(-0.5, 1.55, 0.2), 0.07, Vector3(0.5, 1.55, 0.2), 0.07, Brushwork.PLANK, 6)
	return paint


## A beam on two posts with a stone head as large as a pig. At rest it is up, so that one can lie down under it.
func _make_hammer(one: Array, c: int) -> Dictionary:
	var still: Brushwork = Brushwork.new()
	for side: float in [-0.45, 0.45]:
		still.box(Vector3(-2.3, 0, side - 0.09), Vector3(-2.1, 1.2, side + 0.09), Brushwork.WOOD)
	still.box(Vector3(-2.26, 1.0, -0.5), Vector3(-2.14, 1.12, 0.5), Brushwork.WOOD)
	still._cone(Vector3(0, 0, 0), 1.1, Vector3(0, 0.07, 0), 1.0, Color("d8cfa8"), 12)
	var base: Node3D = CellarRoom.made_of(still)
	_game.scenery.add_child(base)
	var at: Vector3 = Fighter.land.footing(Vector2(one[0], one[1]), 0.6)
	base.position = at
	base.rotation.y = deg_to_rad(float(one[2]))
	var wood: Brushwork = Brushwork.new()
	wood.box(Vector3(-0.9, -0.11, -0.12), Vector3(2.35, 0.11, 0.12), Brushwork.PLANK)
	wood._cone(Vector3(2.2, -0.95, 0), 0.44, Vector3(2.2, 0.42, 0), 0.36, Brushwork.STONE, 9)
	var beam: Node3D = CellarRoom.made_of(wood)
	base.add_child(beam)
	beam.position = Vector3(-2.2, 1.06, 0)
	beam.rotation.z = 0.5
	return {"at": at, "channel": c, "along": _along(c, Vector2(one[0], one[1])), "beam": beam, "late": _hammers.size() * 0.5, "phase": 0.0}


func _make_wheel(one: Array, c: int) -> Dictionary:
	var paint: Brushwork = Brushwork.new()
	for i: int in 12:
		var turn: float = TAU * i / 12.0
		var next: float = TAU * (i + 1) / 12.0
		for side: float in [-0.5, 0.5]:
			paint._cone(Vector3(cos(turn) * 2.1, sin(turn) * 2.1, side), 0.08, Vector3(cos(next) * 2.1, sin(next) * 2.1, side), 0.08, Brushwork.WOOD, 4)
			if i % 2 == 0:
				paint._cone(Vector3(0, 0, side), 0.07, Vector3(cos(turn) * 2.1, sin(turn) * 2.1, side), 0.06, Brushwork.PLANK, 4)
		paint._cone(Vector3(cos(turn) * 2.15, sin(turn) * 2.15, -0.6), 0.16, Vector3(cos(turn) * 2.15, sin(turn) * 2.15, 0.6), 0.16, Brushwork.PLANK, 4)
	paint._cone(Vector3(0, 0, -1.0), 0.16, Vector3(0, 0, 1.0), 0.16, Brushwork.WOOD, 7)
	var node: Node3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(node)
	node.position = Vector3(one[0], 1.9, one[1])
	node.rotation.y = deg_to_rad(float(one[2]))
	return {"node": node, "channel": c, "along": _along(c, Vector2(one[0], one[1]))}


func leave() -> void:
	for one: Dictionary in _channels:
		for leg: Dictionary in one["legs"]:
			Fighter.land.waters.erase(leg["water"])
	Fighter.land.sort_again()
