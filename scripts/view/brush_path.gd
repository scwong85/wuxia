class_name BrushPath
## Ways that a stroke can take by itself, apart from the weapon: a line straight ahead, the front of a wave, a petal, a sign.
## A stroke names one in "path", with "size" in metres and, if it likes, "out" (how far ahead it begins), "high" and "turn" (degrees).
## Points are as the hero sees them: x to the right, y up, z ahead.

const NAMES: PackedStringArray = ["line", "low", "across", "fall", "rise", "fan", "ring", "petal", "hook", "front", "ebb", "curl", "star", "dot", "heng", "shu", "gou"]
## 永, whose eight strokes hold all that a brush can do. It lies on the ground as the player reads it, one unit high and wide.
const YONG: Array[Array] = [
	[Vector2(-0.06, 0.50), Vector2(0.02, 0.44), Vector2(0.08, 0.36)],
	[Vector2(-0.22, 0.24), Vector2(-0.08, 0.27), Vector2(0.04, 0.26)],
	[Vector2(0.04, 0.26), Vector2(0.05, 0.0), Vector2(0.04, -0.42)],
	[Vector2(0.04, -0.42), Vector2(-0.03, -0.42), Vector2(-0.12, -0.33)],
	[Vector2(-0.46, 0.06), Vector2(-0.30, 0.09), Vector2(-0.14, 0.08)],
	[Vector2(-0.14, 0.08), Vector2(-0.24, -0.14), Vector2(-0.48, -0.32)],
	[Vector2(0.40, 0.26), Vector2(0.28, 0.14), Vector2(0.10, 0.04)],
	[Vector2(0.06, 0.10), Vector2(0.22, -0.16), Vector2(0.50, -0.38)],
]


static func known(what: String) -> bool:
	return NAMES.has(what) or what.begins_with("yong") and int(what.substr(4)) in range(1, 9)


## True for a way that lies as the player sees it, whichever way the hero looks.
static func still(what: String) -> bool:
	return what.begins_with("yong")


static func at(what: String, t: float, size: float) -> Vector3:
	if still(what):
		var line: Array = YONG[int(what.substr(4)) - 1]
		var a: Vector2 = (line[0] as Vector2).lerp(line[1], t)
		var spot: Vector2 = a.lerp((line[1] as Vector2).lerp(line[2], t), t) * size
		return Vector3(spot.x, 0.12, -spot.y)
	match what:
		"line":
			return Vector3(0, 1.1, 0.4 + t * size)
		"low":
			return Vector3(0, 0.12, 0.4 + t * size)
		"across":
			return Vector3((t - 0.5) * size, 1.1, 0)
		"fall":
			return Vector3(0.12 * size * (1.0 - t) * (1.0 - t), lerpf(size, 0.1, t * t), 0)
		"rise":
			return Vector3(0.10 * size * t * t, lerpf(0.1, size, sqrt(t)), 0.2 * size * t)
		"fan":
			var open: float = deg_to_rad(lerpf(-75.0, 75.0, t))
			return Vector3(sin(open) * size, 1.0, cos(open) * size)
		"ring":
			return Vector3(sin(t * TAU) * size, 0.5, cos(t * TAU) * size)
		"petal":
			return Vector3(sin(t * TAU) * size * 0.24, 0.35 + 0.5 * sin(t * PI), 0.3 + size * sin(t * PI))
		"hook":
			var back: float = maxf(t - 0.7, 0.0) / 0.3
			return Vector3(sin(back * 3.6) * size * 0.16, 1.1 - 0.4 * back, size * minf(t / 0.7, 1.0) - (1.0 - cos(back * 3.6)) * size * 0.10)
		"front":
			var side: float = (t - 0.5) * 2.0
			return Vector3(side * size, 0.35 + 0.55 * cos(side * PI * 0.5), -0.22 * side * side * size)
		"ebb":
			return Vector3(sin(t * 5.0) * 0.35 * (1.0 - t), 0.25, 0.5 + size * (1.0 - t))
		"curl":
			return Vector3(sin(t * 12.0) * 0.16 * size, 1.0 + cos(t * 12.0) * 0.14 * size, 0.5 + size * t * 0.8)
		"star":
			return Vector3(0, 0.9, lerpf(-size, size, t))
		"dot":
			return Vector3(lerpf(-0.36, 0.28, t) * size, lerpf(1.15, 0.45, t), 1.7)
		"heng":
			return Vector3((t - 0.5) * size, 0.75 + 0.12 * t + 0.10 * sin(t * TAU), 1.7)
		"shu":
			return Vector3(0.04 * sin(t * 6.0), lerpf(0.7 + 0.5 * size, 0.1, t), 1.7)
		"gou":
			var up: float = maxf(t - 0.72, 0.0) / 0.28
			return Vector3(-0.34 * up * size, lerpf(0.7 + 0.45 * size, 0.15, minf(t / 0.72, 1.0)) + 0.35 * up * size, 1.7)
	return Vector3.ZERO
