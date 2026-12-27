class_name Spirits
extends Node3D
## Creatures of ink that a form lets loose ("spirits" as its shape). They leave the weapon wound around each other,
## part, and hunt through everybody within range, one after the other. Each touches everybody once.
##
## The shape says how many ("count"), which ("model"), how fast ("speed"), how far they look for prey ("range") and how
## near they have to come ("radius").

const LONG: float = 11.0 * Spirit.SIZE  ## nose to tail
const HEIGHT: float = 1.25  ## where they pass through a person
const TWINE: float = 0.62  ## seconds they wind around each other
const FADE: float = 0.8  ## seconds to dissolve
const LEAVE: float = 2.0  ## seconds they climb around the hero after the last one
const MOST: int = 8
const STEP: float = 0.008

var _flying: Array[Dictionary] = []
var _spare: Array[Dictionary] = []


func busy() -> bool:
	return not _flying.is_empty()


## `prey` is hunted; `harmless` creatures of a friend are only shown, the friend's own game says what they hit.
func launch(from: Fighter, window: Dictionary, prey: Array[Fighter], harmless: bool = false) -> void:
	var shape: Dictionary = window["move"]["shape"]
	var order: Array[Fighter] = _in_turn(from, prey, float(shape["range"]))
	var count: int = int(shape["count"])
	for i: int in count:
		if _flying.size() >= MOST:
			_rest(_flying[0])
		var one: Dictionary = _spare.pop_back() if not _spare.is_empty() else _make()
		# Each begins with another one, so they part and cross in the middle of the crowd.
		var mine: Array[Fighter] = order.duplicate()
		if i % 2 == 1:
			mine.reverse()
		var start: Vector3 = from.line_of("weapon")[0]
		one.merge({
			"from": from, "window": window, "id": from.form.id if from.form != null else "", "shape": shape, "prey": mine, "harmless": harmless,
			"at": start, "speed": from.facing() * 5.0 + Vector3(0, 5.0, 0), "age": 0.0, "turn": TAU * i / count, "home": from.position, "ahead": from.facing(),
			"way": PackedVector3Array([start]), "along": PackedFloat32Array([0.0]), "goal": null, "left": 0.0, "going": -1.0, "touched": {}, "shed": 0.0,
		}, true)
		var body: Spirit = one["body"]
		body.wear(str(shape.get("model", "Dragon")), from.tint, i % 2 == 0)
		body.lie_along(one["way"], one["along"])
		body.show_state(0.0, 0.0, 0.0)
		body.visible = true
		(one["wake"] as RibbonStroke).start({"kind": "cut", "width": 1.5, "life": 1.3, "layer": i % 2}, from.tint, from.faint * 0.8, {"split": 0.5, "wash": 0.5, "bump": 0.3},
			str(from.build.about().get("spread", "")))
		_flying.append(one)
	Events.art_shown.emit(from, "spirits", from.position, from.facing(), 1.0)


## The nearest first, and then always the nearest to the last one.
func _in_turn(from: Fighter, prey: Array[Fighter], far: float) -> Array[Fighter]:
	var left: Array[Fighter] = []
	for target: Fighter in prey:
		if target.alive() and target.position.distance_to(from.position) < far:
			left.append(target)
	var order: Array[Fighter] = []
	var at: Vector3 = from.position
	while not left.is_empty():
		var best: Fighter = left[0]
		for target: Fighter in left:
			if target.position.distance_to(at) < best.position.distance_to(at):
				best = target
		left.erase(best)
		order.append(best)
		at = best.position
	return order


func _make() -> Dictionary:
	var body: Spirit = Spirit.new()
	add_child(body)
	var wake: RibbonStroke = RibbonStroke.new()
	add_child(wake)
	return {"body": body, "wake": wake}


func _rest(one: Dictionary) -> void:
	(one["body"] as Spirit).visible = false
	(one["wake"] as RibbonStroke).finish_now()
	_flying.erase(one)
	_spare.append(one)


func clear() -> void:
	for one: Dictionary in _flying.duplicate():
		_rest(one)


## Draws one of them behind the loading screen, so the browser has its shader ready.
func rehearse(at: Vector3) -> void:
	if _spare.is_empty():
		_spare.append(_make())
	var body: Spirit = _spare[0]["body"]
	body.wear("Dragon", Color.WHITE, true)
	body.lie_along(PackedVector3Array([at - Vector3(LONG, 0, 0), at]), PackedFloat32Array([0.0, LONG]))
	body.show_state(0.0, LONG * 2.0, 0.0)
	body.visible = true


func end_rehearsal() -> void:
	for one: Dictionary in _spare:
		(one["body"] as Spirit).visible = false


func tick(delta: float, now: float, view: Vector3) -> void:
	for one: Dictionary in _flying.duplicate():
		if not is_instance_valid(one["from"]):
			_rest(one)
			continue
		var left: float = delta
		while left > 0.0:
			var step: float = minf(left, STEP)
			left -= step
			_fly(one, step)
			(one["wake"] as RibbonStroke).add(one["at"] + Vector3(0, 0.4, 0), one["at"] - Vector3(0, 0.4, 0), now - left)
		_show(one, now, view)
	for one: Dictionary in _flying + _spare:
		(one["wake"] as RibbonStroke).tick(now)


