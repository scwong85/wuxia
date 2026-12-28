class_name InnerArt
## The one special rule of a 内功. A rule may only act at five moments, so every 内功 fits every style:
## a form starts, a hit lands, a hit is taken, a dodge or parry works, and an enemy falls.
## The wandering 内功 leave the moves alone: they work on the hero and on the course of the fight, partly through Passives.
## It runs only in the game of the fighter who owns it; what it does to others travels as ordinary hits.

const RULES: Dictionary[String, GDScript] = {
	"ember_burst": preload("res://scripts/neigong/ember_burst.gd"),
	"frost_layers": preload("res://scripts/neigong/frost_layers.gd"),
	"mountain": preload("res://scripts/neigong/mountain.gd"),
	"afterimage": preload("res://scripts/neigong/afterimage.gd"),
	"void_pull": preload("res://scripts/neigong/void_pull.gd"),
	"long_breath": preload("res://scripts/neigong/long_breath.gd"),
	"keen_eye": preload("res://scripts/neigong/keen_eye.gd"),
	"returning_mirror": preload("res://scripts/neigong/returning_mirror.gd"),
	"slow_sickness": preload("res://scripts/neigong/slow_sickness.gd"),
	"drinking_edge": preload("res://scripts/neigong/drinking_edge.gd"),
}

var id: String
var who: Fighter
var rule: Dictionary  ## the numbers of this tier


static func of(fighter: Fighter) -> InnerArt:
	if fighter.build.inner == "":
		return null
	var made: InnerArt = RULES[StyleData.inner(fighter.build.inner)["rule"]].new()
	made.id = fighter.build.inner
	made.who = fighter
	made.rule = fighter.build.rule()
	return made


func form_started(_form: FormClock) -> void:
	pass


## A hit is about to land. `power` may still be changed.
func hit_landing(_target: Fighter, _move: Dictionary, _power: Power) -> void:
	pass


func hit_landed(_hit: Dictionary) -> void:
	pass


func hit_taken(_damage: float) -> void:
	pass


func turned_away(_what: String) -> void:
	pass


func killed(_target: Fighter) -> void:
	pass


## A posture has given way in the game that keeps the enemies, by a blow of this hero.
func broke(_target: Fighter) -> void:
	pass


## Leaves layers on this one with a light touch. Only 沉疴诀 has any.
func lay(_foe: Fighter, _way: Vector3, _strength: float, _layers: float) -> void:
	pass


## What it adds to the chance of 会心, and how strong such a blow is.
func keen() -> float:
	return 0.0


func keen_blow() -> float:
	return Passives.KEEN


## What it adds to the share of harm that strikes back.
func thorns() -> float:
	return 0.0


## True when it turns away, by itself, the blow that arrives now.
func turns() -> bool:
	return false


## True while small hits cannot interrupt the running form.
func steady() -> bool:
	return false


## True while not even heavy blows can.
func unshaken() -> bool:
	return false


## A last word about a hit of the rule itself.
func _season(_move: String, _target: Fighter, _power: Power) -> void:
	pass


## Lets its effect go at a place, whatever its rule waits for. Two feats of 内息 do this.
func release(_at: Vector3, _way: Vector3, _share: float) -> void:
	pass


## What the rule has saved up, 0 to 1, for the ring around its seal.
func stored() -> float:
	return 0.0


## Layers or the like, for the dots below its seal.
func marks() -> int:
	return 0


## It has done once more what its next 突破 asks for, see "deed" in data/neigong.json.
func did() -> void:
	Events.deed_done.emit(who, id)


## A few rules have something that happens a moment later.
func tick(_delta: float) -> void:
	pass


## How strong its effect is at this level.
func might() -> float:
	return float(rule.get("might", 1.0))


## A plain blow on everybody near, in the measure of a move. For rules without moves of their own.
func around(at: Vector3, reach: float, strength: float) -> void:
	for foe: Fighter in who.way_art.near(at, reach):
		who.way_art.touch(foe, foe.position - at, strength * who.build.power(who.style()["id"]).damage, 1.0)


## A hit of the rule itself, on everybody its shape touches.
func burst(move: String, at: Vector3, facing: Vector3, share: float, except: Fighter = null) -> void:
	var shape: Dictionary = (StyleData.find_move("%s.%s" % [id, move])["shape"] as Dictionary).duplicate()
	for size: String in ["radius", "length", "width"]:
		if shape.has(size):
			shape[size] = float(shape[size]) * float(rule.get("wide", 1.0))
	for foe: Fighter in who.foes.duplicate():
		if foe != except and foe.alive() and HitShapes.touches(shape, Fighter.flat(at), Fighter.flat(facing), Fighter.flat(foe.position), Fighter.RADIUS):
			var away: Vector3 = foe.position - at
			away.y = 0.0
			strike(move, foe, away.normalized() if away.length() > 0.05 else facing, share)


func strike(move: String, target: Fighter, direction: Vector3, share: float) -> void:
	var power: Power = who.build.power(who.style()["id"])
	power.damage *= share * might()
	power.posture *= share * might()
	power.inner = 1.0
	if who.feat_art != null:
		who.feat_art.season(power)
	_season(move, target, power)
	HitResolver.extra(who, target, "%s.%s" % [id, move], direction, power)
