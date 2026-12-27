class_name Screen
extends PanelContainer
## A large sheet of paper over the game with rows to read and buttons to press. Ledger, TitlePanel and ChoicePanel build on it.

var rows: VBoxContainer
var full: bool = false  ## it takes the whole window
var _size: Vector2
var _frame: VBoxContainer
var _scroll: ScrollContainer


func _init(size_wanted: Vector2 = Vector2(980, 600)) -> void:
	_size = size_wanted
	theme = PaperTheme.make(19)
	var page: StyleBoxFlat = PaperTheme.edged(PaperTheme.PAGE, PaperTheme.LINE)
	page.set_content_margin_all(0)
	add_theme_stylebox_override("panel", page)
	visible = false
	add_to_group("screens")
	add_to_group("over")
	add_to_group("menus")


## Empties the sheet. What is added to `rows` afterwards scrolls when it is too long.
func clear() -> VBoxContainer:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_frame = VBoxContainer.new()
	_frame.add_theme_constant_override("separation", 0)
	add_child(_frame)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	_scroll = scroller(_with_room(_frame))
	if not full:
		_scroll.custom_minimum_size = _size - Vector2(28, 28)
	_scroll.add_child(rows)
	return rows


## Room around a page. Below, a controller needs a line for its hints.
static func _with_room(parent: Node) -> MarginContainer:
	var made: MarginContainer = MarginContainer.new()
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		made.add_theme_constant_override("margin_" + side, 40 if side == "bottom" and Settings.on_pad else 14)
	parent.add_child(made)
	return made


static func scroller(parent: Node) -> ScrollContainer:
	var made: ScrollContainer = ScrollContainer.new()
	made.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	made.follow_focus = true
	made.scroll_deadzone = 12
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


## Columns that fill the page, in place of the rows that scroll.
func columns(gap: int = 16) -> HBoxContainer:
	var place: Node = _scroll.get_parent()
	place.remove_child(_scroll)
	_scroll.queue_free()
	var made: HBoxContainer = HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	place.add_child(made)
	return made


## A column that scrolls by itself, with `share` of the width.
static func column(parent: Node, share: float = 1.0, gap: int = 10) -> VBoxContainer:
	var place: ScrollContainer = scroller(parent)
	place.size_flags_stretch_ratio = share
	var made: VBoxContainer = VBoxContainer.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	made.add_theme_constant_override("separation", gap)
	place.add_child(made)
	return made


## The dark bar with the pages. `marks` says on which of them something waits, and how much.
func tab_bar(tabs: Dictionary[String, String], open_now: String, action: Callable, closing: Callable, marks: Dictionary[String, int] = {}) -> void:
	var bar_of_it: PanelContainer = PanelContainer.new()
	var dark: StyleBoxFlat = StyleBoxFlat.new()
	dark.bg_color = PaperTheme.INK
	dark.content_margin_left = 10
	dark.content_margin_right = 10
	dark.content_margin_top = 5
	bar_of_it.add_theme_stylebox_override("panel", dark)
	_frame.add_child(bar_of_it)
	_frame.move_child(bar_of_it, 0)
	var line: HBoxContainer = row(bar_of_it, 4)
	for id: String in tabs:
		var here: Button = button(line, tabs[id], action.bind(id))
		here.size_flags_vertical = Control.SIZE_SHRINK_END
		here.custom_minimum_size.y = 50
		here.set_meta("tab", true)
		PaperTheme.tab(here, id == open_now)
		if marks.get(id, 0) > 0:
			here.text += "      "
			Badge.pin(here, marks[id], Vector2(-26, 26))
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(space)
	var away: Button = button(line, "Close", closing)
	away.custom_minimum_size.y = 50
	away.set_meta("tab", true)
	PaperTheme.tab(away, false)


func _process(_delta: float) -> void:
	if visible:
		var view: Vector2 = get_viewport_rect().size
		if full:
			# Never smaller than the sheet was made for; on a small window it shrinks as a whole.
			scale = Vector2.ONE * minf(1.0, minf(view.x / _size.x, view.y / _size.y))
			position = Vector2.ZERO
			size = view / scale
			return
		scale = Vector2.ONE * minf(1.0, minf(view.x / (size.x + 16.0), view.y / (size.y + 16.0)))
		position = ((view - size * scale) * 0.5).floor()


