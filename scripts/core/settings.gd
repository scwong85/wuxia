extends Node
## What the player prefers on this device, and how keys, mouse buttons, controller buttons and fingers become the actions
## of a fight. The ultimate of a controller is always LT and RT together.

## A number above 0 is a key, one below 0 a mouse button.
const KEYS: Dictionary[String, int] = {
	"light": -MOUSE_BUTTON_LEFT, "strong": -MOUSE_BUTTON_RIGHT, "ultimate": KEY_Q, "dodge": KEY_SPACE, "swap": KEY_TAB, "leap": KEY_SHIFT, "remedy": KEY_E, "map": KEY_M,
	"up": KEY_W, "left": KEY_A, "down": KEY_S, "right": KEY_D,
}
const PAD: Dictionary[String, int] = {
	"light": JOY_BUTTON_X, "strong": JOY_BUTTON_Y, "dodge": JOY_BUTTON_B, "swap": JOY_BUTTON_RIGHT_SHOULDER, "leap": JOY_BUTTON_A, "remedy": JOY_BUTTON_LEFT_SHOULDER, "map": JOY_BUTTON_DPAD_UP,
}
const NAMES: Dictionary[String, String] = {
	"light": "Attack", "strong": "Strong attack", "ultimate": "Ultimate", "dodge": "Dash", "swap": "Swap weapon", "leap": "轻功 (hold)", "remedy": "Medicine", "map": "Map",
	"up": "Run up", "left": "Run left", "down": "Run down", "right": "Run right",
}
## These work as well, unless the player gave them another task.
const SECOND: Dictionary[int, String] = {KEY_J: "light", KEY_K: "strong", KEY_L: "ultimate"}
## The game's own keys, which cannot be given away.
const TAKEN: PackedInt32Array = [KEY_ESCAPE, KEY_ENTER, KEY_C, KEY_P, KEY_G, KEY_T, KEY_O]
const PAD_NAMES: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "left stick", JOY_BUTTON_RIGHT_STICK: "right stick", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
const TOUCH_LABELS: Dictionary[String, String] = {
	"light": "攻", "strong": "强", "ultimate": "绝", "dodge": "闪", "swap": "换", "leap": "hold 轻", "remedy": "药",
}
const FILE: String = "user://settings.cfg"

signal device_changed
signal view_changed  ## detail, text size, or how touch works

var on_pad: bool = false
var on_touch: bool = false
var in_menu: bool = false  ## the controller moves through a panel and not the hero; written by PadFocus
var keys: Dictionary[String, int] = {}
var pad: Dictionary[String, int] = {}
## What the fingers do, written by TouchControls.
var touch_stick: Vector2 = Vector2.ZERO
var touch_leap: bool = false
var _used_up: JoyButton = JOY_BUTTON_INVALID  ## see use_up()
var touch_light: bool = false
var touch_leap_way: Vector2 = Vector2.ZERO  ## how far the finger was drawn from the button; zero leaps ahead
var _triggers: Vector2 = Vector2.ZERO  ## how far LT and RT are down
var _finger_clicks: bool = false  ## the left mouse button was last pressed by a finger, see _note_click
var _start: Dictionary[String, String] = StartOptions.all()
var _kept: ConfigFile = ConfigFile.new()


func _ready() -> void:
	_kept.load(FILE)
	get_window().window_input.connect(_note_click)
	for way: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		InputMap.add_action(way[0], 0.25)
	for press: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = press[1]
		button.device = -1
		InputMap.action_add_event(press[0], button)
	Words.use(_start.get("lang", kept("language", "zh")))
	get_window().title = Words.say("Wuxia")
	load_controls()
	on_touch = kept("touch", "auto") == "on" or kept("touch", "auto") == "auto" and is_phone()
	apply()


# --- Which device is in use

static func is_phone() -> bool:
	return ["mobile", "web_android", "web_ios"].any(func(kind: String) -> bool: return OS.has_feature(kind))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and kept("touch", "auto") != "off":
		_use(false, true)
		return
	# Here and not in action_of, because open screens keep their presses to themselves.
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if event is InputEventJoypadButton and event.is_pressed() or motion != null and absf(motion.axis_value) > 0.5:
		_use(true)
	elif on_pad and event.is_pressed() and event.device != InputEvent.DEVICE_ID_EMULATION and (event is InputEventKey or event is InputEventMouseButton):
		_use(false)
	if motion != null and motion.axis_value < 0.2:
		if motion.axis == JOY_AXIS_TRIGGER_LEFT:
			_triggers.x = motion.axis_value
		elif motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			_triggers.y = motion.axis_value


