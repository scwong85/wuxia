class_name StoneCrack
extends SetPiece
## A crack in the rock with loose stones over it. While the wind blows it holds them up there; when it drops, they come down.
##   "size": [x, z] of the crack around the piece

const BLOWS: float = 3.4
const DROPS: float = 3.0
const WARNS: float = 0.75
const WIDE: float = 1.25
const HURTS: float = 0.08
const EVERY: float = 0.24

var struck: int = 0
var _time: float = 0.0
var _until: float = 0.0
var _stones: Array[Dictionary] = []  ## {at, left, node}
var _danger: Danger = null


func blows() -> bool:
	return fposmod(_time, BLOWS + DROPS) < BLOWS


func _inside(more: float = 0.0) -> bool:
	var off: Vector3 = _game.hero.position - place([0, 0])
	return absf(off.x) < float(_about["size"][0]) * 0.5 + more and absf(off.z) < float(_about["size"][1]) * 0.5 + more and absf(off.y) < 5.0


func tick(delta: float) -> void:
	if not _near(place([0, 0]), 34.0):
		return
	if _danger == null:
		_danger = Danger.new()
		_game.scenery.add_child(_danger)
	_time += delta
	if _inside(6.0):
		_say("near", "", _about["near"])
	_until -= delta
	if not blows() and _until <= 0.0:
		_until = EVERY
		var half: Vector2 = Terrain.pair(_about["size"]) * 0.5
		var at: Vector3 = place([randf_range(-half.x, half.x), randf_range(-half.y, half.y)])
		if _inside() and randf() < 0.35:
			at = _game.hero.position
		_drop(at)
	var shown: Array[Dictionary] = []
	for one: Dictionary in _stones.duplicate():
		one["left"] -= delta
		(one["node"] as Node3D).position.y = (one["at"] as Vector3).y + 0.3 + maxf(one["left"], 0.0) * 15.0
		(one["node"] as Node3D).rotate_x(delta * 5.0)
		if one["left"] > 0.0:
			shown.append({"at": one["at"], "wide": WIDE, "share": 1.0 - float(one["left"]) / WARNS})
			continue
		if _game.hero.alive() and _game.hero.position.distance_to(one["at"]) < WIDE:
			struck += 1
			strike_hero(Vector3.BACK, HURTS)
		_game.impact.sound.play("body_heavy", -7.0, 1.3)
		(one["node"] as Node3D).queue_free()
		_stones.erase(one)
	_danger.show_all(shown.slice(0, Danger.MOST))


func _drop(at: Vector3) -> void:
	var paint: Brushwork = Brushwork.new()
	paint._cone(Vector3(0, -0.28, 0), 0.24, Vector3(0, 0.28, 0), 0.3, Brushwork.STONE, 6)
	var node: Node3D = CellarRoom.made_of(paint)
	_game.scenery.add_child(node)
	node.position = at + Vector3(0, 12, 0)
	_stones.append({"at": at, "left": WARNS, "node": node})


func signs() -> Array[Dictionary]:
	if place([0, 0]).distance_to(_game.hero.position) > 17.0:
		return []
	return [{"at": place([0, float(_about["size"][1]) * 0.5]) + Vector3(0, 2.6, 0), "seal": "风" if blows() else "石", "ink": PaperTheme.INK if blows() else PaperTheme.SEAL, "text": "It's blowing: go" if blows() else "Wait"}]


func leave() -> void:
	_stones.clear()
	_danger = null
