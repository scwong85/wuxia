class_name PaperTheme
## The look of every panel: ink on a slip of paper.

const INK: Color = Color(0.13, 0.12, 0.14)
const PAPER: Color = Color(0.97, 0.95, 0.9)
const SEAL: Color = Color(0.72, 0.25, 0.18)


static func make(size: int = 19) -> Theme:
	var look: Theme = Theme.new()
	look.default_font_size = size
	for kind: String in ["Label", "Button", "CheckButton", "OptionButton", "LineEdit"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			look.set_color(state, kind, INK)
	for kind: String in ["Button", "OptionButton"]:
		look.set_color("font_disabled_color", kind, Color(INK, 0.42))
		for state: String in ["normal", "hover", "pressed"]:
			look.set_stylebox(state, kind, card(0.95 if state == "hover" else 0.8))
		look.set_stylebox("focus", kind, ring())
		look.set_stylebox("disabled", kind, card(0.4))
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


## The one button that matters most: red like a seal.
static func stand_out(one: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var look: StyleBoxFlat = card(1.0)
		look.bg_color = SEAL.lightened(0.12 if state == "hover" else 0.0)
		one.add_theme_stylebox_override(state, look)
	for ink: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		one.add_theme_color_override(ink, PAPER)
