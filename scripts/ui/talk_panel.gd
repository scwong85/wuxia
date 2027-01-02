class_name TalkPanel
extends Screen
## Somebody speaks to the hero: a name, what they say, and answers to choose from.

enum Kind { PERSON, HERO, PAPER }  ## who speaks: somebody, the hero on the other side of the box, or nobody, because it is read from paper

const LEAST: float = 130.0
const EDGES: float = 56.0  ## room above and below the words, with the line for a controller

const WIDE: float = 760.0  ## the box, when there is room
const OVER: float = 46.0  ## so much of a face lies over the edge of the box
const SHORE: float = 24.0  ## nothing of a face is nearer to the edge of the screen

var hero: Callable  ## tells the portrait of whoever answers
var _closing: Callable
var _speaker: Portrait
var _listener: Portrait


func _init() -> void:
	super(Vector2(760, 300))


## `answers`: text on the button -> what it does. Without any there is one to go on. `closing` is called once it is over.
func say(who: String, text: String, answers: Dictionary[String, Callable] = {}, closing: Callable = Callable(), kind: Kind = Kind.PERSON) -> void:
	_closing = closing
	clear()
	_speaker = _portrait()
	_listener = _portrait()
	var seen: PackedStringArray = Portrait.of(who, text) if kind == Kind.PERSON else PackedStringArray()
	if kind == Kind.HERO and hero.is_valid():
		_listener.face(hero.call(), Portrait.mood_of(text))
	if not seen.is_empty():
		_speaker.face(seen[0], seen[1])
		if not answers.is_empty() and hero.is_valid():
			_listener.face(hero.call())
	if who != "":
		words(rows, who, 26, 1.0, PaperTheme.SEAL).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if kind == Kind.HERO else HORIZONTAL_ALIGNMENT_LEFT
	if kind == Kind.PAPER:
		words(slip(rows, 1.0), text, 27).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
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


func _portrait() -> Portrait:
	var made: Portrait = Portrait.new()
	made.top_level = true  # beside the box and a little over it, where no container moves it
	made.visible = false
	add_child(made)
	return made


## Closes without what would have come after it.
func hush() -> void:
	_closing = Callable()
	cancel()


## Low on the screen, so that whoever speaks can be seen. As tall as the words need, so that every answer is in sight.
func _process(delta: float) -> void:
	super(delta)
	if visible:
		var view: Vector2 = get_viewport_rect().size
		var left: float = 0.0
		var right: float = 0.0
		if _speaker.who != "":
			left = minf(230.0 if Settings.on_touch else 280.0, view.y * 0.42)
			right = minf(170.0, view.y * 0.3) if _listener.who != "" else 0.0
			if _room(view.x, left, right) < 560.0:  # the words come first
				right = 0.0
			if _room(view.x, left, right) < 500.0:
				left = 150.0
			if _room(view.x, left, right) < 400.0:
				left = 0.0
		elif _listener.who != "":  # the hero speaks
			right = minf(230.0 if Settings.on_touch else 280.0, view.y * 0.42)
			if _room(view.x, left, right) < 500.0:
				right = 150.0
			if _room(view.x, left, right) < 400.0:
				right = 0.0
		var margins: MarginContainer = _scroll.get_parent()
		margins.add_theme_constant_override("margin_left", 14 + int(OVER if left > 0.0 else 0.0))
		margins.add_theme_constant_override("margin_right", 14 + int(OVER if right > 0.0 else 0.0))
		_scroll.custom_minimum_size.x = minf(WIDE, _room(view.x, left, right)) - 28.0 - (OVER if left > 0.0 else 0.0) - (OVER if right > 0.0 else 0.0) if left + right > 0.0 else WIDE - 28.0
		var room: float = get_viewport_rect().size.y / scale.y - 28.0 - EDGES
		_scroll.custom_minimum_size.y = minf(maxf(rows.get_combined_minimum_size().y, LEAST), room)
		reset_size()
		position.y = maxf(view.y - size.y * scale.y - 14.0, 0.0)
		position.x = floorf((view.x - size.x * scale.x + maxf(left - OVER, 0.0) - maxf(right - OVER, 0.0)) * 0.5)
		_place(_speaker, left, position.x + OVER - left)
		_place(_listener, right, position.x + size.x * scale.x - OVER)


static func _room(wide: float, left: float, right: float) -> float:
	return wide - SHORE * 2.0 - maxf(left - OVER, 0.0) - maxf(right - OVER, 0.0)


func _place(one: Portrait, side: float, x: float) -> void:
	one.visible = side > 0.0 and one.who != ""
	one.size = Vector2(side, side)
	one.position = Vector2(x, position.y + size.y * scale.y - side)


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
