class_name TalkPanel
extends Screen
## Somebody speaks to the hero: a name, what they say, and answers to choose from.

const LEAST: float = 130.0
const EDGES: float = 56.0  ## room above and below the words, with the line for a controller

var _closing: Callable


func _init() -> void:
	super(Vector2(760, 300))


## `answers`: text on the button -> what it does. Without any there is one to go on. `closing` is called once it is over.
func say(who: String, text: String, answers: Dictionary[String, Callable] = {}, closing: Callable = Callable()) -> void:
	_closing = closing
	clear()
	if who != "":
		words(rows, who, 26, 1.0, PaperTheme.SEAL)
	words(rows, text, 22)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	rows.add_child(list)
	for answer: String in answers:
		button(list, answer, answers[answer])
	if answers.is_empty():
		button(list, "Go on", cancel)
	(list.get_child(0) as Button).set_meta("first", true)
	visible = true


## Closes without what would have come after it.
func hush() -> void:
	_closing = Callable()
	cancel()


## Low on the screen, so that whoever speaks can be seen. As tall as the words need, so that every answer is in sight.
func _process(delta: float) -> void:
	super(delta)
	if visible:
		var room: float = get_viewport_rect().size.y / scale.y - 28.0 - EDGES
		_scroll.custom_minimum_size.y = minf(maxf(rows.get_combined_minimum_size().y, LEAST), room)
		reset_size()
		position.y = maxf(get_viewport_rect().size.y - size.y * scale.y - 14.0, 0.0)


func open() -> bool:
	return visible


func cancel() -> void:
	if not visible:
		return
	visible = false
	get_viewport().gui_release_focus()
	var then: Callable = _closing
	_closing = Callable()
	if then.is_valid():
		then.call()
