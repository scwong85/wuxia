class_name PadFocus
extends Label
## Lets a controller use every panel: it keeps the focus inside the one on top, finds the place again when a panel builds
## itself anew, and gives B, LB, RB and the right stick their meaning. As a label it says which button does what.
## Panels are in the group "menus". They may have cancel() for B and turn(by) for LB and RB.
## They may also have press_x(), press_y(), press_trigger(by) and hints(), which says what those do.
## Buttons with the meta "tab" are not where a panel begins; the one with the meta "first" is.

const HOLD: float = 0.42  ## seconds until a held direction goes on by itself
const AGAIN: float = 0.11
const SCROLL: float = 900.0
const LEAP: float = 0.6  ## a button further out of sight than this part of a page is reached by reading on, not at once
const WAYS: Dictionary[String, Side] = {"ui_up": SIDE_TOP, "ui_down": SIDE_BOTTOM, "ui_left": SIDE_LEFT, "ui_right": SIDE_RIGHT}

var _hud: FightHud
var _panel: Control
var _texts: PackedStringArray = []  ## what stood on the buttons, to know a page again
var _text: String = ""  ## of the button that had the focus
var _spot: Vector2
var _held: float = 0.0
var _pulled: Dictionary[int, bool] = {}  ## the triggers
var _settling: int = 0  ## frames until a new page knows its size


func _init(hud: FightHud) -> void:
	_hud = hud


func _ready() -> void:
	theme = PaperTheme.make(17)
	add_theme_stylebox_override("normal", PaperTheme.card(0.92))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	visible = false


func _exit_tree() -> void:
	Settings.in_menu = false


## The panel on top, or null.
func top() -> Control:
	var children: Array[Node] = _hud.get_children()
	for i: int in range(children.size() - 1, -1, -1):
		if children[i].is_in_group("menus") and (children[i] as Control).visible:
			return children[i]
	return _hud.corner_menu()


func _process(delta: float) -> void:
	var now: Control = top() if Settings.on_pad else null
	if now != _panel:
		_leave()
		_panel = now
	# The button that closed the last panel must not start a leap.
	Settings.in_menu = now != null or Settings.in_menu and Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	visible = now != null
	if now == null:
		return
	_say()
	var all: Array[Control] = _open_up(now)
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus == null or not all.has(focus):
		_settling += 1
		if _settling > 2:
			_find_place(all)
		return
	_settling = 0
	_text = _name_of(focus)
	_spot = focus.get_global_rect().get_center()
	_texts = _names(all)
	if get_viewport().get_embedded_subwindows().is_empty():  # a list that is open does this itself
		if _reads_on(focus, delta):
			return
		_go_on(focus, delta)
		_scroll(focus, delta)


