class_name RibbonPath
## Turns the path of a weapon into the two edges of a brush stroke. No nodes, so tests can check it.

const MIN_STEP: float = 0.02
const SMOOTHING: int = 3  ## passes that round off the corners between animation keys
## How a style shapes its strokes: "beam" straight and of one width, "facets" with sharp corners, "ebb" wide first and thin at the end,
## "comet" thin first with a heavy head, "curl" now thick, now thin, "petal" with two points, "cloth" with a waving edge,
## "torn" with a ragged edge, "beads" a row of dots, "grow" wider with every metre.
const FORMS: PackedStringArray = ["", "beam", "facets", "ebb", "comet", "curl", "petal", "cloth", "torn", "beads", "grow"]
const FACETS: int = 4

var width: float = 0.6
var thrust: bool = false
var form: String = ""  ## the hand of the style, one of FORMS
var tips: PackedVector3Array = []
var grips: PackedVector3Array = []
var births: PackedFloat32Array = []
var outer: PackedVector3Array = []
var inner: PackedVector3Array = []
var along: PackedFloat32Array = []  ## metres from the tail


func clear() -> void:
	tips.clear()
	grips.clear()
	births.clear()


func add(tip: Vector3, grip: Vector3, time: float) -> bool:
	if not tips.is_empty() and tips[-1].distance_to(tip) < MIN_STEP:
		return false
	tips.append(tip)
	grips.append(grip)
	births.append(time)
	return true


## A cut spreads the stroke from the tip towards the grip. A thrust moves along the blade, which would leave
## nothing to see, so there the stroke lies across the path and faces the camera instead.
func build(view: Vector3) -> void:
	var count: int = tips.size()
	outer.resize(count)
	inner.resize(count)
	along.resize(count)
	var line: PackedVector3Array = _formed(tips)
	var sides: PackedVector3Array = []
	var run: float = 0.0
	for i: int in count:
		if i > 0:
			run += line[i].distance_to(line[i - 1])
		along[i] = run
		var going: Vector3 = (line[mini(i + 1, count - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = going.cross(view)
		if not thrust:
			side = line[i] - grips[i]
			side -= going * side.dot(going)
		sides.append(side.normalized())
	sides = _smooth(sides)
	for i: int in count:
		var t: float = along[i] / maxf(run, 0.001)
		var wide: float = width * _thick(t, along[i], i)
		var lift: float = 0.5 if thrust else 0.0
		outer[i] = line[i] + sides[i] * wide * lift
		inner[i] = line[i] - sides[i] * wide * (1.0 - lift)
		if form == "cloth":
			inner[i] += Vector3(0, sin(along[i] * 5.0 + births[i] * 9.0) * width * 0.22, 0)


func _formed(points: PackedVector3Array) -> PackedVector3Array:
	var count: int = points.size()
	if form == "facets" and count > FACETS + 1:
		var made: PackedVector3Array = points.duplicate()
		for i: int in count:
			var share: float = float(i) / (count - 1) * FACETS
			var from: int = roundi(floorf(share) / FACETS * (count - 1))
			var to: int = mini(roundi((floorf(share) + 1.0) / FACETS * (count - 1)), count - 1)
			made[i] = points[from].lerp(points[to], share - floorf(share))
		return made
	var line: PackedVector3Array = _smooth(points)
	if form == "beam" and count > 2:
		for i: int in count:
			line[i] = line[i].lerp(line[0].lerp(line[-1], float(i) / (count - 1)), 0.7)
	return line


## How wide the stroke is at this share of its length, from 0 to about 1.
func _thick(t: float, metres: float, i: int) -> float:
	match form:
		"beam":
			return 0.62
		"facets":
			return 0.75 * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.93, 1.0, t))
		"ebb":
			return 1.15 * smoothstep(0.0, 0.10, t) * pow(1.0 - t, 0.8)
		"comet":
			return (0.08 + 1.35 * t * t) * (1.0 - smoothstep(0.96, 1.0, t))
		"curl":
			return (0.18 + 0.95 * absf(sin(t * 7.5))) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.9, 1.0, t))
		"petal":
			return 1.25 * pow(maxf(sin(t * PI), 0.0), 0.8)
		"torn":
			return (0.95 + 0.4 * sin(i * 2.7) * sin(i * 1.3)) * smoothstep(0.0, 0.2, t) * (1.0 - 0.6 * smoothstep(0.9, 1.0, t))
		"beads":
			return 0.75 * smoothstep(0.25, 0.9, absf(sin(metres * 8.0)))
		"grow":
			return minf(0.35 + metres * 0.17, 2.0) * (1.0 - 0.8 * smoothstep(0.94, 1.0, t))
	# Thin where the brush lands, full in the middle, pointed at the head.
	return (0.12 + 0.88 * smoothstep(0.0, 0.45, t)) * (1.0 - 0.8 * smoothstep(0.84, 1.0, t))


static func _smooth(points: PackedVector3Array) -> PackedVector3Array:
	var now: PackedVector3Array = points.duplicate()
	for pass_number: int in SMOOTHING:
		var before: PackedVector3Array = now.duplicate()
		for i: int in range(1, points.size() - 1):
			now[i] = before[i] * 0.5 + (before[i - 1] + before[i + 1]) * 0.25
	return now
