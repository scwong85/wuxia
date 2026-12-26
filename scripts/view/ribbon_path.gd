class_name RibbonPath
## Turns the path of a weapon into the two edges of a brush stroke. No nodes, so tests can check it.

const MIN_STEP: float = 0.02
const SMOOTHING: int = 3  ## passes that round off the corners between animation keys

var width: float = 0.6
var thrust: bool = false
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
	var line: PackedVector3Array = _smooth(tips)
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
		# Thin where the brush lands, full in the middle, pointed at the head.
		var t: float = along[i] / maxf(run, 0.001)
		var wide: float = width * (0.12 + 0.88 * smoothstep(0.0, 0.45, t)) * (1.0 - 0.8 * smoothstep(0.84, 1.0, t))
		var lift: float = 0.5 if thrust else 0.0
		outer[i] = line[i] + sides[i] * wide * lift
		inner[i] = line[i] - sides[i] * wide * (1.0 - lift)


static func _smooth(points: PackedVector3Array) -> PackedVector3Array:
	var now: PackedVector3Array = points.duplicate()
	for pass_number: int in SMOOTHING:
		var before: PackedVector3Array = now.duplicate()
		for i: int in range(1, points.size() - 1):
			now[i] = before[i] * 0.5 + (before[i - 1] + before[i + 1]) * 0.25
	return now
