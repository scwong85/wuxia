extends GutTest

var arena: Arena
var touch: TouchControls


func before_each() -> void:
	arena = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_until(func() -> bool: return arena.ready_to_play, 5.0)
	Settings._use(false, true)
	touch = arena.hud.find_children("*", "", true, false).filter(func(one: Node) -> bool: return one is TouchControls)[0]
	await wait_process_frames(2)


func after_each() -> void:
	touch.let_go()
	Settings._use(false, false)


func _finger(index: int, at: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	touch._input(event)


func _drag(index: int, at: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = at
	touch._input(event)


func test_buttons_do_not_overlap_and_stay_on_the_screen() -> void:
	for big: float in [0.85, 1.0, 1.15]:
		Settings.keep("touch_size", big)
		for size: Vector2 in [Vector2(1280, 720), Vector2(1200, 554), Vector2(985, 554)]:
			touch.size = size
			touch.arrange()
			for id: String in touch.pads:
				var one: Dictionary = touch.pads[id]
				if id == "near":
					continue
				assert_true(Rect2(Vector2.ZERO, size).grow(-one["r"]).has_point(one["at"]), "%s at %s" % [id, size])
				for other: String in touch.pads:
					if other != id and other != "near":
						assert_gt(one["at"].distance_to(touch.pads[other]["at"]), one["r"] + touch.pads[other]["r"], "%s and %s" % [id, other])
	Settings.keep("touch_size", 1.0)


func test_running_and_striking_with_two_fingers() -> void:
	_finger(0, touch.home, true)
	_drag(0, touch.home + Vector2(60, 0))
	_finger(1, touch.pads["light"]["at"], true)
	assert_gt(Settings.stick().x, 0.7)
	await wait_process_frames(2)
	assert_eq(arena.hero.state, FightState.Kind.ATTACK)
	_finger(0, touch.home, false)
	assert_eq(Settings.stick(), Vector2.ZERO)


func test_a_leap_goes_where_the_finger_is_drawn() -> void:
	arena.auto_play = false
	var before: Vector3 = arena.hero.position
	_finger(2, touch.pads["leap"]["at"], true)
	_drag(2, touch.pads["leap"]["at"] + Vector2(-60, 0))
	await wait_process_frames(3)
	assert_lt(arena.hero.leap_goal.x, before.x - 1.0)
	_finger(2, touch.pads["leap"]["at"], false)
	await wait_process_frames(3)
	assert_not_null(arena.hero.leap)


func test_a_screen_takes_the_buttons_away() -> void:
	_finger(0, touch.home, true)
	_drag(0, touch.home + Vector2(60, 0))
	arena.hud.settings.open("view")
	await wait_process_frames(2)
	assert_false(touch.visible)
	assert_eq(Settings.stick(), Vector2.ZERO)
	for tab: String in SettingsPanel.TABS:
		arena.hud.settings.open(tab)
	arena.hud.settings._read("")
	assert_true(arena.back())
	await wait_process_frames(2)
	assert_true(touch.visible)
	assert_false(arena.back())


func test_the_panel_of_styles_can_always_be_closed() -> void:
	var done: Button = arena.practice.find_child("Done", true, false)
	for way: Callable in [func() -> void: done.pressed.emit(), func() -> void: arena.back(), func() -> void: arena.hud._menu.pressed.emit()]:
		arena.practice.visible = true
		await wait_process_frames(3)
		assert_true(arena.hud.busy())
		assert_true(arena.get_viewport().get_visible_rect().encloses(done.get_global_rect()), "in sight")
		way.call()
		assert_false(arena.practice.visible)
		assert_false(arena.hud.busy(), "and no menu is left open")


# --- Fingers as a phone sends them: through the whole of the game, with the click that the engine makes of the first one

func _real(index: int, at: Vector2, down: bool, cancelled: bool = false) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = arena.get_viewport().get_screen_transform() * at
	event.pressed = down
	event.canceled = cancelled
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## How many blows begin in this time.
func _blows(seconds: float) -> int:
	var seen: Array[int] = [0]
	var count: Callable = func(who: Fighter, _move: Dictionary) -> void: seen[0] += int(who == arena.hero)
	Events.began_form.connect(count)
	await wait_process_frames(roundi(seconds * 60.0))
	Events.began_form.disconnect(count)
	return seen[0]


func test_one_tap_while_running_is_one_blow() -> void:
	_real(0, touch.home, true)
	_real(1, touch.pads["light"]["at"], true)
	await wait_process_frames(4)
	_real(1, touch.pads["light"]["at"], false)
	assert_false(Settings.light_held(), "the thumb on the stick is no attack")
	await wait_process_frames(30)
	assert_eq(await _blows(2.0), 0, "nobody presses the attack")
	_real(0, touch.home, false)


func test_holding_goes_on_until_the_finger_is_gone() -> void:
	for way: String in ["lifted", "cancelled", "focus"]:
		_real(0, touch.home, true)
		_real(1, touch.pads["light"]["at"], true)
		assert_gt(await _blows(2.0), 2, way)
		match way:
			"lifted":
				_real(1, touch.pads["light"]["at"], false)
			"cancelled":
				_real(1, touch.pads["light"]["at"], false, true)
			"focus":
				get_window().propagate_notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		assert_false(Settings.light_held(), way)
		await wait_process_frames(30)
		assert_eq(await _blows(1.0), 0, way)
		_real(1, touch.pads["light"]["at"], false)
		_real(0, touch.home, false)


func test_a_finger_whose_end_was_never_told_holds_nothing_for_ever() -> void:
	_real(1, touch.pads["light"]["at"], true)
	assert_true(Settings.light_held())
	_real(1, touch.pads["dodge"]["at"], true)  # the same number again: it must have been lifted
	assert_false(Settings.light_held())
	_real(1, touch.pads["dodge"]["at"], false)


func test_the_second_of_two_fingers_still_holds_the_attack() -> void:
	_real(1, touch.pads["light"]["at"], true)
	_real(2, touch.pads["light"]["at"], true)
	_real(1, touch.pads["light"]["at"], false)
	assert_true(Settings.light_held())
	_real(2, touch.pads["light"]["at"], false)
	assert_false(Settings.light_held())


func test_a_mouse_button_still_holds_the_attack() -> void:
	Settings._use(false, false)
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		Input.parse_input_event(click)
		Input.flush_buffered_events()
		assert_eq(Settings.light_held(), down)
