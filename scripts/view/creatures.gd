class_name Creatures
extends Node3D
## Creatures of ink that only show the picture of an ultimate at the fourth mastery: "creature" in "paint". They hurt nobody;
## the dragons of 扫叶棍法 that do are in Spirits. Geese fly a wide loop round the hero in a V, the great fish leaps once
## out of the ground and dives again.

const KINDS: Dictionary[String, Dictionary] = {
	"Goose": {"count": 5, "seconds": 2.9, "size": 0.68, "flap": 0.75, "beat": 13.0},
	"Fish": {"count": 1, "seconds": 1.9, "size": 0.80, "flap": 0.28, "beat": 5.0},
}
const STEP: float = 0.25  ## metres between the points of a back

var _bodies: Dictionary[String, Array] = {}
var _flying: Array[Dictionary] = []  ## {from, kind, at, ahead, since, bodies}
var _impact: Impact


func _init(impact: Impact) -> void:
	_impact = impact


func launch(who: Fighter, kind: String, time: float) -> void:
	for one: Dictionary in _flying:
		if one["kind"] == kind:
			return  # one flock at a time, whoever calls it
	if kind == "Goose":
		_impact.sound.play("goose", -5.0)
	_flying.append({"from": who, "kind": kind, "at": who.position, "ahead": who.heading(), "since": time, "wet": 0, "bodies": _ready_made(kind, who.tint)})


func _ready_made(kind: String, tint: Color) -> Array:
	var about: Dictionary = KINDS[kind]
	if not _bodies.has(kind):
		_bodies[kind] = []
		for i: int in int(about["count"]):
			var body: Spirit = Spirit.new()
			add_child(body)
			_bodies[kind].append(body)
	for i: int in _bodies[kind].size():
		var body: Spirit = _bodies[kind][i]
		body.wear(kind, tint, i % 2 == 0)
		body.beat(about["flap"], float(about["beat"]) * (1.0 + 0.06 * i), about["size"])
	return _bodies[kind]


func tick(time: float) -> void:
	for j: int in range(_flying.size() - 1, -1, -1):
		var one: Dictionary = _flying[j]
		var about: Dictionary = KINDS[one["kind"]]
		var t: float = (time - float(one["since"])) / float(about["seconds"])
		if t >= 1.0 or t < 0.0 or not is_instance_valid(one["from"]):
			for body: Spirit in one["bodies"]:
				body.visible = false
			_flying.remove_at(j)
			continue
		if one["kind"] == "Fish":
			_splash(one, t, time)
		for i: int in one["bodies"].size():
			var body: Spirit = one["bodies"][i]
			body.visible = not (Settings.low_detail() and i > 2)
			body.lie_along(_back(one, i, t), _metres)
			body.show_state(time, 100.0, smoothstep(0.86, 1.0, t))


var _metres: PackedFloat32Array = []


## The points on which its nose has been, oldest first.
func _back(one: Dictionary, i: int, t: float) -> PackedVector3Array:
	var made: PackedVector3Array = []
	_metres.clear()
	var last: Vector3 = Vector3.INF
	var far: float = 0.0
	for k: int in 29:
		var spot: Vector3 = one["at"] + _way(one["kind"], i, t - (28 - k) * 0.012).rotated(Vector3.UP, atan2(one["ahead"].x, one["ahead"].z))
		if last != Vector3.INF:
			far += maxf(spot.distance_to(last), 0.001)
		made.append(spot)
		_metres.append(far)
		last = spot
	return made


## Where it is after this part of its flight; +z is ahead of the hero.
static func _way(kind: String, i: int, t: float) -> Vector3:
	if kind == "Fish":
		var a: float = lerpf(-0.12, 1.12, t)
		return Vector3(1.7 - 1.1 * sin(a * PI), 3.3 * sin(a * PI) - 0.9, lerpf(-4.0, 6.5, a))
	# Down out of the sky from behind, once round and through everybody, and away. The others keep behind and beside the first.
	var row: int = (i + 1) / 2
	var side: float = (1.0 if i % 2 == 1 else -1.0) * row * 0.95
	var turn: float = (t - row * 0.045) * TAU * 1.25 - PI * 0.9
	var wide: float = 4.0 + side
	return Vector3(cos(turn) * wide, 1.4 + 2.4 * pow(absf(t * 2.0 - 1.0), 2.4) + 0.12 * row, sin(turn) * wide + 1.2)


func _splash(one: Dictionary, t: float, time: float) -> void:
	for edge: Array in [[0, 0.16], [1, 0.80]]:
		if one["wet"] == edge[0] and t >= edge[1]:
			one["wet"] += 1
			var at: Vector3 = one["at"] + (_way("Fish", 0, edge[1]) * Vector3(1, 0, 1)).rotated(Vector3.UP, atan2(one["ahead"].x, one["ahead"].z))
			var who: Fighter = one["from"]
			_impact.marks.trace(InkMarks.Mark.SURF, at, one["ahead"], 2.2, time, who.tint, 1.8, 0.8)
			_impact.rain.fall(at, 1.1, 16, time, who.tint, 1.0, "spray")
			_impact.sound.play("splash", -4.0, 0.7)


func clear() -> void:
	for one: Dictionary in _flying:
		for body: Spirit in one["bodies"]:
			body.visible = false
	_flying.clear()