## The engine makes a click of the first finger on the screen, which panels need. In a fight that finger is mostly the thumb
## on the stick, and its click must not count as a mouse button that holds the attack.
func _note_click(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_finger_clicks = click.device == InputEvent.DEVICE_ID_EMULATION


## Somebody plays with something else now, and the labels on the screen follow.
func _use(with_pad: bool, with_touch: bool = false) -> void:
	if kept("touch", "auto") == "on" and not with_pad:
		with_touch = true
	if on_pad == with_pad and on_touch == with_touch:
		return
	var touch_before: bool = on_touch
	on_pad = with_pad
	on_touch = with_touch
	if touch_before != on_touch:
		touch_stick = Vector2.ZERO
		touch_leap = false
		touch_light = false
		apply()
	device_changed.emit()


# --- Actions

## The action a press stands for, or "".
func action_of(event: InputEvent) -> String:
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		var both: bool = minf(_triggers.x, _triggers.y) > 0.4
		if motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			_triggers.y = motion.axis_value
		elif motion.axis == JOY_AXIS_TRIGGER_LEFT:
			_triggers.x = motion.axis_value
		if absf(motion.axis_value) > 0.4:
			_use(true)
		return "ultimate" if not both and minf(_triggers.x, _triggers.y) > 0.4 else ""
	if not event.is_pressed() or event.is_echo() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return ""  # a finger also sends a click
	if event is InputEventJoypadButton:
		_use(true)
		for action: String in pad:
			if pad[action] == (event as InputEventJoypadButton).button_index and action != "leap":
				return action
		return ""
	var code: int = code_of(event)
	if code == 0:
		return ""
	_use(false)
	var found: Variant = keys.find_key(code)
	if found == null:
		found = SECOND.get(code, "")
	return "" if found in ["up", "left", "down", "right", "leap"] else found


## The number that `keys` holds for this press, or 0.
static func code_of(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		return -(event as InputEventMouseButton).button_index
	var key: InputEventKey = event as InputEventKey
	return 0 if key == null else (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)


## A on a controller speaks, picks up and enters when there is something near. That press is used up: until the button is let go
## it starts no leap and no blow.
func use_up(button: JoyButton) -> void:
	_used_up = button


## True while the button for 轻功 is down.
func leap_held() -> bool:
	if _is_typing() or in_menu:
		return false
	return touch_leap or _is_down("leap")


## True while a button for the attack is down.
func light_held() -> bool:
	if _is_typing() or in_menu:
		return false
	return touch_light or _is_down("light") or SECOND.keys().any(func(code: int) -> bool:
		return SECOND[code] == "light" and keys.find_key(code) == null and Input.is_physical_key_pressed(code as Key))


func _is_down(action: String) -> bool:
	var code: int = keys[action]
	var down: bool = Input.is_physical_key_pressed(code as Key) if code > 0 \
			else Input.is_mouse_button_pressed(-code as MouseButton) and not (_finger_clicks and -code == MOUSE_BUTTON_LEFT)
	if _used_up != JOY_BUTTON_INVALID and not Input.is_joy_button_pressed(0, _used_up):
		_used_up = JOY_BUTTON_INVALID
	return down or pad[action] != _used_up and Input.is_joy_button_pressed(0, pad[action] as JoyButton)


func stick() -> Vector2:
	if _is_typing() or in_menu:
		return Vector2.ZERO
	return touch_stick if on_touch and touch_stick != Vector2.ZERO else Input.get_vector("left", "right", "up", "down")


## The right stick, or nothing when it rests.
func aim_stick() -> Vector2:
	var way: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	return way if way.length() > 0.35 else Vector2.ZERO


func _is_typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


## Changes the language of everything, at once.
func speak(which: String) -> void:
	keep("language", which)
	Words.use(which)
	get_window().title = Words.say("Wuxia")
	view_changed.emit()


## What to press for an action, in words.
func label(action: String) -> String:
	if on_touch:
		return Words.say(TOUCH_LABELS.get(action, ""))
	var button: String = pad_name(action) if on_pad else key_name(action)
	return Words.say("hold %s") % button if action == "leap" else button


func key_name(action: String) -> String:
	var code: int = keys.get(action, 0)
	if code < 0:
		return Words.say({-MOUSE_BUTTON_LEFT: "click", -MOUSE_BUTTON_RIGHT: "right click", -MOUSE_BUTTON_MIDDLE: "middle click"}.get(code, "")) if code >= -3 else Words.say("mouse %d") % -code
	return OS.get_keycode_string(code as Key)


func pad_name(action: String) -> String:
	return "LT+RT" if action == "ultimate" else Words.say(PAD_NAMES[pad[action]]) if PAD_NAMES.has(pad.get(action, -1)) else Words.say("button %d") % pad.get(action, -1)


# --- Changing the controls

func load_controls() -> void:
	keys = KEYS.duplicate()
	pad = PAD.duplicate()
	for action: String in KEYS:
		var code: Variant = _kept.get_value("keys", action, KEYS[action])
		keys[action] = code if code is int else KEYS[action]
	for action: String in PAD:
		var button: Variant = _kept.get_value("pad_six", action, PAD[action])
		pad[action] = button if button is int else PAD[action]
	# The map came later than the others: whoever had given its button away already keeps that.
	keys["map"] = _free_for("map", keys, [KEY_M, KEY_N, KEY_B, KEY_V, KEY_X, KEY_Z, KEY_F, KEY_R, KEY_H, KEY_I, KEY_U, KEY_Y])
	pad["map"] = _free_for("map", pad, PAD_NAMES.keys().slice(6) + PAD_NAMES.keys())
	_tell_input_map()


## The button of an action, or the first of `others` that nothing else uses when it has to share its own.
static func _free_for(action: String, all: Dictionary[String, int], others: Array) -> int:
	var used: Array = all.keys().filter(func(one: String) -> bool: return one != action).map(func(one: String) -> int: return all[one])
	if not used.has(all[action]):
		return all[action]
	return others.filter(func(code: int) -> bool: return not used.has(code))[0]


## Gives an action another key. Whatever had that key gets the old one. False when the game needs that key itself.
func bind_key(action: String, code: int) -> bool:
	if code == 0 or TAKEN.has(code) or code <= -MOUSE_BUTTON_WHEEL_UP and code >= -MOUSE_BUTTON_WHEEL_RIGHT:
		return false
	var other: Variant = keys.find_key(code)
	if other != null:
		keys[other] = keys[action]
	keys[action] = code
	_keep_controls()
	return true


func bind_pad(action: String, button: int) -> bool:
	if not PAD_NAMES.has(button):
		return false
	for other: String in pad:
		if other != action and pad[other] == button:
			pad[other] = pad[action]
	pad[action] = button
	_keep_controls()
	return true


func reset_controls() -> void:
	keys = KEYS.duplicate()
	pad = PAD.duplicate()
	_keep_controls()


func _keep_controls() -> void:
	for action: String in keys:
		_kept.set_value("keys", action, keys[action])
	for action: String in pad:
		_kept.set_value("pad_six", action, pad[action])
	_kept.save(FILE)
	_tell_input_map()
	device_changed.emit()


func _tell_input_map() -> void:
	for way: Array in [["left", KEY_LEFT, JOY_AXIS_LEFT_X, -1.0], ["right", KEY_RIGHT, JOY_AXIS_LEFT_X, 1.0], ["up", KEY_UP, JOY_AXIS_LEFT_Y, -1.0], ["down", KEY_DOWN, JOY_AXIS_LEFT_Y, 1.0]]:
		InputMap.action_erase_events(way[0])
		for code: int in [keys[way[0]], way[1]]:
			if code < 0:
				var click: InputEventMouseButton = InputEventMouseButton.new()
				click.button_index = -code as MouseButton
				InputMap.action_add_event(way[0], click)
			elif code == keys[way[0]] or keys.find_key(code) == null:
				var press: InputEventKey = InputEventKey.new()
				press.physical_keycode = code as Key
				InputMap.action_add_event(way[0], press)
		var push: InputEventJoypadMotion = InputEventJoypadMotion.new()
		push.axis = way[2]
		push.axis_value = way[3]
		InputMap.action_add_event(way[0], push)


# --- What is remembered

func kept(key: String, usual: Variant) -> Variant:
	var value: Variant = _kept.get_value("player", key, usual)
	return value if typeof(value) == typeof(usual) else usual


func keep(key: String, value: Variant) -> void:
	_kept.set_value("player", key, value)
	_kept.save(FILE)


## Fewer lines, plants and drops, and a coarser picture, for phones.
func low_detail() -> bool:
	var wanted: String = _start.get("detail", kept("detail", "auto"))
	return wanted == "low" or wanted == "auto" and (is_phone() or on_touch)


## How much larger than usual text and buttons are.
func text_scale() -> float:
	var wanted: float = kept("text", 0.0)
	return clampf(wanted, 1.0, 1.6) if wanted > 0.0 else (1.3 if on_touch else 1.0)


## Brings screen and sound in line with what is kept.
func apply() -> void:
	FightClock.strength = clampf(kept("hit_pause", 1.0), 0.0, 2.0)
	var loud: float = clampf(kept("volume", 0.8), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(loud / 0.8, 0.0001)))
	AudioServer.set_bus_mute(0, loud <= 0.0)
	Ink.show_scenery_outlines(not low_detail())
	var window: Window = get_window()
	window.content_scale_factor = text_scale()
	window.scaling_3d_scale = 0.7 if low_detail() else 1.0
	window.msaa_3d = Viewport.MSAA_DISABLED if low_detail() else Viewport.MSAA_2X
	if DisplayServer.get_name() != "headless" and OS.has_feature("pc"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if kept("vsync", true) else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = kept("max_fps", 0)
		if kept("fullscreen", false) != is_fullscreen():
			show_fullscreen(kept("fullscreen", false))
	view_changed.emit()


func change(key: String, value: Variant) -> void:
	keep(key, value)
	apply()


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func show_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
