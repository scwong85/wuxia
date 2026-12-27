extends Node
## Turns keys, mouse buttons and controller buttons into the actions of a fight.
## Holding RT gives the face buttons and RB their form, as in PLAN.md.

const KEYS: Dictionary[Key, String] = {
	KEY_J: "light", KEY_Q: "form_1", KEY_E: "form_2", KEY_R: "form_3", KEY_F: "form_4", KEY_V: "form_5",
	KEY_K: "parry", KEY_SPACE: "dodge", KEY_TAB: "swap",
}
const MOUSE: Dictionary[MouseButton, String] = {MOUSE_BUTTON_LEFT: "light", MOUSE_BUTTON_RIGHT: "parry"}
const PAD: Dictionary[JoyButton, String] = {
	JOY_BUTTON_X: "light", JOY_BUTTON_LEFT_SHOULDER: "parry", JOY_BUTTON_B: "dodge", JOY_BUTTON_Y: "swap",
}
const PAD_FORMS: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "form_1", JOY_BUTTON_B: "form_2", JOY_BUTTON_X: "form_3", JOY_BUTTON_Y: "form_4",
	JOY_BUTTON_RIGHT_SHOULDER: "form_5",
}
const LABELS: Dictionary[String, String] = {
	"light": "click", "form_1": "Q", "form_2": "E", "form_3": "R", "form_4": "F", "form_5": "V",
	"parry": "right click", "dodge": "Space", "swap": "Tab", "leap": "hold Shift",
}
const PAD_LABELS: Dictionary[String, String] = {
	"light": "X", "form_1": "RT+A", "form_2": "RT+B", "form_3": "RT+X", "form_4": "RT+Y", "form_5": "RT+RB",
	"parry": "LB", "dodge": "B", "swap": "Y", "leap": "hold A",
}

const FILE: String = "user://settings.cfg"

signal device_changed

var on_pad: bool = false
var _forms_held: bool = false
var _kept: ConfigFile = ConfigFile.new()


func _ready() -> void:
	_kept.load(FILE)
	for way: Array in [["left", KEY_A, KEY_LEFT, JOY_AXIS_LEFT_X, -1.0], ["right", KEY_D, KEY_RIGHT, JOY_AXIS_LEFT_X, 1.0],
			["up", KEY_W, KEY_UP, JOY_AXIS_LEFT_Y, -1.0], ["down", KEY_S, KEY_DOWN, JOY_AXIS_LEFT_Y, 1.0]]:
		InputMap.add_action(way[0], 0.25)
		for i: int in [1, 2]:
			var press: InputEventKey = InputEventKey.new()
			press.physical_keycode = way[i]
			InputMap.action_add_event(way[0], press)
		var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
		stick.axis = way[3]
		stick.axis_value = way[4]
		InputMap.action_add_event(way[0], stick)


## The action a press stands for, or "".
func action_of(event: InputEvent) -> String:
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		if motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			_forms_held = motion.axis_value > 0.4
		if absf(motion.axis_value) > 0.4:
			_use_pad(true)
		return ""
	if not event.is_pressed() or event.is_echo():
		return ""
	if event is InputEventJoypadButton:
		_use_pad(true)
		var button: JoyButton = (event as InputEventJoypadButton).button_index
		return (PAD_FORMS if _forms_held else PAD).get(button, "")
	if event is InputEventMouseButton:
		_use_pad(false)
		return MOUSE.get((event as InputEventMouseButton).button_index, "")
	if event is InputEventKey:
		_use_pad(false)
		var key: InputEventKey = event
		return KEYS.get(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode, "")
	return ""


## True while the button for 轻功 is down.
func leap_held() -> bool:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	return Input.is_physical_key_pressed(KEY_SHIFT) or not _forms_held and Input.is_joy_button_pressed(0, JOY_BUTTON_A)


func label(action: String) -> String:
	return (PAD_LABELS if on_pad else LABELS).get(action, "")


func stick() -> Vector2:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return Vector2.ZERO  # somebody is typing
	return Input.get_vector("left", "right", "up", "down")


## The right stick, or nothing when it rests.
func aim_stick() -> Vector2:
	var way: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	return way if way.length() > 0.35 else Vector2.ZERO


## A choice that is remembered on this device.
func kept(key: String, usual: Variant) -> Variant:
	var value: Variant = _kept.get_value("player", key, usual)
	return value if typeof(value) == typeof(usual) else usual


func keep(key: String, value: Variant) -> void:
	_kept.set_value("player", key, value)
	_kept.save(FILE)


func _use_pad(on: bool) -> void:
	if on_pad != on:
		on_pad = on
		device_changed.emit()
