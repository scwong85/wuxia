class_name PracticePanel
extends PanelContainer
## For the training ground: choose 内功, both styles and the mastery of each freely, and read what each does and how it is used, see ArtGuide.

const INNER: int = 2

var _arena: Stage
var _scroll: ScrollContainer = ScrollContainer.new()
var _both: HBoxContainer = HBoxContainer.new()
var _pages: VBoxContainer
var _list: VBoxContainer
var _shown: int = 0  ## the weapon whose style is explained; 2 is the 内功
var _about: Label
var _level: int = 1
var _points: Dictionary[String, int] = {}


func _init(arena: Stage) -> void:
	_arena = arena
	visible = false
	add_to_group("menus")


func _ready() -> void:
	theme = PaperTheme.make(17)
	add_theme_stylebox_override("panel", PaperTheme.card(0.95))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column: VBoxContainer = VBoxContainer.new()
	add_child(column)
	# Outside the part that scrolls, so the way out is always in sight.
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	var title: Label = Label.new()
	title.text = "内功 and styles.  Every choice counts at once."
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var done: Button = Button.new()
	done.name = "Done"
	done.text = "Done"
	done.focus_mode = Control.FOCUS_NONE
	done.custom_minimum_size = Vector2(170, 52)
	done.add_theme_color_override("font_color", PaperTheme.PAPER)
	done.add_theme_color_override("font_hover_color", PaperTheme.PAPER)
	done.add_theme_color_override("font_pressed_color", PaperTheme.PAPER)
	var seal: StyleBoxFlat = StyleBoxFlat.new()
	seal.bg_color = PaperTheme.SEAL
	seal.set_corner_radius_all(6)
	for state: String in ["normal", "hover", "pressed"]:
		done.add_theme_stylebox_override(state, seal)
	# On the press: a finger that slides before it lifts still closes it.
	done.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	done.pressed.connect(func() -> void: visible = false)
	top.add_child(done)
	_scroll.scroll_deadzone = 14
	column.add_child(_scroll)
	_both.add_theme_constant_override("separation", 26)
	_scroll.add_child(_both)
	_both.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_fit)
	_pages = VBoxContainer.new()
	_pages.custom_minimum_size.x = 340
	_both.add_child(_pages)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 620
	_list.add_theme_constant_override("separation", 3)
	_both.add_child(_list)
	Settings.device_changed.connect(_refresh)
	Settings.view_changed.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


## As high as its content, or as the screen; then it scrolls.
func _fit() -> void:
	if not is_inside_tree():
		return
	position = Vector2(16, 8 if Settings.on_touch else 90)
	_list.custom_minimum_size.x = clampf(get_viewport_rect().size.x - 560.0, 330.0, 620.0)
	var wanted: Vector2 = _both.get_combined_minimum_size()
	_scroll.custom_minimum_size = Vector2(wanted.x + 14.0, minf(wanted.y, get_viewport_rect().size.y - position.y - 104.0))
	reset_size.call_deferred()


func cancel() -> void:
	visible = false


## Only while it can be seen: a hero on a journey may carry one weapon, and none of this is for them.
func _refresh() -> void:
	if not visible:
		return
	for old: Node in _pages.get_children():
		_pages.remove_child(old)
		old.queue_free()
	var hero: Fighter = _arena.hero
	var inners: Array = [""] + StyleData.inners().keys()
	_choice("内功", inners.map(func(id: String) -> String: return "none" if id == "" else str(StyleData.inner(id)["name"])),
		inners.find(hero.build.inner), func(i: int) -> void: change(inners[i], hero.build.inner_tier))
	_choice("", Array(Build.TIERS), hero.build.inner_tier, func(i: int) -> void: change(hero.build.inner, i))
	if hero.build.inner != "" and hero.build.inner_tier >= Ways.INNER_TIER:
		_choice("  变招", _names(hero.build.about()["ways"]), hero.build.inner_way + 1, func(i: int) -> void:
			hero.build.inner_way = i - 1
			_relearn())
	var styles: Array = Array(StyleData.player_styles())
	for place: int in hero.styles.size():
		_choice(Words.say("Weapon %d") % (place + 1), styles.map(func(id: String) -> String:
			return str(StyleData.load_style(id)["name"])),
			styles.find(hero.styles[place]["id"]), func(i: int) -> void:
				hero.arm(place, styles[i])
				_arena.present()
				_refresh())
		var id: String = hero.styles[place]["id"]
		_choice("", Array(Build.TIERS), hero.build.tier_of(id), func(i: int) -> void: train(id, i))
		var picks: Array = hero.build.ways.get_or_add(id, Ways.tidy(null))
		for at: int in hero.build.tier_of(id):
			if not Ways.pair(hero.styles[place], at).is_empty():
				_choice(Words.say("  变招 %d") % (at + 1), _names(Ways.pair(hero.styles[place], at)), int(picks[at]) + 1, func(i: int) -> void:
					picks[at] = i - 1
					_relearn())
	var levels: Array = [1, 10, 20, 30]
	_choice("Level", levels, levels.find(_level), func(i: int) -> void: grow(levels[i], _points))
	var steps: Array = [0, 10, 20, 30, 40]
	for id: String in Attributes.ids():
		_choice(StyleData.attributes()[id]["name"], steps, steps.find(_points.get(id, 0)), func(i: int) -> void:
			var next: Dictionary[String, int] = _points.duplicate()
			next[id] = steps[i]
			grow(_level, next))
	if _arena is Arena and not Party.together():
		var wards: Array = ["none", "甲", "罡"]
		_choice("Dummies' ward", wards, _arena.foes[0].ward, func(i: int) -> void:
			(_arena as Arena).ward_all(i as Damage.Ward)
			_refresh())
	var free: CheckButton = CheckButton.new()
	free.text = "No waiting for 强 and 绝"
	free.focus_mode = Control.FOCUS_NONE
	free.button_pressed = hero.kit.free
	free.toggled.connect(func(on: bool) -> void: hero.kit.free = on)
	_pages.add_child(free)
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size.x = 340
	var lines: PackedStringArray = []
	for id: String in _points:
		for i: int in Attributes.reached(_points[id]):
			var feat: Dictionary = StyleData.attributes()[id]["feats"][i]
			lines.append("%s: %s" % [feat["name"], feat["about"]])
	_about.text = "\n".join(lines)
	_pages.add_child(_about)
	_list_forms()
	_fit.call_deferred()


