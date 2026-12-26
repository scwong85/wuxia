class_name PracticePanel
extends PanelContainer
## For the training ground: choose 内功, mastery and both styles freely.

var _arena: Arena
var _pages: VBoxContainer
var _about: Label


func _init(arena: Arena) -> void:
	_arena = arena
	visible = false


func _ready() -> void:
	theme = PaperTheme.make(17)
	position = Vector2(16, 90)
	_pages = VBoxContainer.new()
	_pages.custom_minimum_size.x = 380
	add_child(_pages)
	visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for old: Node in _pages.get_children():
		_pages.remove_child(old)
		old.queue_free()
	var hero: Fighter = _arena.hero
	var inners: Array = [""] + StyleData.inners().keys()
	_choice("内功", inners.map(func(id: String) -> String: return "none" if id == "" else "%s  %s" % [StyleData.inner(id)["name"], StyleData.inner(id)["english"]]),
		inners.find(hero.build.inner), func(i: int) -> void: change(inners[i], hero.build.inner_tier))
	_choice("Mastery", Array(Build.TIERS), hero.build.inner_tier, func(i: int) -> void: change(hero.build.inner, i))
	var styles: Array = Array(StyleData.player_styles())
	for place: int in 2:
		_choice("Weapon %d" % (place + 1), styles.map(func(id: String) -> String:
			return "%s  %s" % [StyleData.load_style(id)["name"], StyleData.load_style(id)["english"]]),
			styles.find(hero.styles[place]["id"]), func(i: int) -> void:
				hero.arm(place, styles[i])
				_arena.present()
				_refresh())
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size.x = 380
	var lines: PackedStringArray = []
	if hero.build.inner != "":
		lines.append(hero.build.about()["about"])
		lines.append("Mastered: " + str(hero.build.about()["passiveText"]))
	for style: Dictionary in hero.styles:
		lines.append("%s: %s" % [style["name"], style["about"]])
	_about.text = "\n".join(lines)
	_pages.add_child(_about)


func change(inner: String, tier: int) -> void:
	var build: Build = Build.new()
	build.inner = inner
	build.inner_tier = tier
	for id: String in StyleData.player_styles():
		build.style_tiers[id] = tier
	if tier == Build.TOP and inner != "":
		build.mastered = [inner]
	_arena.hero.learn(build)
	_arena.present()
	_refresh()


func _choice(text: String, options: Array, chosen: int, pick: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var words: Label = Label.new()
	words.text = text
	words.custom_minimum_size.x = 90
	row.add_child(words)
	var list: OptionButton = OptionButton.new()
	list.focus_mode = Control.FOCUS_NONE
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option: String in options:
		list.add_item(option)
	list.select(chosen)
	# The list is rebuilt after a choice, so it has to finish its own signal first.
	list.item_selected.connect(pick, CONNECT_DEFERRED)
	row.add_child(list)
	_pages.add_child(row)
