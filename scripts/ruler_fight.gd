class_name RulerFight
extends SetPiece
## The man with the ruler, on the ridge of the great hall. He measures first: a straight red line lies on the tiles, and a moment later he cuts along
## it. Whoever stands on it loses a move, and the button for it is a blank piece of paper. Never the plain attack, never the dash. When
## he has cut past everybody twice, the gold edge of what he took sticks out of his sleeve: whoever strikes him then has it all back,
## and he stands open. A lost move also comes back by itself, after a while.
##   "roof": [half x, half z] of the roof that he stays on   "banner": [x, z] for his first cut   "ends"   "say"

const FIRST: int = 330000
const STAGES: int = 3
const TURNS: int = 512
enum Now { PLAIN, MEASURES, CUTS, GOLD, OPEN, OVER }

const MEASURES_FOR: float = 1.3
const REST: PackedFloat32Array = [3.4, 3.1, 2.8]
const GOLD_FOR: float = 4.5
const OPEN_FOR: float = 5.5
const MISSES: int = 2
const BACK_AFTER: float = 25.0
const WIDE: float = 0.95
const HALF: float = 13.0
const STEPS: int = 14
const DULL: float = 0.26
const OPENED: float = 1.5
const HURTS: float = 0.06
const REACH: float = 3.6
const STAYS: float = 24.0
const MOVES: PackedStringArray = ["strong", "ultimate", "swap"]
const RED: Color = Color(0.80, 0.12, 0.10)

var stage: int = 0
var now: Now = Now.PLAIN
var turn: int = 0
var misses: int = 0
var taken: int = 0  ## how many moves this hero has lost in the whole fight
var over: bool = false
var _since: float = 0.0
var _lines: Array[Dictionary] = []  ## {at: Vector2, way: Vector2}
var _left: Dictionary[String, float] = {}  ## seconds until each comes back by itself
var _paint: MultiMeshInstance3D = null
var _gold: LeadMark = null
var _banner: Array[Node3D] = []
var _leaf: Node3D = null


func on() -> bool:
	return not over and not spent() and Story.all_hold(_about.get("if", []), _game.record)


func man() -> Foe:
	return band().foes[0] if band().here and not band().foes.is_empty() else null


func busy() -> bool:
	return on() and fights()


func back() -> float:
	return 4.0


func status() -> String:
	if not busy():
		return ""
	match now:
		Now.GOLD:
			return Words.say("The gold edge in his sleeve! Strike him now!")
		Now.OPEN:
			return Words.say("He stands open!")
		Now.MEASURES:
			return Words.say("He measures. Off the red line!")
	return Words.say("Cut past you: %d of %d") % [misses, MISSES]


func trick() -> String:
	return "Keep off the red line. When he has missed twice there's gold in his sleeve: strike him then, and you have back what he cut."


func signs() -> Array[Dictionary]:
	if now == Now.GOLD and busy() and man() != null:
		return [LeadMark.sign_over(man().position + Vector3(0, 2.8, 0), "袖", "His sleeve! Now!")]
	return []


