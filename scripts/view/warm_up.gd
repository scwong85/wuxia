class_name WarmUp
extends CanvasLayer
## The loading screen. Behind it every effect is drawn once, so the browser builds its shaders before the
## fight instead of during the first hit.

signal done

const FRAMES: int = 12

var frame: int = 0
var _marks: InkMarks
var _people: Array[Person] = []
var _strokes: Array[RibbonStroke] = []


func _init(marks: InkMarks, people: Array[Person], strokes: Array[RibbonStroke], view: Vector3) -> void:
	layer = 10
	_marks = marks
	_people = people
	_strokes = strokes
	var paper: ColorRect = ColorRect.new()
	paper.color = Color(0.929, 0.902, 0.839)
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	var words: Label = Label.new()
	words.text = "研墨"
	words.add_theme_font_size_override("font_size", 64)
	words.add_theme_color_override("font_color", Color(0.13, 0.12, 0.14))
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	paper.add_child(words)
	marks.splash(Vector3(0, 1, 0), Vector3(1, 0, 0), 0.0, Color.WHITE)
	marks.stain(Vector3(1, 0, 1), 1.0, 0.0)
	for person: Person in people:
		person.flash_white()
	for stroke: RibbonStroke in strokes:
		stroke.start({"kind": "cut", "width": 0.6, "life": 1.0})
		for i: int in 8:
			stroke.add(Vector3(i * 0.3 - 1.0, 1.0, 0.0), Vector3(i * 0.3 - 1.0, 0.2, 0.0), 0.0)
		stroke.draw(view)
		stroke.finish(0.0)


func _process(_delta: float) -> void:
	frame += 1
	# Every clip runs once as well, and the effects stay young enough to be drawn.
	var clips: PackedStringArray = Person.clips()
	for i: int in _people.size():
		_people[i].play(clips[(frame + i) % clips.size()], 0.0)
		_people[i].tick(0.04)
	_marks.tick(frame * 0.01)
	for stroke: RibbonStroke in _strokes:
		stroke.tick(frame * 0.01)
	if frame < FRAMES:
		return
	_marks.clear()
	for stroke: RibbonStroke in _strokes:
		stroke.tick(INF)
	set_process(false)
	hide()
	queue_free()
	done.emit()
