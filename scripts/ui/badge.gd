class_name Badge
extends Control
## A red mark with a number: so many things wait for the player. Nothing else in the game uses it.

var number: int = 0:
	set(value):
		if value != number:
			number = value
			visible = value > 0
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## On a corner of a button. `off` is measured from its upper right corner.
static func pin(to: Control, how_many: int, off: Vector2 = Vector2(-4, 4)) -> Badge:
	var made: Badge = Badge.new()
	made.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	to.add_child(made)
	made.position += off
	made.number = how_many
	return made


func _draw() -> void:
	draw_circle(Vector2.ZERO, 14.0, PaperTheme.PAPER, true, -1.0, true)
	draw_circle(Vector2.ZERO, 12.0, PaperTheme.SEAL, true, -1.0, true)
	draw_string(PaperTheme.font(), Vector2(-14, 6), str(number) if number < 100 else "99", HORIZONTAL_ALIGNMENT_CENTER, 28, 16, PaperTheme.PAPER)