func tick(delta: float) -> void:
	band().absent = not on()
	if not on():
		return
	_game.hero.light_feet = true
	if _paint == null:
		_build()
	if not band().here:
		if _near(place([0, 0]), 30.0):
			var foe: Foe = band().gather()
			if foe != null:
				foe.appearance = foe.appearance.merged({"outfit": 0, "dye": -1}, true)  # the gray of chapter two, see RoofChase
				_game.add_foe(foe)
		return
	if not _game.record.story.flags.has(str(_about["met"])):
		_game._after_talk(_game.record.story.act(["flag:" + str(_about["met"]), "scene:" + str(_about["met"])], _game.record))
		return
	var he: Foe = man()
	if he == null:
		return
	if not fights():
		if he.alive():
			if _tide >= FIRST:
				_begin_anew()
			if _game.hero.alive() and _near(he.position, 13.0):
				band().alarm = 5.0
				band().notice()
		return
	if _heroes().any(func(one: Fighter) -> bool: return one.alive() and one.position.distance_to(place([0, 0])) < STAYS):
		band().alarm = 1.0  # the whole roof is his: whoever keeps off his lines at the far end is still in the fight
	_since += delta
	_give_back_in_time(delta)
	if _game.tide != _tide and _game.tide >= FIRST and _game.tide < FIRST + 8 * TURNS * 5:
		_follow(_game.tide)
	if _tide < FIRST and _game.shared.keeps():
		_game.hud.announce("The man with the ruler", "He measures, and then he cuts. Keep off the red line.")
		_go_to(_code(0, 0, Now.PLAIN))
	he.sung = true
	he.keeps = 1.0 - float(stage + 1) / STAGES
	he.dull = OPENED if now == Now.OPEN else DULL
	he.hushed = now in [Now.MEASURES, Now.GOLD] or turn == 0
	var roof: Vector2 = Terrain.pair(_about["roof"])
	he.ground = Rect2(Fighter.flat(he.position) - Vector2(0.05, 0.05), Vector2(0.1, 0.1)) if now == Now.MEASURES else Rect2(middle() - roof, roof * 2.0)
	if now == Now.OPEN and he.alive() and not he.worn and he.state != Fighter.Kind.BROKEN and _since < OPEN_FOR - 1.0:
		he.break_open()
	if fallen() > 0:
		_say("plain", "", trick())
	_show(he)
	if _game.shared.keeps():
		_lead(he)


func _code(at_stage: int, at_turn: int, what: Now) -> int:
	return FIRST + (at_stage * TURNS + at_turn % TURNS) * 8 + what


func _lead(he: Foe) -> void:
	if not he.alive():
		_go_to(_code(stage, turn, Now.OVER))
		return
	if he.worn:
		he.worn = false
		if stage < STAGES - 1:
			he._since_broken = INF
			_go_to(_code(stage + 1, turn, Now.PLAIN))
			return
	match now:
		Now.PLAIN:
			if _since > (2.2 if turn == 0 else REST[stage]) and he.leap == null and he.state == Fighter.Kind.FREE:
				_go_to(_code(stage, turn + 1, Now.MEASURES))
		Now.MEASURES:
			if _since > MEASURES_FOR:
				if not _heroes().any(func(one: Fighter) -> bool: return _on_line(one.position)):
					misses += 1
				_go_to(_code(stage, turn, Now.CUTS))
		Now.CUTS:
			if _since > 0.45:
				var shows: bool = misses >= MISSES
				_go_to(_code(stage, turn, Now.GOLD if shows else Now.PLAIN))
		Now.GOLD:
			if _since > GOLD_FOR:
				misses = 1
				_go_to(_code(stage, turn, Now.PLAIN))
		Now.OPEN:
			if _since > OPEN_FOR:
				_go_to(_code(stage, turn, Now.PLAIN))


func did(what: String) -> void:
	if busy() and now == Now.GOLD and what in ["strike", "strong", "ultimate", "chain"] and man().position.distance_to(_game.hero.position) < REACH:
		_go_to(_code(stage, turn, Now.OPEN))


func _follow(tide: int) -> void:
	super(tide)
	if tide < FIRST:
		return
	var code: int = tide - FIRST
	var next: Now = (code % 8) as Now
	var at_stage: int = code / 8 / TURNS
	turn = code / 8 % TURNS
	var he: Foe = man()
	if at_stage != stage:
		stage = at_stage
		_say("stage%d" % stage, _about["who"] if stage == 2 else "ruler", _about["say"]["stage%d" % stage])
		_game.hud.announce(["", "He measures twice", "He measures three times"][stage], "There's always a place between the lines.")
	now = next
	_since = 0.0
	match now:
		Now.MEASURES:
			_measure(he)
			_game.impact.sound.play("contact_iron", -2.0, 1.5)
			_say("line", "", _about["say"]["line"])
		Now.CUTS:
			_cut()
		Now.GOLD:
			_say("gold", "", _about["say"]["gold"])
			_game.impact.sound.play("parry", 0.0, 1.3)
		Now.OPEN:
			misses = 0
			_give_all_back()
			_game.impact.sound.play("finisher")
			_game.camera.kick(Vector3.DOWN, 0.8)
			if taken > 0:
				_say("back", "", _about["say"]["back"])
			_game.hud.announce("He stands open", "Everything that he cut is yours again. Strike!")
		Now.OVER:
			_end()


