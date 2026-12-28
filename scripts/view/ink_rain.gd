class_name InkRain
extends InkPool
## What falls through the air, all in one draw call. Every style has one thing of its own, "falls" in its data.
## Rain comes down in needles. Everything else is a picture in assets/textures/falls.png, painted by art/make_marks.py.

const MOST: int = 420
const FALL: float = 0.17
## number in the shader, seconds in the air, smallest, largest, how much of the colour turns to grey, whether it splashes
const KINDS: Dictionary[String, Array] = {
	"rain": [0, 0.17, 1.0, 2.6, 0.0, true], "leaves": [1, 0.95, 0.16, 0.42, 0.0, false], "scraps": [2, 1.1, 0.5, 1.0, 0.3, false],
	"spray": [3, 0.55, 0.14, 0.32, 0.0, true], "snow": [4, 0.8, 0.10, 0.24, 0.0, false], "rubble": [5, 0.55, 0.12, 0.32, 0.7, false],
	"dust": [6, 0.8, 0.5, 1.1, 0.6, false], "needles": [7, 0.8, 0.25, 0.48, 0.0, false], "glows": [8, 1.0, 0.2, 0.42, 0.0, false],
	"dots": [9, 0.35, 0.08, 0.22, 0.0, true], "ice": [10, 0.6, 0.18, 0.44, 0.0, false], "flecks": [11, 0.5, 0.12, 0.26, 0.0, false],
	"stones": [12, 0.5, 0.2, 0.46, 0.8, false], "wine": [13, 0.6, 0.12, 0.26, 0.0, true], "splinters": [14, 0.55, 0.22, 0.44, 0.6, false],
	"sparks": [15, 0.45, 0.35, 0.75, 0.0, false], "cloth": [16, 1.1, 0.3, 0.62, 0.0, false], "petals": [17, 1.1, 0.16, 0.32, 0.0, false],
	"feathers": [18, 1.2, 0.28, 0.5, 0.2, false], "grains": [19, 0.8, 0.3, 0.62, 0.3, false], "go": [20, 0.32, 0.17, 0.22, 0.0, false]}
const GREY: Color = Color(0.46, 0.41, 0.35)

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	super(QuadMesh.new(), MOST, "rain")
	Ink.material("rain").set_shader_parameter("sheet", preload("res://assets/textures/falls.png"))
	_rng.seed = 11


## Returns where some of them land, for the splashes.
func fall(at: Vector3, radius: float, count: int, time: float, tint: Color, strength: float, kind: String = "rain") -> PackedVector3Array:
	var landed: PackedVector3Array = []
	var about: Array = KINDS[kind]
	var air: float = about[1]
	var colour: Color = Color(tint.lerp(GREY, float(about[4])), strength)
	for i: int in count:
		var spot: Vector3 = at + Vector3(sqrt(_rng.randf()) * radius, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
		var number: float = float(about[0]) + (float(i % 2) if kind == "go" else 0.0) + _rng.randf() * 0.98
		put(Transform3D(Basis.IDENTITY, spot), Color(time + _rng.randf() * (0.16 if kind == "rain" else air * 0.4) - air * (0.5 if kind == "rain" else 0.12),
				air * (1.0 if kind == "rain" else _rng.randf_range(0.8, 1.2)), _rng.randf_range(about[2], about[3]), number), colour)
		if i % 7 == 0 and about[5]:
			landed.append(spot)
	return landed
