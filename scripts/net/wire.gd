class_name Wire
## Every message between games and the types of its parts. Whatever does not fit is dropped.
##
## who      [about: name, look, direct]
## rtc late ping pong   looked after by Party
## move     [number, HERO floats]                            20 times a second, may get lost
## act      [what, move id, place, heading, weapon, dash]     a hero began something; for a leap the heading is where it ends
## art      [what, place, direction, size]                 a 内功 did something to be seen
## hit      [number, foe, life, move id, window, direction, power]   a claim: "I hit this one"; "parry:sword" for a parry
## result   [term, from, number, foe, life, what, health, posture]   the keeper's answer to a claim
## foe      [term, foe, life, move id, place, heading, dash]  an enemy began an attack
## place    [term, number, plan]                             the party goes somewhere new
## snap     [term, number, place, tide, FOE floats for each]      12 times a second, may get lost
## fallen   [term, number of the place, numbers]              who is dead in a zone, for those who were not near
## keep     [term]                                            "I keep the enemies now"
## attacks  [on]
## reset    [term]                                            everybody was down

const SHAPES: Dictionary[String, Array] = {
	"who": [TYPE_DICTIONARY], "rtc": [TYPE_INT, TYPE_STRING, TYPE_ARRAY], "late": [TYPE_INT, TYPE_INT, TYPE_ARRAY],
	"ping": [TYPE_INT], "pong": [TYPE_INT],
	"move": [TYPE_INT, TYPE_PACKED_FLOAT32_ARRAY],
	"act": [TYPE_STRING, TYPE_STRING, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_INT, TYPE_FLOAT],
	"art": [TYPE_STRING, TYPE_VECTOR2, TYPE_VECTOR2, TYPE_FLOAT],
	"hit": [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_STRING, TYPE_INT, TYPE_VECTOR2, TYPE_PACKED_FLOAT32_ARRAY],
	"result": [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_STRING, TYPE_FLOAT, TYPE_FLOAT],
	"foe": [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_STRING, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_FLOAT],
	"place": [TYPE_INT, TYPE_INT, TYPE_DICTIONARY],
	"snap": [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_PACKED_FLOAT32_ARRAY],
	"fallen": [TYPE_INT, TYPE_INT, TYPE_PACKED_INT32_ARRAY],
	"keep": [TYPE_INT], "attacks": [TYPE_BOOL], "reset": [TYPE_INT],
}
const LOSSY: PackedStringArray = ["move", "snap"]
const HERO: int = 12  ## x z, heading x z, pace x z, health, down, weapon, help, height, lean
const FOE: int = 15  ## number, x z, heading x z, pace x z, health, posture, state, life, frost, height, poison and how weak a layer makes


static func fits(message: Array) -> bool:
	if message.is_empty() or not message[0] is String or not SHAPES.has(message[0]):
		return false
	var shape: Array = SHAPES[message[0]]
	if message.size() != shape.size() + 1:
		return false
	for i: int in shape.size():
		var part: Variant = message[i + 1]
		if typeof(part) != shape[i]:
			return false
		if part is float and not is_finite(part) or part is Vector2 and not (part as Vector2).is_finite() or part is Vector3 and not (part as Vector3).is_finite():
			return false
		if part is PackedFloat32Array:
			for number: float in part:
				if not is_finite(number):
					return false
	return message[0] != "move" or message[2].size() == HERO


static func place(at: PackedFloat32Array, from: int) -> Vector3:
	return Vector3(at[from], 0.0, at[from + 1])
