class_name PaperTheme
## The look of every panel: ink on a slip of paper.

const INK: Color = Color(0.13, 0.12, 0.14)
const PAPER: Color = Color(0.97, 0.95, 0.9)
const SEAL: Color = Color(0.70, 0.22, 0.15)  ## red: something waits for the player
const PAGE: Color = Color("#ebe3d1")  ## what cards lie on
const CARD: Color = Color("#faf6eb")
const LINE: Color = Color("#c9bea5")
const GOOD: Color = Color("#23633f")
const BAD: Color = Color("#a02d1c")
const INKS: PackedStringArray = ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]


static func make(size: int = 19) -> Theme:
	var look: Theme = Theme.new()
	look.default_font_size = size
	for kind: String in ["Label", "Button", "CheckButton", "OptionButton", "LineEdit"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			look.set_color(state, kind, INK)
	for kind: String in ["Button", "OptionButton"]:
		look.set_color("font_disabled_color", kind, Color(INK, 0.42))
		for state: String in ["normal", "hover", "pressed"]:
			look.set_stylebox(state, kind, edged(Color.WHITE if state == "hover" else CARD, Color(INK, 0.5)))
		look.set_stylebox("focus", kind, ring())
		look.set_stylebox("disabled", kind, edged(Color(CARD, 0.3), Color(INK, 0.15)))
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		look.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	look.set_stylebox("normal", "LineEdit", card(1.0))
	for kind: String in ["CheckButton", "LineEdit", "HSlider"]:
		look.set_stylebox("focus", kind, ring())
	look.set_color("caret_color", "LineEdit", INK)
	look.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	look.set_stylebox("panel", "PanelContainer", card(0.85))
	return look


static func font() -> Font:
	var look: Theme = ThemeDB.get_project_theme()
	return look.default_font if look != null and look.default_font != null else ThemeDB.fallback_font


static func card(solid: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = Color(PAPER, solid)
	made.set_corner_radius_all(6)
	made.set_content_margin_all(10)
	return made


## Around what the controller is on.
static func ring() -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.draw_center = false
	made.border_color = Color(0.10, 0.36, 0.38)
	made.set_border_width_all(3)
	made.set_corner_radius_all(8)
	made.set_expand_margin_all(3)
	return made


## A card with a line around it. `side` paints its left edge, for a grade or a school.
static func edged(fill: Color, line: Color, side: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.border_color = line
	made.set_border_width_all(1)
	made.set_corner_radius_all(5)
	made.set_content_margin_all(9)
	if side.a > 0.0:
		made.border_color = side
		made.set_border_width_all(0)
		made.border_width_left = 6
		made.content_margin_left = 15
	return made


## Red like a seal: this waits for the player.
static func stand_out(one: Button) -> void:
	_fill(one, SEAL)


## Dark ink: the main thing to do here, or what is chosen now.
static func main(one: Button) -> void:
	_fill(one, INK)


static func _fill(one: Button, ink: Color) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		one.add_theme_stylebox_override(state, edged(ink.lightened(0.12 if state == "hover" else 0.0), ink))
	one.add_theme_stylebox_override("disabled", edged(Color(ink, 0.45), Color.TRANSPARENT))
	one.add_theme_color_override("font_disabled_color", PAPER)
	for state: String in INKS:
		one.add_theme_color_override(state, PAPER)


## A tab on the dark bar. The open one has the colour of the page, a red edge and larger letters.
static func tab(one: Button, open: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var look: StyleBoxFlat = StyleBoxFlat.new()
		look.bg_color = PAGE if open else INK.lightened(0.12) if state == "hover" else Color.TRANSPARENT
		look.corner_radius_top_left = 6
		look.corner_radius_top_right = 6
		look.set_content_margin_all(8)
		look.content_margin_left = 18
		look.content_margin_right = 18
		look.border_width_top = 5
		look.border_color = SEAL if open else Color.TRANSPARENT
		one.add_theme_stylebox_override(state, look)
	for state: String in INKS:
		one.add_theme_color_override(state, INK if open else Color("#d8d1c4"))
	one.add_theme_font_size_override("font_size", 23 if open else 19)
	one.add_theme_stylebox_override("focus", _bright_ring())


static func _bright_ring() -> StyleBoxFlat:
	var made: StyleBoxFlat = ring()
	made.border_color = Color("#8fd3d3")
	made.set_expand_margin_all(-3)
	return made
