class_name PracticePanel
extends PanelContainer
## For the training ground: choose 内功, mastery and both styles freely, and read what every form does and how to do it.

var _arena: Stage
var _scroll: ScrollContainer = ScrollContainer.new()
var _both: HBoxContainer = HBoxContainer.new()
var _pages: VBoxContainer
var _list: VBoxContainer
var _shown: int = 0  ## the weapon whose forms are listed
var _about: Label


func _init(arena: Stage) -> void:
	_arena = arena
	visible = false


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
	visibility_changed.connect(_refresh)
	_refresh()


## As high as its content, or as the screen; then it scrolls.
func _fit() -> void:
	if not is_inside_tree():
		return
	position = Vector2(16, 8 if Settings.on_touch else 90)
	var wanted: Vector2 = _both.get_combined_minimum_size()
	_scroll.custom_minimum_size = Vector2(wanted.x + 14.0, minf(wanted.y, get_viewport_rect().size.y - position.y - 104.0))
	reset_size.call_deferred()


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
	if hero.kit != null:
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
	if hero.build.inner != "":
		lines.append(hero.build.about()["about"])
		lines.append("Mastered: " + str(hero.build.about()["passiveText"]))
	for style: Dictionary in hero.styles:
		lines.append("%s: %s" % [style["name"], style["about"]])
	_about.text = "\n".join(lines)
	_pages.add_child(_about)
	_list_forms()
	_fit.call_deferred()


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


func _list_forms() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var tabs: HBoxContainer = HBoxContainer.new()
	_list.add_child(tabs)
	for place: int in 2:
		var tab: Button = Button.new()
		tab.text = _arena.hero.styles[place]["name"]
		tab.focus_mode = Control.FOCUS_NONE
		tab.modulate.a = 1.0 if place == _shown else 0.55
		tab.pressed.connect(func() -> void:
			_shown = place
			_list_forms(), CONNECT_DEFERRED)
		tabs.add_child(tab)
	var style: Dictionary = _arena.hero.styles[_shown]
	if _arena.hero.kit != null:
		_list_arts(style)
		return
	_entry("Light chain", Settings.label("light"), "Three quick hits. The chain goes on through a swap, and every hit returns 真气.", style["chain"][0])
	for i: int in style["forms"].size():
		var move: Dictionary = style["moves"][style["forms"][i]]
		_entry("%s   %d 真气" % [move["name"], roundi(move["qi"])], Settings.label("form_%d" % (i + 1)), move.get("hint", ""), style["forms"][i])
	_entry("Parry", Settings.label("parry"), "Press as the ring closes. %s." % StyleData.family(style["family"])["parryText"])
	_entry("Dodge", Settings.label("dodge"), "Cuts short most recoveries. Nothing touches you at its start.")
	_entry("Swap weapon", Settings.label("swap"), "Your first hit after a swap is 30% stronger.")
	_entry("Finisher", Settings.label("light"), "When an enemy shows 破, strike it from close by.", style.get("finisher", ""))


func _list_arts(style: Dictionary) -> void:
	var tier: int = _arena.hero.tier()
	_entry("Attack", Settings.label("light"), "%d blows. Hits bring 强 and 绝 back sooner." % Kit.chain(style, tier).size(), Kit.chain(style, tier)[0])
	for one: Array in [["plain", "Strong attack.", 0], ["dash", "Strong attack right after a dash.", 1], ["hold", "Keep 强 down and the strong attack goes on.", 2], ["counter", "Strong attack after a perfect dash. It leaps at whoever struck.", 0]]:
		var id: String = Kit.strong(style, tier, one[0])
		if id == "":
			_entry("·", "", "%s From %s on." % [one[1], Build.TIERS[one[2]]])
		else:
			_entry(style["moves"][id]["name"], Settings.label("strong"), "%s %s" % [one[1], style["moves"][id].get("hint", "")], id)
	var last: String = Kit.ultimate(style, tier)
	_entry(style["moves"][last]["name"], Settings.label("ultimate"), "The ultimate, every %d seconds. %s" % [roundi(Kit.seconds(style, "ultimate")), style["moves"][last].get("hint", "")], last)
	_entry("Perfect dash", Settings.label("dodge"), "Dash as the ring closes. The enemy stumbles, and 强 is ready at once.")
	_entry("Swap weapon", Settings.label("swap"), "The other weapon has its own 强 and 绝. Your first hit after a swap is 30% stronger.")
	_entry("Finisher", Settings.label("light"), "When an enemy shows 破, strike it from close by.", style.get("finisher", ""))


func _entry(name_of_it: String, button: String, hint: String, move: String = "") -> void:
	var row: HBoxContainer = HBoxContainer.new()
	for part: Array in [[name_of_it, 170, 1.0], [button, 84, 0.65]]:
		var words: Label = Label.new()
		words.text = part[0]
		words.custom_minimum_size.x = part[1]
		words.modulate.a = part[2]
		row.add_child(words)
	var about: Label = Label.new()
	about.text = hint
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(about)
	if move != "":
		var show_it: Button = Button.new()
		show_it.text = "Show"
		show_it.focus_mode = Control.FOCUS_NONE
		show_it.pressed.connect(func() -> void: perform(_shown, move))
		row.add_child(show_it)
	_list.add_child(row)


## Lets the hero demonstrate a move, free of charge.
func perform(place: int, move: String) -> void:
	var hero: Fighter = _arena.hero
	if hero.busy():
		return
	if hero.slot != place:
		hero.swap()
	hero.begin(move, Vector3(1, 0, 0.3))
