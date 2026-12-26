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
