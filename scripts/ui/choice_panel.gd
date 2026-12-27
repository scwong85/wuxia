class_name ChoicePanel
extends Screen
## One of several finds. The fight goes on behind it; whoever walks on without choosing gets the first.

var _choices: Array[Dictionary] = []


func _init() -> void:
	super(Vector2(860, 300))


## Each choice: {title, lines, ink, take: Callable}.
func offer(title: String, line: String, choices: Array[Dictionary]) -> void:
	_choices = choices
	clear()
	words(rows, title, 32, 1.0, PaperTheme.SEAL).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if line != "":
		words(rows, line).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var all: HBoxContainer = row(rows, 14)
	for i: int in choices.size():
		var card: VBoxContainer = slip(all, 0.8)
		words(card, choices[i]["title"], 24, 1.0, choices[i].get("ink", PaperTheme.INK))
		for text: String in choices[i]["lines"]:
			words(card, text, 18)
		button(card, "Take it", pick.bind(i))
	visible = true
	focus_first()


func pick(index: int) -> void:
	if _choices.is_empty():
		return
	var one: Dictionary = _choices[index]
	_choices = []
	visible = false
	get_viewport().gui_release_focus()
	(one["take"] as Callable).call()


## Takes the first, for somebody who has left already.
func settle() -> void:
	while not _choices.is_empty():
		pick(0)


func open() -> bool:
	return not _choices.is_empty()
