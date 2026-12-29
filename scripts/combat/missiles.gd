class_name Missiles
extends Node3D
## Knives, needles and arrows in flight. They come from a pool, and those that return look for the hand that threw them.

const HEIGHT: float = 1.15
const MOST: int = 60
const SAME_TARGET: int = 2

var spirits: Spirits = Spirits.new()
var crowd: Array[Fighter] = []  ## whom the creatures of a friend seem to hunt
var things: Breakables  ## what they cut on their way
var _flying: Array[Dictionary] = []
var _spare: Array[Dictionary] = []
var _now: float = 0.0


func _init() -> void:
	add_child(spirits)


## Settles an open hit window: a throw leaves the hand once and creatures the weapon, everything else hits at once.
func handle(from: Fighter, window: Dictionary, targets: Array[Fighter]) -> void:
	var kind: String = window["move"]["shape"]["type"]
	if kind not in ["throw", "spirits"]:
		HitResolver.resolve(from, window, targets)
	elif not window.get("thrown", false):
		window["thrown"] = true
		if kind == "throw":
			launch(from, window, targets)
		else:
			spirits.launch(from, window, targets)


## For a friend's hero: its missiles are only shown.
func show_only(from: Fighter, window: Dictionary) -> void:
	match str(window["move"]["shape"]["type"]):
		"throw":
			handle(from, window, [])
		"spirits":
			if not window.get("thrown", false):
				window["thrown"] = true
				spirits.launch(from, window, crowd, true)


func launch(from: Fighter, window: Dictionary, targets: Array[Fighter]) -> void:
	var shape: Dictionary = window["move"]["shape"]
	var count: int = int(shape["count"])
	var wide: float = deg_to_rad(float(shape["spread"]))
	for i: int in count:
		var turn: float = 0.0
		if count > 1:
			# A full ring has no two at the same place; a fan reaches from edge to edge.
			turn = wide * i / count if wide > 6.2 else wide * (float(i) / (count - 1) - 0.5)
		_fly(from, window, targets, turn)


func _fly(from: Fighter, window: Dictionary, targets: Array[Fighter], turn: float) -> void:
	if _flying.size() >= MOST:
		_land(_flying[0])
	var one: Dictionary = _spare.pop_back() if not _spare.is_empty() else _make()
	var shape: Dictionary = window["move"]["shape"]
	one.merge({
		"from": from, "targets": targets, "window": window, "id": from.form.id if from.form != null else "", "shape": shape,
		"at": from.position + Vector3(0, HEIGHT, 0) + from.facing() * 0.5, "facing": from.facing(), "turn": turn,
		"gone": 0.0, "home": false, "touched": {}, "paid": false, "rise": _rise(from, targets, float(shape["range"])),
	}, true)
	var node: MeshInstance3D = one["node"]
	node.mesh = Person.weapon_mesh(str(shape.get("model", from.style().get("weapon", {}).get("model", "Knife"))))
	node.visible = true
	(one["stroke"] as RibbonStroke).start({"kind": "thrust", "width": 0.16, "life": 0.45 if from.style().get("brush", {}).get("form", "") == "grow" else 0.3}, from.tint, from.faint, from.style().get("brush", {}),
		str(from.build.about().get("spread", "")))
	_flying.append(one)


## How steeply it has to climb or fall to meet the target it is thrown at.
func _rise(from: Fighter, targets: Array[Fighter], far: float) -> float:
	var best: float = INF
	var rise: float = 0.0
	for target: Fighter in targets:
		var way: Vector3 = target.position - from.position
		var height: float = way.y
		way.y = 0.0
		var length: float = way.length()
		if target.alive() and length < far + 2.0 and length > 0.5 and length < best and way.normalized().dot(from.facing()) > 0.8:
			best = length
			rise = clampf(height / length, -1.6, 1.6)
	return rise


func _make() -> Dictionary:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.material_override = Ink.material("ink")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3.ONE * 1.5
	add_child(node)
	var stroke: RibbonStroke = RibbonStroke.new()
	add_child(stroke)
	return {"node": node, "stroke": stroke}


func _land(one: Dictionary) -> void:
	(one["node"] as MeshInstance3D).visible = false
	(one["stroke"] as RibbonStroke).finish_now()
	_flying.erase(one)
	_spare.append(one)


func busy() -> bool:
	return not _flying.is_empty() or spirits.busy()


func clear() -> void:
	spirits.clear()
	for one: Dictionary in _flying.duplicate():
		_land(one)


