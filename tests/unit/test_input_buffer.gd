extends GutTest

var buffer: InputBuffer
var any: Callable = func(_action: String) -> bool: return true
var none: Callable = func(_action: String) -> bool: return false


func before_each() -> void:
	buffer = InputBuffer.new()


func test_an_early_press_waits_150_ms() -> void:
	buffer.press("light", 1.0)
	assert_eq(buffer.take(1.1, none), "")
	assert_eq(buffer.take(1.15, any), "light")
	assert_eq(buffer.take(1.15, any), "", "a press works once")
	buffer.press("light", 2.0)
	assert_eq(buffer.take(2.16, any), "", "too old")


func test_swap_then_attack_keep_their_order() -> void:
	buffer.press("swap", 1.0)
	buffer.press("light", 1.05)
	assert_eq(buffer.take(1.1, any), "swap")
	assert_eq(buffer.take(1.1, any), "light")


func test_mashing_counts_once() -> void:
	for i: int in 5:
		buffer.press("light", 1.0 + i * 0.02)
	assert_eq(buffer.take(1.1, any), "light")
	assert_eq(buffer.take(1.1, any), "")


func test_a_blocked_action_does_not_hold_up_another() -> void:
	buffer.press("light", 1.0)
	buffer.press("dodge", 1.02)
	assert_eq(buffer.take(1.05, func(action: String) -> bool: return action == "dodge"), "dodge")
	assert_eq(buffer.take(1.05, any), "light")