func looks_at(scene: String) -> Vector3:
	return man().position if man() != null and scene in _about["scenes"] else Vector3.INF


# --- The lines

## His first one goes through the banner. Later ones go through the nearest hero, and then there are two, and three.
func _measure(he: Foe) -> void:
	_lines.clear()
	var from: Vector2 = Fighter.flat(he.position)
	var goal: Vector2 = Fighter.flat(place(_about["banner"]))
	if turn > 1:
		var near: Fighter = null
		for one: Fighter in _heroes():
			if near == null or one.position.distance_to(he.position) < near.position.distance_to(he.position):
				near = one
		goal = Fighter.flat(near.position) if near != null else from + Vector2(0, 1)
	var way: Vector2 = (goal - from).normalized() if goal.distance_to(from) > 0.3 else Vector2(0, 1)
	he.face(Vector3(way.x, 0, way.y))
	_lines.append({"at": goal, "way": way})
	if turn <= 1:  # nobody is meant to stand on the first one
		for other: Vector2 in [Vector2(0, 1), Vector2(1, 0)]:
			_lines[0]["way"] = other
			if not _heroes().any(func(one: Fighter) -> bool: return _on_line(one.position)):
				break
	if stage == 1:
		_lines.append({"at": goal, "way": way.orthogonal()})
	elif stage == 2:
		_lines.append({"at": goal + way.orthogonal() * 3.6, "way": way})
		_lines.append({"at": goal - way.orthogonal() * 3.6, "way": way})


func _on_line(at: Vector3) -> bool:
	var p: Vector2 = Fighter.flat(at)
	return _lines.any(func(one: Dictionary) -> bool: return absf((p - (one["at"] as Vector2)).dot((one["way"] as Vector2).orthogonal())) < WIDE and absf((p - (one["at"] as Vector2)).dot(one["way"])) < HALF)


func _cut() -> void:
	_game.impact.sound.play("swing_blade_heavy", 2.0, 1.4)
	if turn == 1 and _banner.size() == 2:
		var half: Node3D = _banner[1]
		half.create_tween().tween_property(half, "position", half.position + Vector3(0.6, -1.9, 0.8), 0.7).set_ease(Tween.EASE_IN)
		half.create_tween().tween_property(half, "rotation:x", 1.4, 0.7)
		_game.impact.sound.play("shatter", -3.0, 1.3)
	var hero: Fighter = _game.hero
	if not hero.alive() or hero.leap != null or hero.state == Fighter.Kind.DODGE or not _on_line(hero.position):
		return
	strike_hero((hero.position - man().position).normalized(), HURTS)
	for one: String in MOVES:
		if not hero.cut.has(one) and (one != "swap" or hero.styles.size() > 1):
			hero.cut.append(one)
			_left[one] = BACK_AFTER
			taken += 1
			_game.hud.toast(Words.say("He cut it out of you: %s") % Words.say({"strong": "the strong attack", "ultimate": "the ultimate", "swap": "the other weapon"}[one]), PaperTheme.SEAL, 5.0)
			break
	_say("cut", "", _about["say"]["cut"])


func _give_back_in_time(delta: float) -> void:
	for one: String in _left.keys():
		_left[one] -= delta
		if _left[one] <= 0.0:
			_left.erase(one)
			_game.hero.cut.remove_at(_game.hero.cut.find(one))


func _give_all_back() -> void:
	_left.clear()
	_game.hero.cut.clear()


func _begin_anew() -> void:
	stage = 0
	turn = 0
	misses = 0
	now = Now.PLAIN
	_since = 0.0
	_lines.clear()
	_said.clear()
	_give_all_back()
	if _game.shared.keeps():
		_go_to(1)
	else:
		_tide = 0
	var he: Foe = man()
	if he != null:
		he.keeps = 0.0
		he.worn = false
		he.health = he.most_health
		_show(he)


