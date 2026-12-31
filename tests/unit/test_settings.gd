extends GutTest


func _pad(button: JoyButton) -> String:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return Settings.action_of(event)


func _trigger(held: float, axis: JoyAxis = JOY_AXIS_TRIGGER_RIGHT) -> String:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = held
	return Settings.action_of(event)


func _key(code: Key, echo: bool = false) -> String:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	return Settings.action_of(event)


func after_each() -> void:
	_trigger(0.0)
	_trigger(0.0, JOY_AXIS_TRIGGER_LEFT)
	_key(KEY_J)


func test_both_triggers_are_the_ultimate() -> void:
	assert_eq(_pad(JOY_BUTTON_X), "light")
	assert_eq(_pad(JOY_BUTTON_Y), "strong")
	assert_eq(_pad(JOY_BUTTON_RIGHT_SHOULDER), "swap")
	assert_eq(_trigger(1.0), "")
	assert_eq(_pad(JOY_BUTTON_X), "light")
	assert_eq(_trigger(0.6, JOY_AXIS_TRIGGER_LEFT), "ultimate")
	assert_eq(_trigger(1.0, JOY_AXIS_TRIGGER_LEFT), "", "once for each press")
	assert_eq(Settings.label("ultimate"), "LT+RT")


func test_keyboard_and_mouse() -> void:
	assert_eq(_key(KEY_Q), "ultimate")
	assert_eq(_key(KEY_V), "")
	assert_eq(_key(KEY_Q, true), "", "holding a key is one press")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	assert_eq(Settings.action_of(click), "strong")
	click.pressed = false
	assert_eq(Settings.action_of(click), "")


func test_labels_follow_the_device() -> void:
	_pad(JOY_BUTTON_X)
	assert_eq(Settings.label("dodge"), "B")
	_key(KEY_J)
	assert_eq(Settings.label("dodge"), "Space")


func test_keys_can_change_places() -> void:
	var before: Dictionary = Settings.keys.duplicate()
	assert_true(Settings.bind_key("ultimate", KEY_SPACE))
	assert_eq(_key(KEY_SPACE), "ultimate")
	assert_eq(_key(KEY_Q), "dodge", "the one that had the key gets the old one")
	assert_true(Settings.bind_key("light", KEY_J))
	assert_eq(_key(KEY_J), "light")
	assert_false(Settings.bind_key("dodge", KEY_C), "the book keeps its key")
	assert_false(Settings.bind_key("dodge", -MOUSE_BUTTON_WHEEL_UP))
	assert_true(Settings.bind_key("up", KEY_Z))
	assert_true(InputMap.action_get_events("up").any(func(event: InputEvent) -> bool: return event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_Z))
	assert_true(Settings.bind_pad("strong", JOY_BUTTON_B))
	assert_eq(_pad(JOY_BUTTON_Y), "dodge")
	Settings.load_controls()
	assert_eq(Settings.keys["ultimate"], KEY_SPACE, "it is remembered")
	Settings.reset_controls()
	assert_eq(Settings.keys, before)


func test_the_map_has_a_button() -> void:
	assert_eq(_pad(JOY_BUTTON_DPAD_UP), "map")
	assert_eq(_key(KEY_M), "map")
	assert_true(Settings.bind_pad("map", JOY_BUTTON_RIGHT_STICK))
	assert_eq(_pad(JOY_BUTTON_RIGHT_STICK), "map")
	assert_eq(_pad(JOY_BUTTON_DPAD_UP), "")
	Settings.reset_controls()
	Settings.keep("x", 0)
	Settings._kept.erase_section_key("keys", "map")
	Settings._kept.erase_section_key("pad_six", "map")
	Settings._kept.set_value("keys", "dodge", KEY_M)
	Settings._kept.set_value("pad_six", "dodge", JOY_BUTTON_DPAD_UP)
	Settings.load_controls()
	assert_eq(_key(KEY_M), "dodge", "who had given that key away before keeps it")
	assert_eq(_key(KEY_N), "map")
	assert_eq(_pad(JOY_BUTTON_DPAD_UP), "dodge")
	assert_eq(Settings.pad.values().count(Settings.pad["map"]), 1)
	Settings.reset_controls()


func test_a_finger_is_no_mouse() -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	Settings._input(touch)
	assert_true(Settings.on_touch)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION
	assert_eq(Settings.action_of(click), "")
	assert_true(Settings.on_touch)
	assert_true(Settings.low_detail())
	_key(KEY_J)
	assert_false(Settings.on_touch)
	assert_false(Settings.low_detail())
