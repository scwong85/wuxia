class_name Screen
extends PanelContainer
## A large sheet of paper over the game with rows to read and buttons to press. Ledger, TitlePanel and ChoicePanel build on it.

var rows: VBoxContainer
var _size: Vector2


func _init(size_wanted: Vector2 = Vector2(980, 600)) -> void:
	_size = size_wanted
	theme = PaperTheme.make(19)
	add_theme_stylebox_override("panel", PaperTheme.card(0.96))
	visible = false
	add_to_group("screens")
	add_to_group("over")


## Empties the sheet. What is added afterwards scrolls when it is too long.
func clear() -> VBoxContainer:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = _size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	scroll.add_child(rows)
	return rows


func _process(_delta: float) -> void:
	if visible:
		var view: Vector2 = get_viewport_rect().size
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
	var look: StyleBoxFlat = PaperTheme.card(solid)
	look.bg_color = Color(0.90, 0.87, 0.79, solid)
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


## Puts the controller on the first button.
func focus_first() -> void:
	if not Settings.on_pad:
		return
	for one: Node in find_children("*", "Button", true, false):
		if not (one as Button).disabled:
			(one as Button).grab_focus()
			return


static func grade_ink(item: Dictionary) -> Color:
	return Color(str(StyleData.gear()["grades"][int(item["grade"])]["ink"]))


static func art_name(id: String) -> String:
	var about: Dictionary = StyleData.inner(id) if StyleData.inners().has(id) else StyleData.load_style(id)
	return "%s  %s" % [about["name"], about["english"]]
