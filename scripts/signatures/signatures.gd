class_name Signatures
## Finds the rule of a signature by its name.

const FILES: Dictionary[String, GDScript] = {
	"rain": preload("res://scripts/signatures/sword_signs.gd"), "cloud": preload("res://scripts/signatures/sword_signs.gd"),
	"stillness": preload("res://scripts/signatures/sword_signs.gd"), "script": preload("res://scripts/signatures/sword_signs.gd"),
	"unhanded": preload("res://scripts/signatures/sword_signs.gd"),
	"cut_off": preload("res://scripts/signatures/sabre_signs.gd"), "thin_ice": preload("res://scripts/signatures/sabre_signs.gd"),
	"wind": preload("res://scripts/signatures/sabre_signs.gd"), "tide": preload("res://scripts/signatures/sabre_signs.gd"),
	"stake": preload("res://scripts/signatures/sabre_signs.gd"),
	"quake": preload("res://scripts/signatures/fist_signs.gd"), "lift": preload("res://scripts/signatures/fist_signs.gd"),
	"wave": preload("res://scripts/signatures/fist_signs.gd"), "points": preload("res://scripts/signatures/fist_signs.gd"),
	"cups": preload("res://scripts/signatures/fist_signs.gd"),
	"row": preload("res://scripts/signatures/long_signs.gd"), "gate": preload("res://scripts/signatures/long_signs.gd"),
	"leaves": preload("res://scripts/signatures/long_signs.gd"), "falling": preload("res://scripts/signatures/long_signs.gd"),
	"banner": preload("res://scripts/signatures/long_signs.gd"),
	"back": preload("res://scripts/signatures/short_signs.gd"), "shadow": preload("res://scripts/signatures/short_signs.gd"),
	"fan": preload("res://scripts/signatures/short_signs.gd"), "beat": preload("res://scripts/signatures/short_signs.gd"),
	"hook": preload("res://scripts/signatures/short_signs.gd"),
	"catch": preload("res://scripts/signatures/hidden_signs.gd"), "ties": preload("res://scripts/signatures/hidden_signs.gd"),
	"far": preload("res://scripts/signatures/hidden_signs.gd"), "board": preload("res://scripts/signatures/hidden_signs.gd"),
	"mist": preload("res://scripts/signatures/hidden_signs.gd"),
}


static func make(rule: String) -> Signature:
	return FILES[rule].make(rule)
