class_name TouchControls
extends Control
## A stick and buttons for fingers. Fingers are read here and not through Button nodes, because those only follow the first one.

const STICK: float = 84.0
const ARMED: PackedStringArray = ["light", "strong", "ultimate", "swap"]  ## not there without a weapon
const EDGE: float = 22.0
const DRAW_TO: float = 110.0  ## how far a finger is drawn for the longest leap

var pads: Dictionary[String, Dictionary] = {}  ## action -> {at, r}
var home: Vector2 = Vector2.ZERO
var _stage: Stage
var _fingers: Dictionary[int, String] = {}  ## finger -> what it holds
var _origin: Vector2 = Vector2.ZERO  ## where the stick was put down
var _from: Vector2 = Vector2.ZERO  ## where 轻 was put down
var _near: Dictionary = {}


func _init(stage: Stage) -> void:
	_stage = stage


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(arrange)
	Settings.view_changed.connect(arrange)
	arrange()


## Places everything for this screen. Swapping sides mirrors it all.
func arrange() -> void:
	# Text is larger on phones by default, and the buttons must not grow with it twice.
	var big: float = float(Settings.kept("touch_size", 1.0)) * minf(1.0, size.y / 560.0)
	pads.clear()
	var hit: Vector2 = size - Vector2(EDGE + 62.0, EDGE + 62.0) * big
	_pad("light", hit, 58.0 * big)
	for one: Array in [["dodge", 171.0, 156.0, 42.0], ["strong", 217.0, 156.0, 46.0], ["ultimate", 264.0, 152.0, 40.0], ["leap", 192.0, 250.0, 38.0], ["swap", 240.0, 250.0, 36.0], ["remedy", 271.0, 233.0, 32.0]]:
		_pad(one[0], hit + Vector2.from_angle(deg_to_rad(one[1])) * float(one[2]) * big, float(one[3]) * big)
	home = Vector2(EDGE + (STICK + 14.0) * big, size.y - EDGE - (STICK + 6.0) * big)
	pads["near"] = {"at": Vector2(size.x * 0.5, size.y - 120.0), "r": 30.0}
	if Settings.kept("touch_swap", false):
		home.x = size.x - home.x
		for id: String in pads:
			pads[id]["at"].x = size.x - pads[id]["at"].x
	queue_redraw()


func _pad(action: String, at: Vector2, radius: float) -> void:
	pads[action] = {"at": at, "r": radius}


func active() -> bool:
	return Settings.on_touch and _stage.ready_to_play and not _stage.auto_play and not _stage.hud.busy()


func _process(_delta: float) -> void:
	visible = active()
	if not visible:
		let_go()
		return
	_near = _stage.nearby()
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		let_go()


## Takes every finger off, without leaping.
func let_go() -> void:
	if Settings.touch_leap and _stage.hero != null:
		_stage.hero.leap_goal = Vector3.INF
	_fingers.clear()
	Settings.touch_stick = Vector2.ZERO
	_tell()


## What is held follows from the fingers alone, so nothing stays down without one.
func _tell() -> void:
	Settings.touch_leap = _fingers.values().has("leap")
	Settings.touch_light = _fingers.values().has("light")


func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if touch != null:
		if touch.pressed and not touch.canceled:
			if active() and _down(touch.index, touch.position):
				get_viewport().set_input_as_handled()
		elif _fingers.has(touch.index):
			_up(touch.index)
			get_viewport().set_input_as_handled()
	elif drag != null and _fingers.has(drag.index):
		_move(drag.index, drag.position)
		get_viewport().set_input_as_handled()


func _down(finger: int, at: Vector2) -> bool:
	if _fingers.has(finger):
		_up(finger)  # nobody told us that it was lifted
	var id: String = _pad_at(at)
	if id == "near":
		(_near["call"] as Callable).call()
		return true
	if id != "":
		_fingers[finger] = id
		if id == "leap":
			_from = at
			Settings.touch_leap_way = Vector2.ZERO
		_tell()
		if id != "leap":
			_stage.act(id)
		return true
	# The stick starts wherever the thumb lands on its side.
	var side: bool = at.x > size.x * 0.6 if Settings.kept("touch_swap", false) else at.x < size.x * 0.4
	if side and at.y > size.y * 0.35 and not _fingers.values().has("stick"):
		_fingers[finger] = "stick"
		_origin = at
		return true
	return false


func _move(finger: int, at: Vector2) -> void:
	match _fingers[finger]:
		"stick":
			var way: Vector2 = (at - _origin) / _reach()
			if way.length() > 1.0:  # the stick follows a thumb that wanders off
				_origin = at - way.normalized() * _reach()
			Settings.touch_stick = way.limit_length(1.0) if way.length() > 0.18 else Vector2.ZERO
		"leap":
			Settings.touch_leap_way = ((at - _from) / DRAW_TO).limit_length(1.0)


func _up(finger: int) -> void:
	if _fingers[finger] == "stick":
		Settings.touch_stick = Vector2.ZERO
	_fingers.erase(finger)
	_tell()


func _reach() -> float:
	return STICK * 0.8 * float(Settings.kept("touch_size", 1.0))


