extends GutTest


func _pad(button: JoyButton) -> String:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return Settings.action_of(event)


func _trigger(held: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = held
	Settings.action_of(event)


func _key(code: Key, echo: bool = false) -> String:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	return Settings.action_of(event)


func after_each() -> void:
	_trigger(0.0)
	_key(KEY_J)


func test_right_trigger_turns_buttons_into_forms() -> void:
	assert_eq(_pad(JOY_BUTTON_X), "light")
	assert_eq(_pad(JOY_BUTTON_Y), "swap")
	_trigger(1.0)
	assert_eq(_pad(JOY_BUTTON_X), "form_3")
	assert_eq(_pad(JOY_BUTTON_RIGHT_SHOULDER), "form_5")
	_trigger(0.0)
	assert_eq(_pad(JOY_BUTTON_X), "light")


func test_keyboard_and_mouse() -> void:
	assert_eq(_key(KEY_Q), "form_1")
	assert_eq(_key(KEY_V), "form_5")
	assert_eq(_key(KEY_Q, true), "", "holding a key is one press")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	assert_eq(Settings.action_of(click), "parry")
	click.pressed = false
	assert_eq(Settings.action_of(click), "")


func test_labels_follow_the_device() -> void:
	_pad(JOY_BUTTON_X)
	assert_eq(Settings.label("dodge"), "B")
	_key(KEY_J)
	assert_eq(Settings.label("dodge"), "Space")


func test_keys_can_change_places() -> void:
	var before: Dictionary = Settings.keys.duplicate()
	assert_true(Settings.bind_key("form_1", KEY_E))
	assert_eq(_key(KEY_E), "form_1")
	assert_eq(_key(KEY_Q), "form_2", "the one that had the key gets the old one")
	assert_true(Settings.bind_key("light", KEY_J))
	assert_eq(_key(KEY_J), "light")
	assert_false(Settings.bind_key("dodge", KEY_C), "the book keeps its key")
	assert_false(Settings.bind_key("dodge", -MOUSE_BUTTON_WHEEL_UP))
	assert_true(Settings.bind_key("up", KEY_Z))
	assert_true(InputMap.action_get_events("up").any(func(event: InputEvent) -> bool: return event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_Z))
	assert_true(Settings.bind_pad("parry", JOY_BUTTON_B))
	assert_eq(_pad(JOY_BUTTON_LEFT_SHOULDER), "dodge")
	_trigger(1.0)
	assert_eq(_pad(JOY_BUTTON_B), "form_2", "forms have their own set")
	Settings.load_controls()
	assert_eq(Settings.keys["form_1"], KEY_E, "it is remembered")
	Settings.reset_controls()
	assert_eq(Settings.keys, before)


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