func _show(one: Dictionary, now: float, view: Vector3) -> void:
	var body: Spirit = one["body"]
	var along: PackedFloat32Array = one["along"]
	var gone: float = 0.0
	if one["going"] >= 0.0:
		gone = clampf((one["going"] - LEAVE + FADE) / FADE, 0.0, 1.0)
	body.lie_along(one["way"], along)
	body.show_state(now, along[-1], gone)
	(one["wake"] as RibbonStroke).draw(view)
	# It sheds ink as it goes, and much more when it dissolves.
	while along[-1] - one["shed"] > 1.3:
		one["shed"] += 1.3
		Events.art_shown.emit(one["from"], "shed", one["at"], (one["speed"] as Vector3).normalized(), 0.5)
	if gone >= 1.0:
		var way: PackedVector3Array = one["way"]
		for i: int in 4:
			Events.art_shown.emit(one["from"], "shed", way[maxi(way.size() - 1 - i * 30, 0)], Vector3.UP, 1.0)
		_rest(one)


func _fly(one: Dictionary, delta: float) -> void:
	one["age"] += delta
	var from: Fighter = one["from"]
	var at: Vector3 = one["at"]
	var speed: Vector3 = one["speed"]
	var pace: float = one["shape"]["speed"]
	if one["age"] < TWINE:
		# Around each other, up and out of the staff.
		var share: float = one["age"] / TWINE
		var turn: float = one["turn"] + share * TAU * 1.35
		var middle: Vector3 = one["home"] + Vector3(0, 1.2 + 2.1 * share, 0) + one["ahead"] * (0.4 + 1.2 * share)
		var out: Vector3 = Vector3(cos(turn), 0, sin(turn)) * (0.5 + 1.5 * share)
		speed = speed.lerp((middle + out - at) / maxf(delta, 0.001), 1.0 - exp(-delta * 26.0)).limit_length(pace * 1.1)
		at += speed * delta
	elif one["going"] >= 0.0:
		# Nobody is left: up around the hero, and back into the air as ink.
		one["going"] += delta
		if one["going"] <= delta:
			one["turn"] = atan2(at.z - from.position.z, at.x - from.position.x)
			one["sense"] = -1.0 if speed.x * (at.z - from.position.z) > speed.z * (at.x - from.position.x) else 1.0
		var angle: float = one["turn"] + one["sense"] * (0.6 + one["going"] * 4.6)
		var high: float = 1.2 + 2.3 * one["going"]
		var spot: Vector3 = from.position + Vector3(cos(angle) * 2.5, high, sin(angle) * 2.5)
		speed = speed.lerp((spot - at) * 7.0, 1.0 - exp(-delta * 9.0)).limit_length(pace * 1.15)
		at += speed * delta
	else:
		var goal: Fighter = _goal(one)
		if goal == null:
			one["going"] = 0.0
		else:
			# The push that brings it there exactly in time, wherever it is heading now.
			one["left"] -= delta
			var time: float = maxf(one["left"], 0.05)
			var to: Vector3 = goal.position + Vector3(0, HEIGHT, 0)
			speed += ((to - at - speed * time) * 2.0 / (time * time)).limit_length(260.0) * delta
			at += speed * delta
			if one["left"] < -0.35:
				(one["prey"] as Array).pop_front()  # it got away
				one["goal"] = null
	at.y = maxf(at.y, 0.55)
	if not one["harmless"]:
		_touch(one, at, speed)
	else:
		_pass(one, at)
	one["speed"] = speed
	one["at"] = at
	var way: PackedVector3Array = one["way"]
	var along: PackedFloat32Array = one["along"]
	var far: float = way[-1].distance_to(at)
	if far > 0.05:
		way.append(at)
		along.append(along[-1] + far)
		one["way"] = way
		one["along"] = along


## Whom it hunts now, or null when it is done.
func _goal(one: Dictionary) -> Fighter:
	var prey: Array = one["prey"]
	while not prey.is_empty():
		var next: Variant = prey[0]
		if is_instance_valid(next) and (next as Fighter).alive() and not one["touched"].has(next):
			if one["goal"] != next:
				one["goal"] = next
				var gap: Vector3 = next.position + Vector3(0, HEIGHT, 0) - one["at"]
				var behind: float = 0.5 - 0.5 * gap.normalized().dot((one["speed"] as Vector3).normalized())
				# Turning round takes a while.
				one["left"] = maxf(gap.length() / float(one["shape"]["speed"]), 0.16) + 0.34 * behind
			return next
		prey.pop_front()
	return null


func _near(one: Dictionary, target: Fighter, at: Vector3) -> bool:
	var gap: Vector3 = target.position + Vector3(0, HEIGHT, 0) - at
	return absf(gap.y) < 1.5 and Vector2(gap.x, gap.z).length() < float(one["shape"]["radius"]) + Fighter.RADIUS


func _touch(one: Dictionary, at: Vector3, speed: Vector3) -> void:
	for target: Fighter in one["prey"].duplicate():
		if not is_instance_valid(target) or not target.alive() or one["touched"].has(target) or not _near(one, target, at):
			continue
		one["touched"][target] = true
		var away: Vector3 = Vector3(speed.x, 0, speed.z).normalized()
		HitResolver.land(one["from"], target, one["window"]["move"], away, true, one["id"], one["window"]["index"])


func _pass(one: Dictionary, at: Vector3) -> void:
	for target: Variant in one["prey"]:
		if is_instance_valid(target) and _near(one, target, at):
			one["touched"][target] = true
