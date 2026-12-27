class_name TurnHint
extends CanvasLayer
## Asks for landscape when a phone is held upright, where the game would be tiny.

var _cover: ColorRect = ColorRect.new()


func _ready() -> void:
	layer = 50
	_cover.color = PaperTheme.PAPER
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text: Label = Label.new()
	text.text = "Please turn your\nphone sideways"
	text.add_theme_font_size_override("font_size", 90)
	text.add_theme_color_override("font_color", PaperTheme.INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(text)
	add_child(_cover)
	get_viewport().size_changed.connect(_check)
	Settings.view_changed.connect(_check)
	_check()


func _check() -> void:
	if not is_inside_tree():
		return
	var room: Vector2 = get_viewport().get_visible_rect().size
	_cover.visible = Settings.on_touch and room.y > room.x * 1.05