func tick(delta: float, now: float, view: Vector3) -> void:
	_now = now
	spirits.tick(delta, now, view)
	for one: Dictionary in _flying.duplicate():
		if not is_instance_valid(one["from"]):
			_land(one)
			continue
		# Short steps, so a fast knife cannot jump past anybody.
		var left: float = delta
		while left > 0.0 and _flying.has(one):
			var step: float = minf(left, 0.012)
			left -= step
			_move(one, step, now - left)
		if _flying.has(one):
			(one["stroke"] as RibbonStroke).draw(view)
	for one: Dictionary in _flying + _spare:
		(one["stroke"] as RibbonStroke).tick(now)


func _move(one: Dictionary, delta: float, time: float) -> void:
	var shape: Dictionary = one["shape"]
	var from: Fighter = one["from"]
	var way: Vector3
	var speed: float = shape["speed"]
	if one["home"]:
		way = from.position + Vector3(0, HEIGHT, 0) - one["at"]
		if way.length() < 0.7:
			_land(one)
			if from.signature() != null:
				from.signature().caught()
			return
		way = way.normalized()
	else:
		var share: float = one["gone"] / float(shape["range"])
		var turn: float = one["turn"]
		if shape.get("curve", false):
			turn *= 1.7 * (1.0 - 1.9 * share)
		way = (one["facing"] as Vector3).rotated(Vector3.UP, turn)
		# It slows down before it turns back.
		speed *= 1.0 - 0.55 * share * share if shape.get("returns", false) else 1.0
	if not one["home"] and one["rise"] != 0.0:
		way = (way + Vector3(0, one["rise"], 0)).normalized()
	one["at"] += way * speed * delta
	one["gone"] += speed * delta
	var node: MeshInstance3D = one["node"]
	node.position = one["at"]
	node.basis = Basis(Quaternion(Vector3.UP, way)).scaled(Vector3.ONE * 1.5)
	(one["stroke"] as RibbonStroke).add(one["at"], one["at"] - way * 0.3, time)
	if not one["home"] and Fighter.land.blocks(one["at"]):
		_land(one)
		return
	if is_instance_valid(things):
		things.pierce(one["at"], Vector3(way.x, 0, way.z).normalized(), from)
	_touch(one, way)
	if _flying.has(one) and not one["home"] and one["gone"] >= float(shape["range"]):
		if shape.get("model", "") == "Arrow" and not shape.get("returns", false):  # it stays where it comes down
			Events.art_shown.emit(from, "plant:Arrow", Vector3(one["at"].x, maxf(one["at"].y - HEIGHT, 0.0), one["at"].z), -way, 0.7)
		if shape.get("returns", false):
			one["home"] = true
			one["touched"] = {}
		else:
			_land(one)


func _touch(one: Dictionary, way: Vector3) -> void:
	var from: Fighter = one["from"]
	for target: Fighter in (one["targets"] as Array).duplicate():
		if not is_instance_valid(target) or not target.alive() or one["touched"].has(target):
			continue
		var gap: Vector3 = target.stands_at() + Vector3(0, HEIGHT, 0) - one["at"]
		if absf(gap.y) > 1.3 or target.near(Fighter.flat(one["at"])).distance_to(Fighter.flat(one["at"])) > float(one["shape"]["radius"]) + target.girth:
			continue
		one["touched"][target] = true
		# A swarm spreads over a crowd. One target takes only two of its knives on the way out and two on the way back.
		var count: Dictionary = (one["window"] as Dictionary).get_or_add("home" if one["home"] else "out", {})
		if count.get(target, 0) >= SAME_TARGET:
			continue
		count[target] = count.get(target, 0) + 1
		if target.deflects(one["at"]):
			if target.family() == "hidden":
				_send_back(one, target)
			else:
				_land(one)
			return
		var move: Dictionary = one["window"]["move"]
		var hit: Dictionary = HitResolver.land(from, target, move, way, true, one["id"], one["window"]["index"])
		if hit["result"] in ["miss", "dodge"]:
			continue
		if float(move["qi"]) == 0.0 and not one["paid"]:
			one["paid"] = true
			from.gain_qi(Fighter.QI_LIGHT * 0.7)
		if not one["shape"].get("pierce", false):
			_land(one)
			return


## Somebody who throws knives catches this one and returns it.
func _send_back(one: Dictionary, by: Fighter) -> void:
	var shooter: Fighter = one["from"]
	var way: Vector3 = shooter.position - by.position
	way.y = 0.0
	var back: Array[Fighter] = [shooter]
	one.merge({"from": by, "targets": back, "facing": way.normalized(), "turn": 0.0, "gone": 0.0, "home": false, "rise": 0.0, "touched": {},
		"window": {"move": StyleData.find_move("liuying.3"), "index": 0}, "id": "liuying.3",
		"shape": {"type": "throw", "count": 1, "spread": 0, "range": 16.0, "speed": 24.0, "radius": 0.5}}, true)
