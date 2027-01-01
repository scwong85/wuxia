class_name SignGauge
## What the small rule of a style has gathered, drawn around its 强: a dot for each step, and a thin ring for what runs out.
## It is gold while the style is 相合 with the 内功.

const GOLD: Color = Color(0.80, 0.56, 0.14)


## A move that has been cut out: the button is a blank piece of paper.
static func blank(on: CanvasItem, at: Vector2, r: float) -> void:
	on.draw_set_transform(at, 0.12)
	on.draw_rect(Rect2(Vector2(-r, -r) * 0.78, Vector2(r, r) * 1.56), PaperTheme.PAPER)
	on.draw_rect(Rect2(Vector2(-r, -r) * 0.78, Vector2(r, r) * 1.56), Color(PaperTheme.SEAL, 0.75), false, 2.0)
	on.draw_set_transform(Vector2.ZERO)


static func draw(on: CanvasItem, at: Vector2, r: float, what: Signature) -> void:
	if what == null:
		return
	var ink: Color = GOLD if what.chimes() else PaperTheme.INK
	if what.stored() > 0.0:
		on.draw_arc(at, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * what.stored(), 36, Color(ink, 0.9), 2.5, true)
	var most: int = what.most()
	for i: int in most:
		var spot: Vector2 = at + Vector2.UP.rotated((i - (most - 1) * 0.5) * 0.36) * (r + 14.0)
		on.draw_circle(spot, 5.0, Color(PaperTheme.PAPER, 0.85), true, -1.0, true)
		on.draw_circle(spot, 4.0 if i < what.marks() else 1.8, Color(ink, 1.0 if i < what.marks() else 0.5), true, -1.0, true)