func _input(event: InputEvent) -> void:
	if _panel == null or _hud.settings.waits():
		return
	for way: String in ["ui_up", "ui_down"]:  # the page moves instead of the focus, see _reads_on
		if event.is_action(way) and not event is InputEventKey and _to_read(get_viewport().gui_get_focus_owner(), way) != null:
			get_viewport().set_input_as_handled()
			return
	for way: String in ["ui_left", "ui_right"]:
		if event.is_action_pressed(way) and not event is InputEventKey:
			var side: ScrollContainer = _page_beside(get_viewport().gui_get_focus_owner(), way)
			if side != null and (not event is InputEventJoypadMotion or Input.is_action_just_pressed(way)):
				side.grab_focus()
				get_viewport().set_input_as_handled()
				return
	var press: InputEventJoypadButton = event as InputEventJoypadButton
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if press != null:
		if press.button_index in [JOY_BUTTON_A, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_START, JOY_BUTTON_BACK]:
			return
		if press.pressed:
			match press.button_index:
				JOY_BUTTON_B:
					if _panel.has_method("cancel"):
						_panel.call("cancel")
					elif _panel == _hud.corner_menu():
						_hud.pad_menu = false
				JOY_BUTTON_X:
					if _panel.has_method("press_x"):
						_panel.call("press_x")
				JOY_BUTTON_Y:
					if _panel.has_method("press_y"):
						_panel.call("press_y")
				JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
					if _panel.has_method("turn"):
						_texts.clear()
						_panel.call("turn", 1 if press.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
		get_viewport().set_input_as_handled()
	elif motion != null and motion.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var down: bool = motion.axis_value > 0.6
		if down and not _pulled.get(motion.axis, false) and _panel.has_method("press_trigger"):
			_panel.call("press_trigger", 1 if motion.axis == JOY_AXIS_TRIGGER_RIGHT else -1)
		_pulled[motion.axis] = down
		get_viewport().set_input_as_handled()


# --- Where the focus is

## Everything in the panel that can be pressed now. What keeps away from the keyboard is opened up for the controller.
func _open_up(panel: Control) -> Array[Control]:
	var found: Array[Control] = []
	for one: Node in panel.find_children("*", "Control", true, false):
		if not (one is BaseButton or one is Slider or one is LineEdit):
			continue
		var it: Control = one as Control
		var off: bool = it is BaseButton and (it as BaseButton).disabled
		if off and it.focus_mode == Control.FOCUS_ALL:
			it.focus_mode = Control.FOCUS_NONE
		elif not off and it.focus_mode == Control.FOCUS_NONE:
			it.focus_mode = Control.FOCUS_ALL
			it.set_meta("pad_only", true)
		if not off and it.is_visible_in_tree():
			found.append(it)
	# A column of text without a button can be entered too, or nobody could read on in it.
	for one: Node in panel.find_children("*", "ScrollContainer", true, false):
		var page: ScrollContainer = one as ScrollContainer
		var reads: bool = page.is_visible_in_tree() and _hidden(page) > 1.0 and not found.any(func(it: Control) -> bool: return page.is_ancestor_of(it))
		if reads:
			found.append(page)
			if page.focus_mode == Control.FOCUS_NONE:
				page.focus_mode = Control.FOCUS_ALL
				page.draw_focus_border = true
				page.set_meta("pad_only", true)
		elif page.has_meta("pad_only"):
			page.focus_mode = Control.FOCUS_NONE
			page.remove_meta("pad_only")
	return found


## Leaves the panel as the mouse and the keyboard want it.
func _leave() -> void:
	_texts.clear()
	_settling = 0
	if is_instance_valid(_panel):
		for one: Node in _panel.find_children("*", "Control", true, false):
			if one.has_meta("pad_only"):
				(one as Control).focus_mode = Control.FOCUS_NONE
				one.remove_meta("pad_only")
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		get_viewport().gui_release_focus()


func _find_place(all: Array[Control]) -> void:
	if all.is_empty():
		return
	var names: PackedStringArray = _names(all)
	var known: int = 0
	for one: String in names:
		known += int(_texts.has(one))
	var best: Control
	if not _texts.is_empty() and known * 2 > maxi(names.size(), _texts.size()):
		var least: float = INF
		for one: Control in all:
			var far: float = one.get_global_rect().get_center().distance_to(_spot) + (0.0 if _name_of(one) == _text else 120.0)
			if far < least:
				least = far
				best = one
	else:
		for one: Control in all:
			if one.has_meta("first"):
				best = one
				break
			if (best == null or best is ScrollContainer) and not one.has_meta("tab") and not one is LineEdit and not (best != null and one is ScrollContainer):
				best = one
		if best == null:
			best = all[0]
	best.grab_focus()


static func _names(all: Array[Control]) -> PackedStringArray:
	var made: PackedStringArray = []
	for one: Control in all:
		made.append(_name_of(one))
	return made


static func _name_of(one: Control) -> String:
	var text: String = str(one.get("text")) if one is Button else ""
	return text if text != "" else str(one.name).get_slice("@", 0)


# --- Sticks

## Pixels of a page that do not fit.
static func _hidden(page: ScrollContainer) -> float:
	return page.get_v_scroll_bar().max_value - page.get_v_scroll_bar().page


static func _can_go(page: ScrollContainer, down: bool) -> bool:
	return page.scroll_vertical < _hidden(page) - 1.0 if down else page.scroll_vertical > 0


## The page that should move when up or down is pressed, because no button near by is left in it in that direction. Or null.
func _to_read(focus: Control, way: String) -> ScrollContainer:
	if focus == null or not _panel.is_ancestor_of(focus) or not get_viewport().get_embedded_subwindows().is_empty() or focus is TextEdit:
		return null
	var page: Node = focus
	while page != _panel and not page is ScrollContainer:
		page = page.get_parent()
	var down: bool = way == "ui_down"
	if not page is ScrollContainer or not _can_go(page, down):
		return null
	var next: Control = focus.find_valid_focus_neighbor(WAYS[way])
	if next == null or not page.is_ancestor_of(next):
		return page
	var seen: Rect2 = (page as Control).get_global_rect()
	var there: Rect2 = next.get_global_rect()
	var off: float = there.position.y - seen.end.y if down else seen.position.y - there.end.y
	return page if off > seen.size.y * LEAP else null


## A column of text without a button on that side, which the engine passes over. Null when a button in the same line comes first.
func _page_beside(focus: Control, way: String) -> ScrollContainer:
	if focus == null or not way in ["ui_left", "ui_right"] or focus is Slider or focus is LineEdit or not _panel.is_ancestor_of(focus):
		return null
	var mine: Rect2 = focus.get_global_rect()
	var to: float = 1.0 if way == "ui_right" else -1.0
	var next: Control = focus.find_valid_focus_neighbor(WAYS[way])
	if next != null and next.get_global_rect().position.y < mine.end.y and next.get_global_rect().end.y > mine.position.y:
		return null
	var best: ScrollContainer
	for one: Node in _panel.find_children("*", "ScrollContainer", true, false):
		var page: ScrollContainer = one as ScrollContainer
		if page == focus or page.focus_mode != Control.FOCUS_ALL or not page.is_visible_in_tree():
			continue
		var off: float = (page.get_global_rect().get_center().x - mine.get_center().x) * to
		if off > 0.0 and (best == null or off < (best.get_global_rect().get_center().x - mine.get_center().x) * to):
			best = page
	return best


func _reads_on(focus: Control, delta: float) -> bool:
	for way: String in ["ui_up", "ui_down"]:
		if Input.is_action_pressed(way) and not Input.is_key_pressed(KEY_UP) and not Input.is_key_pressed(KEY_DOWN):
			var page: ScrollContainer = _to_read(focus, way)
			if page != null:
				page.scroll_vertical += roundi(delta * SCROLL * (1.0 if way == "ui_down" else -1.0))
				_held = 0.0
				return true
	return false


## A direction that is held goes from button to button.
func _go_on(focus: Control, delta: float) -> void:
	for way: String in WAYS:
		if Input.is_action_pressed(way):
			_held += delta
			if _held < HOLD:
				return
			_held -= AGAIN
			var slider: Slider = focus as Slider
			if slider != null and WAYS[way] in [SIDE_LEFT, SIDE_RIGHT]:
				slider.value += slider.step * (1 if WAYS[way] == SIDE_RIGHT else -1)
				return
			var next: Control = _page_beside(focus, way)
			if next == null:
				next = focus.find_valid_focus_neighbor(WAYS[way])
			if next != null and _panel.is_ancestor_of(next):
				next.grab_focus()
			return
	_held = 0.0


func _scroll(focus: Control, delta: float) -> void:
	var push: float = Settings.aim_stick().y
	if absf(push) < 0.2:
		return
	for kind: String in ["TextEdit", "ScrollContainer"]:
		for one: Node in _panel.find_children("*", kind, true, false):
			if one is TextEdit:
				(one as TextEdit).scroll_vertical += push * delta * SCROLL / 24.0
				return
			if one == focus or one.is_ancestor_of(focus) or one.get_parent() == _panel:
				(one as ScrollContainer).scroll_vertical += roundi(push * delta * SCROLL)
				return


func _say() -> void:
	var parts: PackedStringArray = ["A choose"]
	if _panel.has_method("cancel") or _panel == _hud.corner_menu():
		parts.append("B back")
	if _panel.has_method("turn"):
		parts.append("LB RB pages")
	if _panel.has_method("hints"):
		parts.append_array(_panel.call("hints"))
	parts.append("right stick scrolls")
	text = "   ·   ".join(PackedStringArray(Array(parts).map(Words.say)))
	reset_size()
	var view: Vector2 = get_viewport_rect().size
	position = Vector2((view.x - size.x) * 0.5, view.y - size.y - 6.0).floor()
