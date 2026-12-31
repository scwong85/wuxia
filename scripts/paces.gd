class_name Paces
extends SetPiece
## A scrap of paper under a crooked tree: so many paces to the east, then so many towards the smoke. Only there is anything in the ground.
##   "read": where the scrap is   "east", "smoke": paces   "fire": where the smoke comes from   "text": what it says   "gives", "gear"

const PACE: float = 0.68  ## metres
const REACH: float = 2.4
const NEAR_ENOUGH: float = 1.5
const LEFT: float = 34.0  ## metres; further away one has given up counting
const PUFFS: int = 9

var stage: int = 0  ## 0 not read yet, 1 going east, 2 towards the smoke
var _smoke: MultiMeshInstance3D
var _time: float = 0.0
var _dug: int = 0


func turning() -> Vector3:
	return place([float(_about["read"][0]) * 1.0 + float(_about["east"]) * PACE * _side(), _about["read"][1]])


func goal() -> Vector3:
	var way: Vector3 = place(_about["fire"]) - turning()
	way.y = 0.0
	return turning() + way.normalized() * float(_about["smoke"]) * PACE


func tick(delta: float) -> void:
	_time += delta
	if place(_about["fire"]).distance_to(_game.hero.position) < 40.0:
		_blow(place(_about["fire"]))
	if stage == 0 or spent():
		return
	var at: Vector3 = _game.hero.position
	if stage == 1 and Vector2(at.x - turning().x, at.z - turning().z).length() < NEAR_ENOUGH:
		stage = 2
		_game.impact.sound.play("parry", -6.0)
		_game.hud.toast("Here. Now towards the smoke.", PaperTheme.INK, 6.0)
	elif at.distance_to(place(_about["read"])) > LEFT:
		stage = 0


func busy() -> bool:
	return stage > 0 and not spent() and not _game.in_fight()


func back() -> float:
	return 1.0


func status() -> String:
	var at: Vector3 = _game.hero.position
	if stage == 1:
		var from: Vector3 = place(_about["read"])
		return Words.say("Paces east of the pine: %d of %d") % [maxi(roundi((at.x - from.x) / PACE), 0), int(_about["east"])]
	return Words.say("Paces towards the smoke: %d of %d") % [roundi(Fighter.flat(at - turning()).length() / PACE), int(_about["smoke"])]


func at_hand() -> Dictionary:
	if spent() or _game.in_fight():
		return {}
	if stage == 0:
		return {"text": Words.say("Read the scrap"), "call": _read} if place(_about["read"]).distance_to(_game.hero.position) < REACH else {}
	return {"text": Words.say("Dig here"), "call": _dig}


func _read() -> void:
	_game.talk.say("", _about["text"], {}, func() -> void: stage = 1)


func _dig() -> void:
	_game.impact.sound.play("land", 0.0, 0.8)
	_game.hero.show_art("quake", _game.hero.position, _game.hero.facing(), 0.9)
	if stage == 2 and Fighter.flat(_game.hero.position - goal()).length() < NEAR_ENOUGH:
		_game.impact.sound.play("burst")
		_say("found", "", "The shovel hit wood. Somebody had buried it properly, with a flat stone on top, like a person who means to come back. There was a key in it as long as your hand, and a drawing: a pine tree, and behind it a stone with a ring.")
		finish(_about)
		return
	_dug += 1
	_game.hud.toast(["Roots.", "A very old onion.", "Dirt, and under it, dirt."][_dug % 3], PaperTheme.INK, 2.5)


func _blow(from: Vector3) -> void:
	if _smoke == null:
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 8
		ball.rings = 4
		var grey: StandardMaterial3D = StandardMaterial3D.new()
		grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		grey.vertex_color_use_as_albedo = true
		_smoke = MultiMeshInstance3D.new()
		_smoke.multimesh = MultiMesh.new()
		_smoke.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_smoke.multimesh.use_colors = true
		_smoke.multimesh.mesh = ball
		_smoke.multimesh.instance_count = PUFFS
		_smoke.material_override = grey
		_smoke.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
		_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_game.scenery.add_child(_smoke)
	for i: int in PUFFS:
		var share: float = fposmod(_time * 0.13 + float(i) / PUFFS, 1.0)
		var at: Vector3 = from + Vector3(sin(share * 5.0 + i) * 0.3 + share * 1.6, 0.5 + share * 6.5, 0)
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + share * 1.3)), at))
		_smoke.multimesh.set_instance_color(i, Color(0.36, 0.38, 0.42, 0.42 * (1.0 - share)))


func leave() -> void:
	if is_instance_valid(_smoke):
		_smoke.queue_free()
	_smoke = null
