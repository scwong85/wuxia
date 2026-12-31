class_name Crossing
extends SetPiece
## What Old Pole saw: by night, over a river that only covers their feet, men go by without a sound, their boots tied around their necks.
## The hero goes with them. Nobody can be fought here. Whoever strikes, leaps or dashes finds the river empty for a while.
##   "far": z of the bank over there   "lines": [[z, text], ...] by how far one has come   "ends": effects

const COUNT: int = 34
const PACE: float = 1.45
const ROOM: float = 1.5  ## metres that they leave around the hero
const EMPTY: float = 3.2
const AHEAD: float = 14.0
const BEHIND: float = 14.0
const WIDE: float = 9.0
const REACH: float = 2.6

var alone: float = 0.0  ## seconds that nobody is there
var _men: Array[Person] = []
var _sheet: MeshInstance3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _asked: bool = false
var _singer: int = 0
var _sheen: float = 1.0
var _ended: bool = false


func tick(delta: float) -> void:
	if _men.is_empty():
		_come()
	alone = maxf(alone - delta, 0.0)
	var hero: Vector3 = _game.hero.position
	if _game.hero.state != Fighter.Kind.FREE or _game.hero.leap != null:
		if alone <= 0.0:
			_game.impact.sound.play("dry", -8.0, 0.5)
		alone = EMPTY
	var far: float = place([0, float(_about["far"])]).z
	for i: int in _men.size():
		var one: Person = _men[i]
		one.visible = alone <= 0.0
		if not one.visible:
			continue
		var at: Vector3 = one.position
		if at.z < far:
			at.z += PACE * (0.92 + 0.16 * fposmod(i * 0.37, 1.0)) * delta
			var off: Vector2 = Vector2(at.x - hero.x, at.z - hero.z)
			if off.length() < ROOM:  # they go around you
				at.x += signf(off.x if off.x != 0.0 else 1.0) * delta * 1.6
			if i == _singer and hero.z > place([0, -24]).z and not _asked:  # he stays beside you
				var goal: Vector3 = hero + Vector3(1.7, 0, 0.4)
				at = at.move_toward(goal, delta * (6.0 if at.distance_to(goal) > 2.0 else 2.6))
		if at.z > hero.z + AHEAD or at.z < hero.z - BEHIND:
			at.z = hero.z - BEHIND + 1.0 + _rng.randf() * 4.0 if at.z > hero.z else hero.z + AHEAD - _rng.randf() * 3.0
			at.x = hero.x + _rng.randf_range(ROOM + 0.4, WIDE) * (1.0 if _rng.randf() < 0.5 else -1.0)
		at.x = clampf(at.x, -Fighter.land.half.x + 1.0, Fighter.land.half.x - 1.0)
		var near_bank: bool = at.z > far - 0.6
		if near_bank:
			at.z = minf(at.z, far + (i % 3) * 1.1)
			if one.player.assigned_animation != "sit_floor":
				one.live("sit_floor", 0.4)
		elif one.player.assigned_animation != "walk":
			one.live("walk", 0.2, 1.05)
		one.position = Vector3(at.x, 0.0, at.z)
		# As each goes past, he nods.
		var passes: bool = hero.z > place([0, 14]).z and at.distance_to(hero) < 4.0
		one.rotation.x = lerpf(one.rotation.x, 0.14 if passes and fposmod(_game.now * 0.0007 + i * 0.4, 1.0) < 0.3 else 0.0, delta * 5.0)
		if at.distance_to(hero) < 22.0:
			one.tick(delta)
	for line: Array in _about["lines"]:
		if hero.z > place([0, float(line[0])]).z and alone <= 0.0:
			_say("z%s" % line[0], "", line[1])
	if hero.z > far - 1.0 and not _ended:
		_ended = true
		_game._after_talk(_game.record.story.act(_about["ends"], _game.record))


func at_hand() -> Dictionary:
	if _asked or alone > 0.0 or _men.is_empty() or not _said.has("z%s" % _about["lines"][1][0]) or _men[_singer].position.distance_to(_game.hero.position) > REACH + 0.6:
		return {}
	return {"text": Words.say("“Do you know where it is we're going?”"), "call": func() -> void:
		_asked = true
		_game.hud.caption("", _about["asked"][0], true)
		_game.hud.caption("", _about["asked"][1])}


func _come() -> void:
	_rng.seed = 19
	_sheet = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	_sheet.mesh = plane
	_sheet.material_override = Ink.material("water")
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_game.scenery.add_child(_sheet)
	var far: float = float(_about["far"])
	var near: float = float(_about["near"])
	_sheet.position = place([0, (far + near) * 0.5 - 1.5]) + Vector3(0, 0.05, 0)
	_sheet.scale = Vector3(Fighter.land.half.x * 2.0 + 90.0, 1, far - near - 1.0)
	var hero: Vector3 = _game.hero.position
	for i: int in COUNT:
		var one: Person = Person.new("Hero")
		_game.scenery.add_child(one)
		var look: Dictionary = Appearance.stranger(300 + i * 3)
		look["outfit"] = 0  # four hundred shirts, all alike
		look["dye"] = 0
		one.dress(look, {}, [Color("#8d8a80"), Color("#77766f"), Color("#9a9488")][i % 3])
		one.scale = Vector3.ONE * (0.93 + 0.04 * (i % 4))
		one.position = Vector3(hero.x + _rng.randf_range(ROOM + 0.4, WIDE) * (1.0 if i % 2 == 0 else -1.0), 0, hero.z + _rng.randf_range(-BEHIND, AHEAD))
		one.live("walk", 0.0, 1.05)
		var boots: MeshInstance3D = _make_boots()
		one.add_child(boots)
		boots.position = Vector3(0, 1.22, 0.17)
		_men.append(one)


static func _make_boots() -> MeshInstance3D:
	var paint: Brushwork = Brushwork.new()
	for x: float in [-0.11, 0.11]:
		paint.box(Vector3(x - 0.012, 0.0, -0.06), Vector3(x + 0.012, 0.26, -0.04), Brushwork.RUSH, 0.3)
		paint.box(Vector3(x - 0.055, -0.22, -0.05), Vector3(x + 0.055, 0.0, 0.05), Brushwork.INK, 0.6)
		paint.box(Vector3(x - 0.055, -0.28, -0.05), Vector3(x + 0.055, -0.20, 0.15), Brushwork.INK, 0.6)
	return Carts._mesh_of(paint)


func busy() -> bool:
	return true


func back() -> float:
	return 2.0


func status() -> String:
	return Words.say("Walk with them") if alone <= 0.0 else Words.say("There is nobody here")


func leave() -> void:
	for one: Person in _men:
		one.queue_free()
	_men.clear()
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