func _end() -> void:
	if over:
		return
	over = true
	_give_all_back()
	_clear()
	finish({"gives": _about["ends"]})


# --- How it looks

func _build() -> void:
	_paint = MultiMeshInstance3D.new()
	var flat: BoxMesh = BoxMesh.new()
	var ink: StandardMaterial3D = StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.material = ink
	_paint.multimesh = MultiMesh.new()
	_paint.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_paint.multimesh.use_colors = true
	_paint.multimesh.mesh = flat
	_paint.multimesh.instance_count = STAGES * STEPS * 2
	_paint.multimesh.visible_instance_count = 0
	_paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
	_game.scenery.add_child(_paint)
	for i: int in 2:
		var cloth: Brushwork = Brushwork.new()
		if i == 0:
			cloth._cone(Vector3.ZERO, 0.08, Vector3(0, 4.2, 0), 0.06, Brushwork.WOOD, 6)
			cloth.box(Vector3(0.05, 2.7, -0.02), Vector3(1.25, 4.0, 0.02), Color("5f8f7a"), 0.3)
		else:
			cloth.box(Vector3(0.05, 1.2, -0.02), Vector3(1.25, 2.68, 0.02), Color("5f8f7a"), 0.3)
		var node: Node3D = CellarRoom.made_of(cloth)
		_game.scenery.add_child(node)
		node.position = _top(Fighter.flat(place(_about["banner"])))
		_banner.append(node)


func _top(p: Vector2) -> Vector3:
	return Vector3(p.x, Fighter.land.surface(p, 30.0), p.y)


func _show(he: Foe) -> void:
	var shown: int = 0
	if now in [Now.MEASURES, Now.CUTS]:
		var share: float = clampf(_since / MEASURES_FOR, 0.0, 1.0) if now == Now.MEASURES else 1.0
		for one: Dictionary in _lines:
			for i: int in STEPS:
				var along: float = lerpf(-HALF, HALF, (i + 0.5) / STEPS)
				var p: Vector2 = (one["at"] as Vector2) + (one["way"] as Vector2) * along
				var at: Vector3 = _top(p)
				if at.y < place([0, 0]).y - 6.0 or at.y < 2.0:
					continue
				var step: float = HALF / STEPS
				var a: Vector3 = _top(p - (one["way"] as Vector2) * step)
				var b: Vector3 = _top(p + (one["way"] as Vector2) * step)
				if absf(a.y - b.y) > 2.0:
					a.y = at.y
					b.y = at.y
				var basis: Basis = Basis.looking_at((b - a).normalized(), Vector3.UP)
				for j: int in 2:
					var wide: float = WIDE * 2.0 if j == 0 else (0.16 if now == Now.MEASURES else 0.5)
					_paint.multimesh.set_instance_transform(shown, Transform3D(basis.scaled_local(Vector3(wide, 0.02, step * 2.05)), (a + b) * 0.5 + Vector3(0, 0.07 + 0.03 * j, 0)))
					_paint.multimesh.set_instance_color(shown, Color(RED, 0.14 + 0.22 * share) if j == 0 else Color(RED if now == Now.MEASURES else Color(1, 0.95, 0.9), 0.95))
					shown += 1
	_paint.multimesh.visible_instance_count = shown
	if now == Now.GOLD and _gold == null:
		_gold = LeadMark.over(_game, he)
		var paper: Brushwork = Brushwork.new()
		paper.box(Vector3(-0.28, 0.9, 0.42), Vector3(0.1, 1.35, 0.46), SignGauge.GOLD, 0.1)
		_leaf = CellarRoom.made_of(paper)
		he.add_child(_leaf)
	elif now != Now.GOLD and _gold != null:
		_gold.away()
		_gold = null
		_leaf.queue_free()
		_leaf = null


func _clear() -> void:
	if _paint != null:
		_paint.multimesh.visible_instance_count = 0
	if _gold != null:
		_gold.away()
		_gold = null
	if is_instance_valid(_leaf):
		_leaf.queue_free()
	_leaf = null


func leave() -> void:
	_give_all_back()
	_game.hero.light_feet = false
	_clear()
	_paint = null
	_banner.clear()
