class_name EagleNest
extends SetPiece
## An eagle with a weakness for what shines. It takes some silver and sits down on its rock with it; what lies in the nest is worth more.
##   "takes": silver   "nest": [x, z]   The chest of the piece is the nest.

const SEES: float = 15.0
const TURNS: float = 0.9

var took: bool = false
var _time: float = 0.0
var _bird: Node3D = null
var _wings: Array[Node3D] = []
var _dive: float = -1.0


func tick(delta: float) -> void:
	if _bird == null:
		if _near(place([0, 0]), 48.0):
			_build()
		return
	_time += delta
	var home: Vector3 = place(_about["nest"]) + Vector3(0, 7.5, 0)
	var round_it: Vector3 = home + Vector3(cos(_time * TURNS) * 9.0, sin(_time * 0.7) * 1.2, sin(_time * TURNS) * 6.0)
	var before: Vector3 = _bird.position
	if _dive >= 0.0:
		_dive += delta * 0.8
		var hero: Vector3 = _game.hero.position + Vector3(0, 1.6, 0)
		_bird.position = round_it.lerp(hero, smoothstep(0.0, 0.5, _dive)) if _dive < 0.5 else hero.lerp(home, smoothstep(0.5, 1.0, _dive))
		if _dive - delta * 0.8 < 0.5 and _dive >= 0.5:
			_steal()
		if _dive >= 1.0:
			_dive = -1.0
	else:
		_bird.position = round_it
	var way: Vector3 = _bird.position - before
	if way.length() > 0.001:
		_bird.rotation.y = atan2(way.x, way.z)
	for i: int in 2:
		_wings[i].rotation.z = (sin(_time * (9.0 if _dive >= 0.0 else 2.4)) * 0.35 + 0.1) * (1.0 if i == 0 else -1.0)
	if not took and not spent() and _dive < 0.0 and _game.record.silver > int(_about["takes"]) and not _game.in_fight() and _near(place([0, 0]), SEES):
		_dive = 0.0


func _steal() -> void:
	took = true
	_game.record.silver -= int(_about["takes"])
	_game.impact.sound.play("swing_blade", 0.0, 0.7)
	_game.hud.toast(Words.say("The eagle has %d of your silver.") % int(_about["takes"]), PaperTheme.SEAL, 5.0)


func signs() -> Array[Dictionary]:
	return []


func _build() -> void:
	_bird = Node3D.new()
	_game.scenery.add_child(_bird)
	var body: Brushwork = Brushwork.new()
	var dark: Color = Color("4c4034")
	body._cone(Vector3(0, 0, -0.55), 0.06, Vector3(0, 0.02, 0.1), 0.2, dark, 7)
	body._cone(Vector3(0, 0.02, 0.1), 0.2, Vector3(0, 0.1, 0.5), 0.1, dark, 7)
	body._cone(Vector3(0, 0.1, 0.5), 0.1, Vector3(0, 0.04, 0.72), 0.01, Color("d8a93c"), 5)
	_bird.add_child(CellarRoom.made_of(body))
	for side: float in [1.0, -1.0]:
		var wing: Brushwork = Brushwork.new()
		wing.box(Vector3(minf(0.0, side * 1.25), -0.02, -0.28), Vector3(maxf(0.0, side * 1.25), 0.03, 0.26), dark.lightened(0.08))
		var node: Node3D = CellarRoom.made_of(wing)
		_bird.add_child(node)
		_wings.append(node)


func leave() -> void:
	_bird = null
	_wings.clear()
