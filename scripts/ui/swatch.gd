class_name Swatch
extends Control
## A drop of colour on a button.

var ink: Color


func _init() -> void:
	custom_minimum_size = Vector2(24, 24)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_circle(Vector2(12, 12), 12.0, PaperTheme.PAPER, true, -1.0, true)
	draw_circle(Vector2(12, 12), 10.5, ink, true, -1.0, true)
