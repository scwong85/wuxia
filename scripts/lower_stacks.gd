class_name LowerStacks
extends SetPiece
## What is under the book tower: three floors of shelves, and black water up to the seventh step. Nobody is here to fight. Each sluice lets out one
## floor, and the next one shows. At the bottom the shelves can be searched, and the third one that is searched has the block.
##   "gates": [[x, z, degrees], ...]   "levels": how high the water stands before each of them, and at last   "shelves": [[x, z], ...] to search
##   "mud": what comes of it   "ends"   "block": where the flag says it has been found

const FIRST: int = 340000
const REACH: float = 2.4
const SINKS: float = 0.5  ## metres a second
const DEEP: float = 0.45  ## one wades that far
const SEARCHES: int = 3

var stage: int = 0  ## how many sluices are open
var searched: int = 0
var level: float = INF
var _sheet: MeshInstance3D = null
var _boards: Array[Node3D] = []
var _tried: Array[int] = []
var _dry: Vector3 = Vector3.INF
var _told: float = 0.0
var _rush: float = 0.0


func tick(delta: float) -> void:
	_told = maxf(_told - delta, 0.0)
	if _sheet == null:
		_build()
	if _game.tide != _tide and _game.tide >= FIRST and _game.tide <= FIRST + gates() + SEARCHES:
		_follow(_game.tide)
	var goal: float = float(_about["levels"][stage])
	if level > goal:
		level = maxf(level - SINKS * delta, goal)
		_rush -= delta
		if _rush <= 0.0:
			_rush = 0.8
			_game.impact.sound.play("splash", -7.0, 0.6)
	_sheet.position.y = level
	_sheet.visible = level > -0.1
	for i: int in _boards.size():
		_boards[i].position.y = lerpf(_boards[i].position.y, _boards[i].get_meta("low") + (0.95 if stage > i else 0.0), minf(delta * 3.0, 1.0))
	_hold_back()


func gates() -> int:
	return _about["gates"].size()


## Nobody knows how deep it is, and nobody tries.
func _hold_back() -> void:
	var hero: Fighter = _game.hero
	if hero.leap != null:
		return
	if hero.position.y > level - DEEP:
		_dry = hero.position
		return
	hero.position = _dry if _dry != Vector3.INF else _game.start_place()
	hero.push = Vector3.ZERO
	if _told <= 0.0:
		_told = 4.0
		_game.hud.toast("Black water. There's no telling how deep it is.", PaperTheme.INK, 3.0)


func at_hand() -> Dictionary:
	if not _game.hero.alive() or _game.hero.leap != null:
		return {}
	if stage < gates():
		return {"text": Words.say("Open the sluice"), "call": _open} if level <= float(_about["levels"][stage]) + 0.01 and _gate(stage).distance_to(_game.hero.position) < REACH else {}
	if spent() or searched >= SEARCHES or _game.record.story.flags.has(str(_about["block"])):
		return {}
	var i: int = _shelf()
	return {} if i < 0 else {"text": Words.say("Search the shelf"), "call": _search.bind(i)}


func _gate(i: int) -> Vector3:
	return place([_about["gates"][i][0], _about["gates"][i][1]])


func _shelf() -> int:
	for i: int in _about["shelves"].size():
		if not _tried.has(i) and place(_about["shelves"][i]).distance_to(_game.hero.position) < REACH:
			return i
	return -1


func _open() -> void:
	_go_to(FIRST + stage + 1)


func _search(i: int) -> void:
	_tried.append(i)
	_game.hero.play("hold_low", 0.2)
	_go_to(FIRST + gates() + searched + 1)


func signs() -> Array[Dictionary]:
	if stage < gates():
		return [{"at": _gate(stage) + Vector3(0, 2.5, 0), "seal": "闸", "ink": PaperTheme.SEAL, "text": "Sluice"}] if level <= float(_about["levels"][stage]) + 0.01 else []
	var made: Array[Dictionary] = []
	if searched < SEARCHES and not _game.record.story.flags.has(str(_about["block"])):
		for i: int in _about["shelves"].size():
			if not _tried.has(i) and place(_about["shelves"][i]).distance_to(_game.hero.position) > REACH:
				made.append({"at": place(_about["shelves"][i]) + Vector3(0, 2.3, 0), "seal": "找", "ink": PaperTheme.INK, "text": "Search"})
	return made


func _follow(tide: int) -> void:
	super(tide)
	var now: int = tide - FIRST
	var opened: int = mini(now, gates())
	if opened > stage:
		stage = opened
		_game.impact.sound.play("body_heavy", 0.0, 0.5)
		_game.camera.kick(Vector3.DOWN, 0.5)
		_game._after_talk(_game.record.story.act(["flag:%s%d" % [_about["flag"], stage]], _game.record))
	var looked: int = maxi(now - gates(), 0)
	if looked > searched:
		searched = looked
		_game.impact.sound.play("splash", -5.0, 1.4)
		if searched < SEARCHES:
			_say("mud%d" % searched, "", _about["mud"][searched - 1])
		else:
			finish({"gives": _about["ends"]})


func _build() -> void:
	# whoever was down here already finds it as it was left
	for i: int in gates():
		if _game.record.story.flags.has("%s%d" % [_about["flag"], i + 1]):
			stage = i + 1
	level = float(_about["levels"][stage])
	_sheet = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Terrain.pair(_about["size"])
	_sheet.mesh = plane
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.055, 0.075, 0.10, 0.95)
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sheet.material_override = black
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_game.scenery.add_child(_sheet)
	_sheet.position = Vector3(middle().x, level, middle().y)
	for i: int in gates():
		var frame: Brushwork = Brushwork.new()
		for side: float in [-0.95, 0.8]:
			frame.box(Vector3(side, 0, -0.08), Vector3(side + 0.15, 2.1, 0.08), Brushwork.WOOD)
		frame.box(Vector3(-1.1, 2.0, -0.1), Vector3(1.1, 2.18, 0.1), Brushwork.WOOD)
		var stands: Node3D = CellarRoom.made_of(frame)
		var board: Brushwork = Brushwork.new()
		board.box(Vector3(-0.78, 0, -0.05), Vector3(0.78, 1.15, 0.05), Brushwork.PLANK)
		board.box(Vector3(-0.06, 1.15, -0.04), Vector3(0.06, 1.7, 0.04), Brushwork.WOOD)
		var slides: Node3D = CellarRoom.made_of(board)
		for one: Node3D in [stands, slides]:
			_game.scenery.add_child(one)
			one.position = _gate(i)
			one.rotation_degrees.y = float(_about["gates"][i][2])
		slides.set_meta("low", slides.position.y)
		slides.position.y += 0.95 if stage > i else 0.0
		_boards.append(slides)


func leave() -> void:
	_sheet = null
	_boards.clear()