static func words(parent: Node, text: String, size_of_it: int = 19, there: float = 1.0, ink: Color = PaperTheme.INK) -> Label:
	var made: Label = Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.add_theme_font_size_override("font_size", size_of_it)
	made.add_theme_color_override("font_color", ink)
	made.modulate.a = there
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func row(parent: Node, gap: int = 12) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


## A slip of paper of its own.
static func slip(parent: Node, solid: float = 0.6) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	var look: StyleBoxFlat = PaperTheme.edged(Color(PaperTheme.CARD, maxf(solid, 0.7)), PaperTheme.LINE)
	look.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", look)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # so that a finger can move the page
	parent.add_child(card)
	var made: VBoxContainer = VBoxContainer.new()
	made.add_theme_constant_override("separation", 4)
	card.add_child(made)
	return made


## The buttons rebuild their screen, so they act after their own signal has ended.
static func button(parent: Node, text: String, action: Callable, enabled: bool = true) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.custom_minimum_size.y = 48.0 if Settings.on_touch else 0.0
	made.disabled = not enabled
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.pressed.connect(action, CONNECT_DEFERRED)
	parent.add_child(made)
	return made


## The one thing that matters most here, in dark ink.
static func main_button(parent: Node, text: String, action: Callable, enabled: bool = true) -> Button:
	var made: Button = button(parent, text, action, enabled)
	PaperTheme.main(made)
	return made


## One of a few: dark when it is the present one.
static func option(parent: Node, text: String, action: Callable, chosen: bool, enabled: bool = true) -> Button:
	var made: Button = button(parent, text, action, enabled)
	if chosen:
		PaperTheme.main(made)
	return made


## A card that is a button. What it shows goes into the box that comes back; `of(box)` is the button.
static func tile(parent: Node, called: String, action: Callable, wide: Vector2, side: Color = Color.TRANSPARENT) -> VBoxContainer:
	var made: Button = button(parent, "", action)
	made.name = called
	made.custom_minimum_size = wide
	made.clip_contents = true
	made.size_flags_vertical = Control.SIZE_FILL
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed"]:
		var look: StyleBoxFlat = PaperTheme.edged(Color.WHITE if state == "hover" else PaperTheme.CARD, PaperTheme.LINE, side)
		made.add_theme_stylebox_override(state, look)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 14
	box.offset_top = 6
	box.offset_right = -8
	made.add_child(box)
	return box


static func of(box: VBoxContainer) -> Button:
	return box.get_parent() as Button


## Words on one line that take only the room they need: beside others a label that may wrap gives way until one letter is left.
static func plain(parent: Node, text: String, size_of_it: int = 19, there: float = 1.0, ink: Color = PaperTheme.INK) -> Label:
	var made: Label = words(parent, text, size_of_it, there, ink)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	made.size_flags_horizontal = Control.SIZE_FILL
	return made


static func space(parent: Node) -> void:
	var made: Control = Control.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_vertical = Control.SIZE_EXPAND_FILL
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)


static func bar(parent: Node, share: float, ink: Color = PaperTheme.SEAL) -> void:
	var made: ProgressBar = ProgressBar.new()
	made.max_value = 1.0
	made.value = share
	made.show_percentage = false
	made.custom_minimum_size = Vector2(120, 8)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var full: StyleBoxFlat = StyleBoxFlat.new()
	full.bg_color = ink
	made.add_theme_stylebox_override("fill", full)
	var empty: StyleBoxFlat = StyleBoxFlat.new()
	empty.bg_color = Color(PaperTheme.INK, 0.15)
	made.add_theme_stylebox_override("background", empty)
	parent.add_child(made)


static func grade_ink(item: Dictionary) -> Color:
	return Color(str(StyleData.gear()["grades"][int(item["grade"])]["ink"]))


static func art_name(id: String) -> String:
	var about: Dictionary = StyleData.inner(id) if StyleData.inners().has(id) else StyleData.load_style(id)
	return "%s  %s" % [about["name"], about["english"]]