## Another 内功, or another tier of it. The styles stay as they are.
func change(inner: String, tier: int) -> void:
	var build: Build = Build.new()
	build.inner = inner
	build.inner_tier = tier
	build.style_tiers = _arena.hero.build.style_tiers
	build.extra = _arena.hero.build.extra
	build.feats = _arena.hero.build.feats
	build.ways = _arena.hero.build.ways
	if tier > 0 and inner != "":
		build.kept[inner] = float(tier) / Build.TOP
	_arena.hero.learn(build)
	_arena.present()
	_refresh()


## Another level and other attributes, as many as you like.
func grow(level: int, points: Dictionary[String, int]) -> void:
	_level = level
	_points = points
	var build: Build = _arena.hero.build
	build.extra = Attributes.gives(level, points)
	build.feats = Attributes.feats(points)
	_arena.hero.learn(build, Attributes.life(build.extra))
	_arena.present()
	_refresh()


func train(style: String, tier: int) -> void:
	_arena.hero.build.style_tiers[style] = tier
	_relearn()


func _relearn() -> void:
	_arena.hero.learn(_arena.hero.build)
	_arena.present()
	_refresh()


static func _names(ways: Array) -> Array:
	return ["none"] + ways.map(func(way: Dictionary) -> String: return str(way["name"]))


func _choice(text: String, options: Array, chosen: int, pick: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var words: Label = Label.new()
	words.text = text if text != "" else "  mastery"
	words.custom_minimum_size.x = 90
	row.add_child(words)
	var list: OptionButton = OptionButton.new()
	list.focus_mode = Control.FOCUS_NONE
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option: Variant in options:
		list.add_item(str(option))
	list.select(chosen)
	if text == "内功":
		list.set_meta("first", true)
	# The list is rebuilt after a choice, so it has to finish its own signal first.
	list.item_selected.connect(pick, CONNECT_DEFERRED)
	row.add_child(list)
	_pages.add_child(row)


func _list_forms() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var tabs: HBoxContainer = HBoxContainer.new()
	_list.add_child(tabs)
	var build: Build = _arena.hero.build
	var names: Array = _arena.hero.styles.map(func(style: Dictionary) -> String: return style["name"])
	if _shown == INNER and build.inner == "" or _shown != INNER and _shown >= names.size():
		_shown = 0
	if build.inner != "":
		names.resize(INNER)
		names.append(build.about()["name"])
	for place: int in names.size():
		if names[place] == null:
			continue
		var tab: Button = Button.new()
		tab.name = "Tab%d" % place
		tab.text = names[place]
		tab.modulate.a = 1.0 if place == _shown else 0.55
		tab.pressed.connect(func() -> void:
			_shown = place
			_list_forms()
			_scroll.scroll_vertical = 0, CONNECT_DEFERRED)
		tabs.add_child(tab)
	var id: String = build.inner if _shown == INNER else str(_arena.hero.styles[_shown]["id"])
	var opts: Dictionary = {"tier": build.inner_tier if _shown == INNER else build.tier_of(id), "ways": build.ways.get(id, []), "way": build.inner_way, "inner": build.inner,
		"known": null, "styles": Array(StyleData.player_styles())}
	if _shown != INNER:
		opts["show"] = func(move: String) -> void: perform(_shown, move)
	ArtGuide.show_art(_list, id, opts)
	if _shown != INNER:
		Screen.words(_list, "With every style", 21, 1.0, PaperTheme.SEAL)
		_entry("Perfect dash", Settings.label("dodge"), "Dash as the ring closes. The enemy stumbles, and 强 is ready at once.")
		_entry("Swap weapon", Settings.label("swap"), "The other weapon has its own 强 and 绝. Your first hit after a swap is 30% stronger.")
	for one: Node in _list.find_children("*", "Button", true, false):
		(one as Button).focus_mode = Control.FOCUS_NONE


func _entry(name_of_it: String, button: String, hint: String) -> void:
	var row: HBoxContainer = Screen.row(_list, 10)
	Screen.plain(row, name_of_it, 18)
	Screen.plain(row, button, 17, 0.65)
	Screen.words(row, hint, 17, 0.9)


## Lets the hero demonstrate a move, free of charge.
func perform(place: int, move: String) -> void:
	var hero: Fighter = _arena.hero
	if hero.busy():
		return
	if hero.slot != place:
		hero.swap()
	hero.begin(move, Vector3(1, 0, 0.3))
