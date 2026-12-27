class_name TalkPanel
extends Screen
## Somebody speaks to the hero: a name, what they say, and answers to choose from.

var _closing: Callable


func _init() -> void:
	super(Vector2(760, 220))


## `answers`: text on the button -> what it does. Without any there is one to go on. `closing` is called once it is over.
func say(who: String, text: String, answers: Dictionary[String, Callable] = {}, closing: Callable = Callable()) -> void:
	_closing = closing
	clear()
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
