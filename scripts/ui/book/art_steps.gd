class_name ArtSteps
extends Control
## The ten levels of an art as ten strokes; the three breakthroughs stand a little higher.

var level: int = 1
var share: float = 0.0
var ink: Color = PaperTheme.INK


func _init() -> void:
	custom_minimum_size = Vector2(150, 20)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var wide: float = (size.x - 9 * 4.0) / 10.0
	for at: int in range(1, Mastery.TOP + 1):
		var high: float = 18.0 if at in Mastery.GATES else 11.0
		var spot: Rect2 = Rect2((at - 1) * (wide + 4.0), 19.0 - high, wide, high)
		draw_rect(spot, Color(ink, 0.12))
		if at <= level or at == level + 1:
			draw_rect(Rect2(spot.position, Vector2(wide * (1.0 if at <= level else share), high)), Color(ink, 1.0 if at <= level else 0.6))
		draw_rect(spot, Color(ink, 0.7), false, 1.0)
