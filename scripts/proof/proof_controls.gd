class_name ProofControls
## The few actions the proof needs, with the buttons from PLAN.md. Milestone 1 replaces this.


static func register() -> void:
	_action("left", [KEY_A, KEY_LEFT], -1, JOY_AXIS_LEFT_X, -1.0)
	_action("right", [KEY_D, KEY_RIGHT], -1, JOY_AXIS_LEFT_X, 1.0)
	_action("up", [KEY_W, KEY_UP], -1, JOY_AXIS_LEFT_Y, -1.0)
	_action("down", [KEY_S, KEY_DOWN], -1, JOY_AXIS_LEFT_Y, 1.0)
	_action("light", [KEY_J], JOY_BUTTON_X)
	_action("form_3", [KEY_R], JOY_BUTTON_RIGHT_SHOULDER)


static func _action(id: String, keys: Array[Key], button: int, axis: int = -1, way: float = 0.0) -> void:
	if InputMap.has_action(id):
		return
	InputMap.add_action(id, 0.25)
	for key: Key in keys:
		var press: InputEventKey = InputEventKey.new()
		press.physical_keycode = key
		InputMap.action_add_event(id, press)
	if button >= 0:
		var pad: InputEventJoypadButton = InputEventJoypadButton.new()
		pad.button_index = button as JoyButton
		InputMap.action_add_event(id, pad)
	if axis >= 0:
		var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
		stick.axis = axis as JoyAxis
		stick.axis_value = way
		InputMap.action_add_event(id, stick)
