class_name RiverBreath
extends SetPiece
## The night at the bed of Old Pole. The river comes in and goes out, and whoever sits there breathes with it: the attack button is held while
## it comes in, and let go while it goes out. The old man follows, and between breaths he tells what he has never told.
## Nothing can be lost here: whoever hurries only has to breathe longer.
##   "seat": where the hero sits   "lines": what he says before the crossing, "after": what he says when it is over   "ends": effects

const HALF: float = 3.1  ## seconds in, and as many out
const SLOW: float = 0.4  ## of that may pass at each turn before it counts
const WELL: float = 0.62  ## share of the rest that has to fit
const EVERY: int = 2  ## breaths in time between two things that he says
const REACH: float = 2.6

var sitting: bool = false
var good: int = 0  ## halves that were in time
var _time: float = 0.0
var _fits: float = 0.0
var _counted: float = 0.0
var _half: int = -1
var _wrong: int = 0
var _circle: Breath
var _old: Person
var _bed: MeshInstance3D
var _me: Person  ## the hero, on a stool
var _told: int = 0
var _over: bool = false


## Both of them: the river, and the one who breathes.
class Breath:
	extends Control

	var river: float = 0.0
	var own: float = 0.0
	var fits: bool = true
	var rises: bool = true

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var at: Vector2 = size * Vector2(0.66, 0.34)
		draw_circle(at, 104.0, Color(PaperTheme.PAPER, 0.72), true, -1.0, true)
		draw_circle(at, lerpf(26.0, 92.0, own), Color(0.42, 0.58, 0.62, 0.55 if fits else 0.25), true, -1.0, true)
		draw_arc(at, lerpf(26.0, 92.0, river), 0.0, TAU, 72, PaperTheme.INK, 5.0, true)
		draw_arc(at, 100.0, 0.0, TAU, 72, Color(PaperTheme.INK, 0.25), 2.0, true)


func on() -> bool:
	return not spent() and Story.all_hold(_about["if"], _game.record)


## What he tells now: before the crossing, or after it.
func _lines() -> Array:
	return _about["after"] if crossed() else _about["lines"]


func crossed() -> bool:
	return _game.record.story.flags.has("crossed")


## 0 to 1: how far the river is in.
func river() -> float:
	return 0.5 - 0.5 * cos(PI * _time / HALF)


func rises() -> bool:
	return floori(_time / HALF) % 2 == 0


func tick(delta: float) -> void:
	if _old == null:
		_lay_him_down()
	_old.rotation.x = -PI * 0.5
	_old.tick(delta * 0.4)
	_bed.scale.y = 1.0 + 0.05 * (river() if sitting else 0.5 + 0.5 * sin(_game.now * 0.0009))
	if not on():
		if sitting:
			_rise()
		return
	if crossed() and not sitting and not _over:  # straight back from the river
		_sit()
	if not sitting:
		return
	_game.hero.position = place(_about["seat"])
	_game.hero.push = Vector3.ZERO
	_me.tick(delta)
	if _game.rests():
		return
	_time += delta
	var holds: bool = Settings.light_held()
	var now: int = floori(_time / HALF)
	if now != _half:
		if _half >= 0:
			_count()
			if not sitting:
				return
		_half = now
		_fits = 0.0
		_counted = 0.0
		if rises():
			_game.impact.sound.play("splash", -16.0, 0.35)
	var fits: bool = holds == rises()
	if fposmod(_time, HALF) > SLOW:
		_counted += delta
		_fits += delta if fits else 0.0
	_circle.river = river()
	_circle.own = move_toward(_circle.own, 1.0 if holds else 0.0, delta / HALF * 1.12)
	_circle.fits = fits


func _count() -> void:
	if _counted > 0.0 and _fits / _counted >= WELL:
		good += 1
		_wrong = 0
		if good % EVERY == 0:
			_tell()
	else:
		_wrong += 1
		if _wrong % 4 == 3:
			_game.hud.caption(World.person("pole")["name"], "You can't hurry her.", true)


