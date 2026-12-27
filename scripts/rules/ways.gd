class_name Ways
## 变招: at each breakthrough a style lets the hero choose one of two ways, a 内功 at its second. A way changes one part of
## a style: "basic", "strong" (also after a dash), "answer" (after a perfect dash) or "ultimate".
## In data/styles/*.json: "ways": three pairs of {name, about, part, and what changes}. The numbers that change are in EFFECTS;
## the shape is changed by Build.tune, the rest by WayArt.

const NONE: int = -1
const INNER_TIER: int = 2  ## a 内功 has its one choice at this tier
const PARTS: PackedStringArray = ["basic", "strong", "answer", "ultimate"]
const EFFECTS: PackedStringArray = [
	"moves", "damage", "posture", "knock", "reach", "wide", "around", "degrees", "count", "pierce", "again", "splash", "same", "alone", "crowd", "low",
	"focus", "bleed", "chill", "pull", "hold", "ready", "linger",
]


## The part of a style that a move belongs to. An answer is told apart from the other strong attacks.
static func part(style: Dictionary, id: String) -> String:
	if not style.has("arts"):
		return ""
	for one: Dictionary in style["arts"]["strong"]["moves"]:
		if one["when"] == "counter" and id in one["moves"]:
			return "answer"
	return Kit.part(style, id)


## The pair at this breakthrough (0 to 2) of a style, or [].
static func pair(style: Dictionary, place: int) -> Array:
	var all: Array = style.get("ways", [])
	return all[place] if place < all.size() else []


## The ways that were chosen and are open at this tier.
static func chosen(style: Dictionary, picks: Array, tier: int) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for place: int in mini(picks.size(), tier):
		var both: Array = pair(style, place)
		if int(picks[place]) >= 0 and int(picks[place]) < both.size():
			made.append(both[int(picks[place])])
	return made


## What is changed about this move, or {}.
static func for_move(style: Dictionary, picks: Array, tier: int, id: String) -> Dictionary:
	var here: String = part(style, id)
	if here == "":
		return {}
	for way: Dictionary in chosen(style, picks, tier):
		if way["part"] == here and (not way.has("moves") or id.get_slice(".", 1) in way["moves"]):
			return way
	return {}


## The shape of a move after its way: wider, all around, more missiles.
static func shape(plain: Dictionary, way: Dictionary) -> Dictionary:
	var made: Dictionary = plain.duplicate()
	if way.get("around", false) and made["type"] in ["arc", "capsule", "line"]:
		made = {"type": "circle", "radius": float(plain.get("radius", plain.get("length", 2.5))) if plain["type"] == "arc" else float(plain["length"]) * 0.85, "ahead": 0.0}
	if way.has("degrees") and made["type"] == "arc":
		made["degrees"] = maxf(float(made["degrees"]), float(way["degrees"]))
	if way.has("wide"):
		var side: String = {"capsule": "radius", "line": "width"}.get(made["type"], "")
		if side != "":
			made[side] = float(made[side]) * float(way["wide"])
	if made["type"] in ["throw", "spirits"]:
		if way.has("count"):
			made["count"] = float(made["count"]) + float(way["count"])
			if made["type"] == "throw" and float(made["spread"]) < 20.0:
				made["spread"] = 20.0
		if way.get("pierce", false):
			made["pierce"] = true
	return made


## Three picks from a save or from a friend.
static func tidy(raw: Variant) -> Array[int]:
	var made: Array[int] = [NONE, NONE, NONE]
	if raw is Array:
		for i: int in mini(raw.size(), 3):
			if raw[i] is int or raw[i] is float and is_finite(raw[i]):
				made[i] = clampi(int(raw[i]), NONE, 1)
	return made
