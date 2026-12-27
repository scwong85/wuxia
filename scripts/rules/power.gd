class_name Power
## What an attacker adds to a move: more damage, frost, a pull. It travels with every hit to the game that keeps the enemies.

enum Hold { NONE, FROST, THREAD, POINT, AIR }

var damage: float = 1.0
var posture: float = 1.0
var knock: float = 1.0
var chill: float = 0.0  ## layers of frost
var pull: float = 0.0  ## metres towards the attacker, instead of being knocked back
var hold: Hold = Hold.NONE  ## stops the target completely
var hold_ms: float = 0.0
var bleed: float = 0.0  ## health lost over the next seconds
var inner: float = 0.0  ## the share of its damage that is 内劲; the rest is 外功


## More damage of this kind: a 内功 adds only 内劲.
func add_inner(times: float) -> void:
	if times > 1.0:
		inner = (inner + times - 1.0) / times
	damage *= times


func pack() -> PackedFloat32Array:
	return [damage, posture, knock, chill, pull, hold, hold_ms, bleed, inner]


## Friends send this, so every number is kept within reason.
static func unpack(numbers: PackedFloat32Array) -> Power:
	var made: Power = Power.new()
	if numbers.size() != 9:
		return made
	made.damage = clampf(numbers[0], 0.0, 12.0)
	made.posture = clampf(numbers[1], 0.0, 12.0)
	made.knock = clampf(numbers[2], 0.0, 4.0)
	made.chill = clampf(numbers[3], 0.0, 3.0)
	made.pull = clampf(numbers[4], 0.0, 4.0)
	made.hold = clampi(int(numbers[5]), 0, Hold.AIR) as Hold
	made.hold_ms = clampf(numbers[6], 0.0, 4000.0)
	made.bleed = clampf(numbers[7], 0.0, 200.0)
	made.inner = clampf(numbers[8], 0.0, 1.0)
	return made