func _pad_at(at: Vector2) -> String:
	var best: String = ""
	var closest: float = 1.18  # a little beside a button still counts
	for id: String in pads:
		if _stage.hero.bare and id in ARMED or id == "near" and _near.is_empty() or id == "remedy" and _stage.remedy().is_empty():
			continue
		var far: float = at.distance_to(pads[id]["at"]) / float(pads[id]["r"])
		if id == "near":
			far = maxf(absf(at.x - pads[id]["at"].x) / 110.0, absf(at.y - pads[id]["at"].y) / 30.0)
		if far < closest:
			closest = far
			best = id
	return best


# --- Drawing

func _draw() -> void:
	if not active():
		return
	var held: bool = _fingers.values().has("stick")
	var middle: Vector2 = _origin if held else home
	draw_circle(middle, _reach(), Color(PaperTheme.INK, 0.12), true, -1.0, true)
	draw_arc(middle, _reach(), 0.0, TAU, 40, Color(PaperTheme.INK, 0.4), 3.0, true)
	draw_circle(middle + Settings.touch_stick * _reach() * 0.7, _reach() * 0.42, Color(PaperTheme.INK, 0.65), true, -1.0, true)
	var hero: Fighter = _stage.hero
	for id: String in pads:
		if id == "near" or hero.bare and id in ARMED:
			continue
		var there: float = 0.9
		var ink: Color = PaperTheme.INK
		var glyph: String = Words.say(Settings.TOUCH_LABELS[id].right(1))
		if id == "swap" and hero.styles.size() < 2:
			there = 0.28
		if hero.cut.has(id):
			SignGauge.blank(self, pads[id]["at"], pads[id]["r"])
			continue
		if id in ["strong", "ultimate"]:
			_art(id, hero)
			continue
		if id == "remedy":
			_remedy(pads[id]["at"], pads[id]["r"])
			continue
		_seal(pads[id]["at"], pads[id]["r"], glyph, ink, there, _fingers.values().has(id))
		if id == "swap" and hero.styles.size() > 1:
			# Two dots: what the other weapon has ready.
			var other: Dictionary = hero.styles[(hero.slot + 1) % hero.styles.size()]
			for i: int in 2:
				var ready: bool = hero.kit.wait(other, ["strong", "ultimate"][i]) <= 0.0
				var dot: Vector2 = pads[id]["at"] + Vector2(-9 + i * 18, float(pads[id]["r"]) + 10.0)
				draw_circle(dot, 5.0, [PaperTheme.INK, PaperTheme.SEAL][i], ready, -1.0 if ready else 2.0, true)
	if not _near.is_empty():
		var at: Vector2 = pads["near"]["at"]
		draw_style_box(PaperTheme.card(0.95), Rect2(at - Vector2(110, 28), Vector2(220, 56)))
		draw_string(PaperTheme.font(), at + Vector2(-105, 8), Words.say(_near["text"]), HORIZONTAL_ALIGNMENT_CENTER, 210, 21, PaperTheme.INK)


func _art(id: String, hero: Fighter) -> void:
	var at: Vector2 = pads[id]["at"]
	var r: float = pads[id]["r"]
	var wait: float = hero.kit.wait(hero.style(), id)
	var ink: Color = PaperTheme.SEAL if id == "ultimate" else hero.build.inner_ink() if hero.build.inner != "" else PaperTheme.INK
	if id == "strong" and hero.kit.opening > 0.0:
		draw_circle(at, r + 9.0, Color(0.93, 0.70, 0.22, 0.55 + 0.35 * sin(hero.kit.opening * 24.0)), true, -1.0, true)
	_seal(at, r, Words.say(Settings.TOUCH_LABELS[id]) if wait <= 0.0 else str(ceili(wait)), ink, 0.95 if wait <= 0.0 else 0.5, _fingers.values().has(id))
	if wait > 0.0:
		draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - wait / hero.kit.whole(hero.style(), id)), 36, ink, 5.0, true)
	if id == "strong":
		SignGauge.draw(self, at, r, hero.signature())


## The medicine, with how many are left for this journey.
func _remedy(at: Vector2, r: float) -> void:
	var it: Dictionary = _stage.remedy()
	if it.is_empty():
		return
	var ready: bool = it["left"] > 0 and it["wait"] <= 0.0
	_seal(at, r, Words.say("药"), PaperTheme.GOOD, 0.95 if ready else 0.4, _fingers.values().has("remedy"))
	if it["wait"] > 0.0:
		draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - it["wait"]), 30, PaperTheme.GOOD, 5.0, true)
	draw_circle(at + Vector2(r, -r) * 0.72, 11.0, PaperTheme.PAPER, true, -1.0, true)
	draw_string(PaperTheme.font(), at + Vector2(r, -r) * 0.72 + Vector2(-11, 5), str(it["left"]), HORIZONTAL_ALIGNMENT_CENTER, 22, 15, PaperTheme.INK)


func _seal(at: Vector2, r: float, glyph: String, ink: Color, there: float, down: bool) -> void:
	draw_circle(at, r, Color(ink, 0.95 * there) if down else Color(PaperTheme.PAPER, 0.8 * there), true, -1.0, true)
	draw_arc(at, r, 0.0, TAU, 36, Color(ink, there), 3.0, true)
	var size_of_it: int = roundi(r * (0.95 if glyph.length() < 3 else 0.7))
	draw_string(PaperTheme.font(), at + Vector2(-r, size_of_it * 0.36), glyph, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size_of_it, Color(PaperTheme.PAPER if down else ink, there))