func _tell() -> void:
	if _told < _lines().size():
		var line: Array = _lines()[_told]
		_game.hud.caption(World.person(line[0])["name"] if line[0] != "" else "", line[1], true)
		_told += 1
	elif good >= _lines().size() * EVERY + EVERY:
		_over = true
		_rise()
		if crossed():
			_game.hero.health = _game.hero.most_health
			finish({"gives": _about["ends"]})
		else:
			_game._after_talk(_game.record.story.act(["go:" + str(_about["to"])], _game.record))


func at_hand() -> Dictionary:
	if sitting or not on() or _over or place(_about["seat"]).distance_to(_game.hero.position) > REACH:
		return {}
	return {"text": Words.say("Sit down beside Old Pole"), "call": _sit}


func _sit() -> void:
	sitting = true
	_time = 0.0
	good = 0
	_told = 0
	_half = -1
	_game.hero.position = place(_about["seat"])
	_game.hero.turn_to(_old.position - _game.hero.position)
	_me = Person.new("Hero")
	_game.scenery.add_child(_me)
	_me.dress(_game.hero.appearance, _game.hero.shown, _game.hero.tint)
	_me.position = place(_about["seat"])
	_me.rotation.y = atan2(_old.position.x - _me.position.x, 0.4 - (_me.position.z - _old.position.z + 0.95))
	_me.live("sit")
	_game.hero.visible = false
	_circle = Breath.new()
	_game.hud.add_child(_circle)
	_game.hud.move_child(_circle, 0)
	if not crossed():
		_say("sit", "", "In when she comes up. Out when she goes down. Hold the attack button while the river comes in, and let go while it goes out.")


func _rise() -> void:
	sitting = false
	if _me != null:
		_me.queue_free()
		_me = null
		_game.hero.visible = true
	if _circle != null:
		_circle.queue_free()
		_circle = null


func keeps_still() -> bool:
	return sitting


func busy() -> bool:
	return sitting


func back() -> float:
	return -1.5


func status() -> String:
	return Words.say("Breathe in: hold") if rises() else Words.say("Breathe out: let go")


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if on() and not sitting and not _over:
		made.append(LeadMark.sign_over(place(_about["seat"]) + Vector3(0, 1.9, 0), "坐", "Sit down beside Old Pole"))
	return made


## A long bundle of sticks under a blanket, and on top of it two hands.
func _lay_him_down() -> void:
	var middle_of: Vector3 = place([0, 0])
	middle_of.y = 0.62
	_old = Person.new("Hero")
	_game.scenery.add_child(_old)
	var look: Dictionary = Appearance.stranger(88)
	look["hair_colour"] = 3
	_old.dress(look, {}, Color("#8d8a80"))
	_old.position = middle_of + Vector3(0, 0.08, 0.95)
	_old.scale.z = 0.55  # there is not much left of him
	_old.play("idle", 0.0, 0.5)
	var paint: Brushwork = Brushwork.new()
	var quilt: Color = Color("#5f7488")
	for strip: Array in [[0.60, 0.16], [0.46, 0.31], [0.30, 0.40]]:  # it lies higher in the middle, where he is
		paint.box(Vector3(-strip[0], 0.0, -0.34), Vector3(strip[0], strip[1], 1.12), quilt, 0.25)
	paint.box(Vector3(-0.61, 0.0, -0.46), Vector3(0.61, 0.17, -0.34), Color("#e8e1d2"), 0.5)  # the sheet, turned over
	paint.box(Vector3(-0.32, 0.0, -0.46), Vector3(0.32, 0.41, -0.30), Color("#e8e1d2"), 0.5)
	_bed = Carts._mesh_of(paint)
	_game.scenery.add_child(_bed)
	_bed.position = middle_of
	for x: float in [-0.17, 0.17]:
		var hand: Brushwork = Brushwork.new()
		hand.box(Vector3(x - 0.08, 0.40, -0.26), Vector3(x + 0.08, 0.46, -0.04), Color("#a87c5c"), 0.8)
		var made: MeshInstance3D = Carts._mesh_of(hand)
		_bed.add_child(made)


func leave() -> void:
	_rise()
	if _old != null:
		_old.queue_free()
		_bed.queue_free()
		_old = null
