class_name FightHud
extends CanvasLayer
## Health, posture, the arts of both weapons and the switches of the stage.

const NEWS: float = 2.6
const GOT: PackedStringArray = ["+%d silver", "+%d experience", "You have: %s", "A page of %s", "Found: %s"]
const GAIN: float = 3.2  ## seconds that something got stays on the screen
const WARDS: Dictionary[Damage.Ward, String] = {Damage.Ward.ARMOUR: "甲", Damage.Ward.BREATH: "罡"}
const WARD_INKS: Dictionary[Damage.Ward, Color] = {Damage.Ward.ARMOUR: Color(0.27, 0.28, 0.32), Damage.Ward.BREATH: Color(0.16, 0.42, 0.50)}
const WARD_WORDS: Dictionary[Damage.Ward, String] = {
	Damage.Ward.ARMOUR: "甲: armour. 外功 does less to this enemy, 内劲 does more.",
	Damage.Ward.BREATH: "罡: a guard of breath. 内劲 does less to this enemy, 外功 does more."}
const PULSE: float = 0.45

static var _met: Dictionary[Damage.Ward, bool] = {}  ## the wards that have been explained

var party: PartyPanel
var small_map: MiniMap
var _face: Portrait = Portrait.new()  ## whoever speaks while the game goes on
var _arena: Stage
var settings: SettingsPanel
var _corner_rows: VBoxContainer
var _menu: Button  ## on a phone the corner is folded up
var _menu_open: bool = false
var pad_menu: bool = false  ## the controller is in the corner
var _pad_hint: Label
var _marks: Array[Badge] = []  ## on the ways into the book
var _look_in: float = 0.0
var _bars: Control
var _side: PanelContainer
var _corner: PanelContainer
var _forms: VBoxContainer
var _tally: Label
var covered: bool = false  ## a full screen lies over the fight
var _shown: String = ""
var _news: PackedStringArray = ["", ""]
var _news_left: float = 0.0
var _dark: float = 0.0  ## how deep the night of a boss is
var _night: ColorRect
var _dusk: ColorRect
var _toasts: Array[Dictionary] = []
var _gains: Array[Dictionary] = []  ## {what, count, ink, left, age}: what the hero has just got
var _captions: Array[Dictionary] = []  ## {who, text, left, age}: the first one is on the screen
var _pulses: Dictionary[Fighter, Vector2] = {}  ## seconds left and what the last blow was worth, for the sign of a ward
var _lack: float = 0.0  ## the 真气 bar blinks for a moment when a form costs too much


func _init(arena: Stage) -> void:
	_arena = arena


func _ready() -> void:
	_dusk = ColorRect.new()
	_dusk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dusk.color = Color.WHITE
	_dusk.material = CanvasItemMaterial.new()
	(_dusk.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	add_child(_dusk)
	_night = ColorRect.new()
	_night.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.material = ShaderMaterial.new()
	_night.material.shader = preload("res://shaders/gloom.gdshader")
	_night.material.set_shader_parameter("ink_noise", preload("res://assets/textures/ink_noise.png"))
	add_child(_night)
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_face.small = true
	_bars.add_child(_face)

	_side = _panel(Control.PRESET_BOTTOM_LEFT)
	_forms = VBoxContainer.new()
	_forms.add_theme_constant_override("separation", 1)
	_forms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(_forms)

	add_child(TouchControls.new(_arena))
	small_map = MiniMap.new(_arena)
	add_child(small_map)
	var top: PanelContainer = _panel(Control.PRESET_TOP_RIGHT)
	_corner = top
	var rows: VBoxContainer = VBoxContainer.new()
	top.add_child(rows)
	_corner_rows = rows
	_menu = button(rows, "Menu", func() -> void:
		_menu_open = not _arena.close_panels() and not _menu_open
		_name_buttons())
	button(rows, "Play together (P)", func() -> void: party.visible = not party.visible)
	_arena.fill_menu(self, rows)
	_menu.custom_minimum_size.y = 48
	button(rows, "Settings (O)", func() -> void: settings.open())
	_pad_hint = Label.new()
	_say_pad_hint()
	rows.add_child(_pad_hint)
	_name_buttons()
	_tally = Label.new()
	rows.add_child(_tally)

	settings = SettingsPanel.new(_arena)
	add_child(settings)
	party = PartyPanel.new()
	add_child(party)

	if not StyleData.problems.is_empty():
		var wrong: Label = Label.new()
		wrong.text = "\n".join(StyleData.problems)
		wrong.theme = PaperTheme.make(17)
		wrong.add_theme_color_override("font_color", PaperTheme.SEAL)
		wrong.position = Vector2(24, 110)
		add_child(wrong)
	add_child(FormTitle.new(_arena))
	add_child(PadFocus.new(self))
	Events.short_of_qi.connect(func(who: Fighter) -> void:
		if who == _arena.hero:
			_lack = 0.5
			_arena.impact.sound.play("dry"))
	Events.hit_landed.connect(func(hit: Dictionary) -> void:
		if hit["attacker"] == _arena.hero and (hit["target"] as Fighter).ward != Damage.Ward.NONE:
			_pulses[hit["target"]] = Vector2(PULSE, hit["bite"]))
	Events.not_ready.connect(func(who: Fighter) -> void:
		if who == _arena.hero:
			_arena.impact.sound.play("dry"))
	Events.phase_begun.connect(func(_who: Foe, phase: Dictionary) -> void: announce(str(phase.get("says", ""))))
	Settings.view_changed.connect(func() -> void:
		_shown = ""
		_say_pad_hint())
	Settings.device_changed.connect(func() -> void:
		_shown = ""
		_name_buttons())


func _say_pad_hint() -> void:
	_pad_hint.text = Words.say("Start: %s\nBack: settings, main menu") % Words.say(_arena.start_means())


func _panel(corner: Control.LayoutPreset) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme = PaperTheme.make(17)
	add_child(made)
	made.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 16)
	made.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_END
	made.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	return made


## The key of a button stands in brackets, except where there are no keys.
func _name_buttons() -> void:
	for one: Node in _corner_rows.get_children():
		if one is Button and one.has_meta("text"):
			(one as Button).text = str(one.get_meta("text")).get_slice(" (", 0) if Settings.on_touch or Settings.on_pad else str(one.get_meta("text"))
		if one == _pad_hint:
			_pad_hint.visible = Settings.on_pad
		elif one != _tally:
			(one as Control).visible = Settings.on_touch if one == _menu else (_menu_open or not Settings.on_touch)
	_corner.reset_size.call_deferred()


## Something lies over the fight, and takes keys and fingers.
func busy() -> bool:
	return covered or _menu_open and Settings.on_touch or pad_menu or party.visible or _arena.tuning.visible or _arena.practice.visible or screen_open()


## The corner with its buttons, while a controller is in it.
func corner_menu() -> Control:
	return _corner if pad_menu and _corner.visible else null


func screen_open() -> bool:
	return get_tree().get_nodes_in_group("over").any(func(one: Node) -> bool: return (one as Control).visible)


func button(parent: Node, text: String, action: Callable) -> Button:
	var made: Button = Button.new()
	made.text = text
	made.set_meta("text", text)
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(func() -> void:
		pad_menu = false
		if made != _menu:
			_menu_open = false
			_name_buttons()
		if action.is_valid():
			action.call())
	parent.add_child(made)
	if text in ["Menu", "Hero (C)"]:
		_marks.append(Badge.pin(made, 0))
	return made


## A short line at the side for a few seconds.
func toast(text: String, ink: Color = PaperTheme.INK, seconds: float = 4.0) -> void:
	_toasts.append({"text": Words.say(text), "ink": ink, "left": seconds})
	if _toasts.size() > 6:
		_toasts.pop_front()


## Whether a line tells of something that was got, as Story.act() writes them.
func is_gain(line: String) -> bool:
	if line.begins_with("+"):
		return true
	for one: String in GOT:
		var around: PackedStringArray = Words.say(one).replace("%d", "%s").split("%s")
		if line.begins_with(around[0]) and line.ends_with(around[1]):
			return true
	return false


## Something got, large at the top. The same thing again adds to the line that is there: "+2 iron" and "+1 iron" are "+3 iron".
func gain(line: String, ink: Color = PaperTheme.INK) -> void:
	var what: String = Words.say(line)
	var count: int = 0
	var number: RegExMatch = RegEx.create_from_string("\\+?(\\d+)").search(what)
	if number != null and (what.begins_with("+") or is_gain(what) and not what.begins_with(Words.say("Found: %s").get_slice("%s", 0))):
		count = int(number.get_string(1))
		what = (what.substr(0, number.get_start()) + what.substr(number.get_end())).strip_edges()
	for one: Dictionary in _gains:
		if one["what"] == what and count > 0:
			one["count"] += count
			one["left"] = GAIN
			one["age"] = 0.0
			return
	_gains.append({"what": what, "count": count, "ink": ink, "left": GAIN if count > 0 else GAIN * 1.6, "age": 0.0})
	if _gains.size() > 4:
		_gains.pop_front()


## Somebody says something while the game goes on, as under a film. One after the other; nothing waits for it.
## What helps in a fight is said `now`, before all that can wait.
func caption(who: String, text: String, now: bool = false) -> void:
	var told: String = Words.say(text)
	var chinese: bool = told.length() > 0 and told.unicode_at(mini(1, told.length() - 1)) > 0x2E00
	var long: float = 1.8 + told.length() * (0.17 if chinese else 0.06)
	var line: Dictionary = {"who": Words.say(who) if who != "" else "", "text": told, "left": long, "long": long, "age": 0.0, "now": now, "face": Portrait.of(Words.say(who), text, _arena.get("record")) if who != "" else PackedStringArray()}
	var place: int = _captions.size()
	if now:
		place = _captions.filter(func(one: Dictionary) -> bool: return one["now"]).size()
		if place == 0 and not _captions.is_empty():  # the other one starts again afterwards
			_captions[0]["left"] = _captions[0]["long"]
			_captions[0]["age"] = 0.0
	_captions.insert(place, line)
	if _captions.size() > 6:
		_captions.remove_at(_captions.size() - 2)


func _pass_time(delta: float) -> void:
	for one: Dictionary in _gains.duplicate():
		one["left"] -= delta
		one["age"] += delta
		if one["left"] <= 0.0:
			_gains.erase(one)
	if not _captions.is_empty() and not covered:
		_captions[0]["left"] -= delta
		_captions[0]["age"] += delta
		if _captions[0]["left"] <= 0.0:
			_captions.pop_front()


func _draw_gains(top: float) -> void:
	for one: Dictionary in _gains:
		var there: float = minf(one["left"] * 2.5, 1.0)
		var pop: float = 1.0 + 0.28 * maxf(1.0 - one["age"] * 5.0, 0.0)
		var size: int = roundi(25 * pop)
		var text: String = "+%d  %s" % [one["count"], one["what"]] if one["count"] > 0 else one["what"]
		var wide: float = PaperTheme.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 44.0
		var paper: Rect2 = Rect2((_bars.size.x - wide) * 0.5, top, wide, 36.0)
		_bars.draw_rect(paper, Color(PaperTheme.PAPER, 0.93 * there))
		_bars.draw_rect(Rect2(paper.position, Vector2(5, paper.size.y)), Color(one["ink"] if one["ink"] != PaperTheme.INK else PaperTheme.GOOD, there))
		_bars.draw_string(PaperTheme.font(), Vector2(paper.position.x, top + 18.0 + size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, Color(one["ink"], there))
		top += 40.0


## Low in the middle: between the thumbs on a phone, above the round signs elsewhere.
func _draw_caption() -> void:
	_face.visible = false
	if _captions.is_empty() or covered:
		return
	var one: Dictionary = _captions[0]
	var side: float = 0.0
	if not one["face"].is_empty() and Settings.kept("caption_faces", true) and (not Settings.on_touch or _bars.size.x >= 900.0):
		side = 56.0 if Settings.on_touch else 64.0
	var there: float = minf(minf(one["age"] * 5.0, one["left"] * 3.0), 1.0)
	var size: int = 22
	var wide: float = clampf(_bars.size.x - 700.0 - side, 340.0, 640.0) if Settings.on_touch else 700.0
	var text: String = ("%s  " % one["who"] if one["who"] != "" else "") + one["text"]
	var need: Vector2 = PaperTheme.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, size)
	var foot: float = _bars.size.y - (14.0 if Settings.on_touch else 108.0)
	var high: float = maxf(need.y + 12.0, side)
	var strip: Rect2 = Rect2((_bars.size.x - need.x - side) * 0.5 - 14.0, foot - high, need.x + 28.0 + side, high)
	var aside: float = 0.0
	if _side.visible and not Settings.on_touch:  # beside the list of moves and not below it
		aside = clampf(_side.get_rect().end.x + 10.0 - strip.position.x, 0.0, maxf(_bars.size.x - 16.0 - strip.end.x, 0.0))
	strip.position.x += aside
	_bars.draw_rect(strip, Color(PaperTheme.INK, 0.62 * there))
	var at: Vector2 = Vector2((_bars.size.x - wide + side) * 0.5 + aside, strip.position.y + (high - need.y) * 0.5 + PaperTheme.font().get_ascent(size))
	_bars.draw_multiline_string(PaperTheme.font(), at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, -1, Color(PaperTheme.PAPER, there))
	if side > 0.0:
		_face.face(one["face"][0], one["face"][1])
		_face.visible = true
		_face.size = Vector2(side, side)
		_face.position = strip.position + Vector2(0, (high - side) * 0.5)
		_face.modulate.a = there


## Writes the name of a place or a fight across the screen for a moment.
func announce(name_of_it: String, line: String = "") -> void:
	_news = [name_of_it, line]
	_news_left = NEWS


func switch(parent: Node, text: String, action: Callable, on: bool) -> CheckButton:
	var made: CheckButton = CheckButton.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.button_pressed = on
	made.toggled.connect(action)
	parent.add_child(made)
	return made


func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.4
		_explain_wards()
		for mark: Badge in _marks:
			mark.number = _arena.waiting() if not (_menu_open and mark.get_parent() == _menu) else 0
	_lack = maxf(_lack - delta, 0.0)
	for one: Variant in _pulses.keys():
		_pulses[one].x -= delta
		if _pulses[one].x <= 0.0 or not is_instance_valid(one):
			_pulses.erase(one)
	_bars.queue_redraw()
	_grow_dark(delta)
	for one: Dictionary in _toasts.duplicate():
		one["left"] -= delta
		if one["left"] <= 0.0:
			_toasts.erase(one)
	_news_left = maxf(_news_left - delta, 0.0)
	_pass_time(delta)
	_side.visible = not _arena.tuning.visible and not _arena.practice.visible and not covered and not Settings.on_touch and not _arena.hero.bare
	_corner.visible = not covered and not settings.visible
	small_map.visible = _arena.ready_to_play and _arena.shows_map() and Settings.kept("small_map", true) and not covered and not settings.visible and not (Settings.on_touch and _menu_open)
	small_map.position = Vector2(_bars.size.x - MiniMap.SIDE - 16.0, _corner.position.y + _corner.size.y + 8.0)
	small_map.scale = Vector2.ONE * (0.8 if Settings.on_touch else 1.0)
	if Settings.on_touch:
		# Beside the menu button: below it the round buttons for the thumb begin.
		small_map.position = Vector2(_corner.position.x - MiniMap.SIDE * 0.8 - 10.0, _corner.position.y)
	_menu.text = "Close" if _arena.practice.visible or _arena.tuning.visible else "Menu"
	_tally.visible = _arena.shows_tally() and not Settings.on_touch
	_tally.text = Words.say("Hits %d   Perfect dashes %d\nBreaks %d   Finishers %d") % [_arena.counts["hits"], _arena.counts["parries"], _arena.counts["breaks"],
		_arena.counts["finishers"]]
	var style: Dictionary = _arena.hero.style()
	var showing: String = str(style["id"], _arena.hero.build.inner, _arena.hero.styles.size(), _arena.hero.tier(), _arena.remedy().get("id", ""))
	if _shown == showing:
		return
	_shown = showing
	for old: Node in _forms.get_children():
		old.queue_free()
	_row(style["name"], Words.say("%s to swap") % Settings.label("swap") if _arena.hero.styles.size() > 1 else "", 23)
	_list_arts(style)


func _list_arts(style: Dictionary) -> void:
	var moves: Dictionary = style["moves"]
	var tier: int = _arena.hero.tier()
	_row(Build.TIERS[tier], "", 17, 0.6)
	_row("Attack", Settings.label("light"))
	for when: String in Kit.WHENS:
		var ids: Array = Kit.strong(style, tier, when)
		if not ids.is_empty():
			_row(moves[ids[0]]["name"] + (" +%d" % (ids.size() - 1) if ids.size() > 1 else ""), Words.say({"plain": "%s", "dash": "after a dash: %s", "counter": "after a perfect dash: %s"}[when]) % Settings.label("strong"))
	_row(moves[Kit.ultimate(style, tier)]["name"], Settings.label("ultimate"))
	_row("Dash", Settings.label("dodge"))
	_row("轻功", Settings.label("leap"))
	if not _arena.remedy().is_empty():
		_row(Craft.about(_arena.remedy()["id"])["name"], Settings.label("remedy"))


## What is ready, for those without buttons on the screen: the weapon in hand large, the other small.
func _draw_arts(hero: Fighter) -> void:
	var middle: Vector2 = Vector2(_bars.size.x * 0.5, _bars.size.y - 52.0)
	_draw_remedy(middle + Vector2(-104, 8))
	if hero.bare:
		return
	for i: int in hero.styles.size():
		var style: Dictionary = hero.styles[(hero.slot + i) % hero.styles.size()]
		var r: float = 30.0 if i == 0 else 18.0
		for j: int in 2:
			var button: String = ["strong", "ultimate"][j]
			var at: Vector2 = middle + Vector2(-38 + j * 76, 0) if i == 0 else middle + Vector2(118 + j * 44, 8)
			if hero.cut.has(button):
				SignGauge.blank(_bars, at, r)
				continue
			var wait: float = hero.kit.wait(style, button)
			var ink: Color = PaperTheme.INK if j == 0 else PaperTheme.SEAL
			if i == 0 and j == 0 and hero.kit.opening > 0.0:
				_bars.draw_circle(at, r + 8.0, Color(0.93, 0.70, 0.22, 0.55 + 0.35 * sin(hero.kit.opening * 24.0)), true, -1.0, true)
			_bars.draw_circle(at, r, Color(PaperTheme.PAPER, 0.85), true, -1.0, true)
			_bars.draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - wait / hero.kit.whole(style, button)), 40, Color(ink, 1.0 if wait <= 0.0 else 0.6), 4.0, true)
			if i == 0 and j == 0:
				SignGauge.draw(_bars, at, r, hero.signature())
			var text: String = Words.say(Settings.TOUCH_LABELS[button]) if wait <= 0.0 else str(ceili(wait))
			var size: int = roundi(r * (0.95 if text.length() < 3 else 0.7))
			_bars.draw_string(PaperTheme.font(), at + Vector2(-r, size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, Color(ink, 1.0 if wait <= 0.0 else 0.6))


## The medicine beside them.
func _draw_remedy(middle: Vector2) -> void:
	var it: Dictionary = _arena.remedy()
	if it.is_empty():
		return
	var ready: bool = it["left"] > 0 and it["wait"] <= 0.0
	var ink: Color = Color(PaperTheme.GOOD, 1.0 if ready else 0.45)
	_bars.draw_circle(middle, 22.0, Color(PaperTheme.PAPER, 0.85), true, -1.0, true)
	_bars.draw_arc(middle, 22.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - it["wait"]), 32, ink, 4.0, true)
	_bars.draw_string(PaperTheme.font(), middle + Vector2(-22, 7), Words.say("药"), HORIZONTAL_ALIGNMENT_CENTER, 44, 20 if Words.language == "zh" else 14, ink)
	_bars.draw_string(PaperTheme.font(), middle + Vector2(12, 24), str(it["left"]), HORIZONTAL_ALIGNMENT_CENTER, 20, 16, PaperTheme.INK)


func _row(text: String, button: String, size: int = 17, there: float = 1.0) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.modulate.a = there
	row.custom_minimum_size.x = 230
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: Label = Label.new()
	words.text = text
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_font_size_override("font_size", size)
	var press: Label = Label.new()
	press.text = button
	press.modulate.a = 0.65
	row.add_child(words)
	row.add_child(press)
	_forms.add_child(row)


func _draw_bars() -> void:
	if not _arena.ready_to_play or covered:
		return
	var hero: Fighter = _arena.hero
	_bar(Vector2(24, 24), Vector2(300, 14), hero.health / hero.most_health, PaperTheme.INK)
	_bar(Vector2(24, 44), Vector2(220, 7), hero.posture.value / hero.posture.most, Color(0.80, 0.56, 0.20))
	var breath: Color = Color(0.25, 0.47, 0.55) if _lack <= 0.0 or fmod(_lack, 0.2) < 0.1 else PaperTheme.SEAL
	_bar(Vector2(24, 57), Vector2(260, 9), hero.qi / hero.most_qi, breath)
	if hero.build.inner != "":
		_seal(Vector2(352, 40), str(hero.build.about()["name"]).left(1), hero.build.inner_ink())
		if hero.art.stored() > 0.0:
			_bars.draw_arc(Vector2(352, 40), 21.0, -PI * 0.5, -PI * 0.5 + TAU * hero.art.stored(), 24, hero.tint, 4.0, true)
		for i: int in hero.art.marks():
			_bars.draw_circle(Vector2(352, 40) + Vector2.DOWN.rotated((i - (hero.art.marks() - 1) * 0.5) * -0.42) * 30.0, 4.5, PaperTheme.SEAL)
	if not Settings.on_touch:
		_draw_arts(hero)
	if not hero.alive() and Party.together():
		_words(Vector2(_bars.size.x * 0.5, _bars.size.y * 0.3), "You are down. A friend can stand next to you to help.", 24)
		_help_ring(hero, _arena.shared.help)
	for ally: Ally in _arena.shared.allies.values():
		var over: Vector3 = ally.position + Vector3(0, 2.3, 0)
		if _arena.camera.is_position_behind(over):
			continue
		var spot: Vector2 = _arena.camera.unproject_position(over)
		_words(spot - Vector2(0, 8), ally.label, 17)
		_bar(spot - Vector2(32, 0), Vector2(64, 5), ally.health / ally.most_health, ally.tint)
		if not ally.alive():
			_help_ring(ally, ally.help)
	_draw_news()
	_draw_signs()
	for dummy: Foe in _arena.foes:
		if not dummy.alive() or dummy.unseen:
			continue
		var great: bool = dummy.rank() == "boss"
		if great:
			_draw_boss(dummy)
		var head: Vector3 = dummy.position + Vector3(0, dummy.crown * dummy.scale.y, 0)
		if _arena.camera.is_position_behind(head):
			continue
		var at: Vector2 = _arena.camera.unproject_position(head)
		if dummy.health < dummy.most_health and not great and dummy.dull == 1.0:  # only what matters now
			_bar(at - Vector2(32, 0), Vector2(64, 5), dummy.health / dummy.most_health, PaperTheme.INK)
		if dummy.ward != Damage.Ward.NONE and not great:
			_draw_ward(at + Vector2(-48, 3), dummy, 14.0)
		if dummy.posture.value > 0.0 and not great and dummy.dull == 1.0:
			_bar(at - Vector2(32, -8), Vector2(64, 4), dummy.posture.value / dummy.posture.most, Color(0.80, 0.56, 0.20))
		for layer: int in roundi(dummy.chill):
			_bars.draw_circle(at + Vector2(-28 + layer * 11, 18), 4.0, Color(0.20, 0.42, 0.62))
		for layer: int in ceili(dummy.venom):
			_bars.draw_circle(at + Vector2(-28 + layer * 8, 27 if dummy.chill > 0.0 else 18), 3.4, Color(0.44, 0.46, 0.18))
		if dummy.state == Fighter.Kind.HELD:
			_seal(at - Vector2(0, 24), {Power.Hold.FROST: "冰", Power.Hold.THREAD: "缚", Power.Hold.AIR: "空"}.get(dummy.hold, "定"), Color(0.20, 0.42, 0.62))
		if dummy.state == Fighter.Kind.BROKEN:
			_seal(at - Vector2(0, 24), "破")
		elif dummy.winding_up():
			# The ring closes as the blow comes down. Dash when it meets the dot.
			var left: float = 1.0 - dummy.form.ms / float(dummy.form.windows[0]["from"])
			var ink: Color = Warnings.colour(dummy.form.move)
			if dummy.form.move.get("unparryable", false):
				_seal(at - Vector2(0, 58), "危", ink)
			_bars.draw_circle(at - Vector2(0, 22), 6.0, ink)
			_bars.draw_arc(at - Vector2(0, 22), 7.0 + 22.0 * left, 0, TAU, 32, ink, 3.0, true)


## The bar of a boss lies at the top of the screen, away from 强 and 绝, with a mark where its next phase begins.
func _draw_boss(foe: Foe) -> void:
	var wide: float = minf(_bars.size.x * 0.5, 620.0)
	var at: Vector2 = Vector2((_bars.size.x - wide) * 0.5, 108.0 if Settings.on_touch else 76.0)
	_words(at + Vector2(wide * 0.5, -12), foe.title(), 22)
	_bar(at, Vector2(wide, 12), foe.health / foe.most_health, PaperTheme.INK)
	for phase: Dictionary in foe.about.get("phases", []):
		var there: float = at.x + wide * float(phase["below"])
		_bars.draw_line(Vector2(there, at.y - 3), Vector2(there, at.y + 15), PaperTheme.SEAL, 3.0)
	if foe.ward != Damage.Ward.NONE:
		_draw_ward(at + Vector2(-26, 11), foe, 18.0)
	_bar(at + Vector2(0, 20), Vector2(wide, 6), foe.posture.value / foe.posture.most, Color(0.80, 0.56, 0.20))


## The sign beside a health bar: a plate for 甲, a ring for 罡. It swells gold under a blow that suits, shrinks under one that is
## held off, and is only an outline while the enemy is 破.
func _draw_ward(at: Vector2, foe: Foe, r: float) -> void:
	var pulse: Vector2 = _pulses.get(foe, Vector2(0.0, 1.0))
	var beat: float = maxf(pulse.x, 0.0) / PULSE
	var suits: bool = pulse.y > 1.0
	r *= 1.0 + beat * (0.35 if suits else -0.3)
	var ink: Color = WARD_INKS[foe.ward].lerp(Color(0.88, 0.62, 0.16) if suits else Color(0.62, 0.61, 0.58), beat)
	var broken: bool = foe.state == Fighter.Kind.BROKEN
	var line: PackedVector2Array = []
	for i: int in 7 if foe.ward == Damage.Ward.ARMOUR else 25:
		line.append(at + Vector2.UP.rotated(TAU * i / (6.0 if foe.ward == Damage.Ward.ARMOUR else 24.0)) * r)
	if not broken:
		_bars.draw_colored_polygon(line.slice(1), ink)
	_bars.draw_polyline(line, PaperTheme.PAPER if not broken else Color(ink, 0.6), 2.0, true)
	if foe.ward == Damage.Ward.BREATH and not broken:
		_bars.draw_arc(at, r * 1.25, 0, TAU, 28, Color(ink, 0.7), 1.5, true)
	if not broken and Words.language == "zh":
		var size: int = roundi(r * 1.3)
		_bars.draw_string(PaperTheme.font(), at + Vector2(-r, size * 0.35), WARDS[foe.ward], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, PaperTheme.PAPER)


## Says once what the sign of an enemy means.
func _explain_wards() -> void:
	for foe: Foe in _arena.foes:
		if foe.alive() and foe.ward != Damage.Ward.NONE and not _met.has(foe.ward) and foe.position.distance_to(_arena.hero.position) < 9.0:
			_met[foe.ward] = true
			toast(WARD_WORDS[foe.ward], PaperTheme.SEAL, 9.0)


func _grow_dark(delta: float) -> void:
	var wanted: float = 0.0
	for foe: Foe in _arena.foes:
		if foe.alive() and foe.phase > 1:
			wanted = float(foe.about["phases"][foe.phase - 2].get("gloom", 0.0))
	_dark = move_toward(_dark, wanted, delta * 0.7)
	_dusk.color = _dusk.color.lerp(_arena.light(), minf(delta * 2.0, 1.0))
	_dusk.visible = not _dusk.color.is_equal_approx(Color.WHITE)
	_night.visible = _dark > 0.0
	if _night.visible:
		_night.material.set_shader_parameter("depth", _dark)
		_night.material.set_shader_parameter("aspect", _night.size.x / maxf(_night.size.y, 1.0))
		_night.material.set_shader_parameter("centre", _arena.camera.unproject_position(_arena.hero.position + Vector3(0, 1, 0)) / _night.size)


func _draw_news() -> void:
	if _news_left <= 0.0:
		return
	var there: float = clampf((NEWS - _news_left) * 5.0, 0.0, 1.0) * clampf(_news_left * 1.6, 0.0, 1.0)
	var top: float = _bars.size.y * 0.24 if _arena.lesson() == "" else maxf(_bars.size.y * 0.24, 222.0)
	if not _gains.is_empty():
		top = maxf(top, 150.0) + 40.0 * _gains.size()
	_words(Vector2(_bars.size.x * 0.5, top), _news[0], 58, there)
	_words(Vector2(_bars.size.x * 0.5, top + 34), _news[1], 22, there)


func _draw_signs() -> void:
	_words(Vector2(_bars.size.x * 0.5, 34), _arena.status(), 20)
	var taken: Rect2 = _draw_lesson()
	_draw_gains(maxf(100.0, taken.end.y + 4.0))
	_draw_caption()
	var under: float = QuestList.draw(_bars, _arena)
	for i: int in _toasts.size():
		var there: float = clampf(_toasts[i]["left"] * 1.5, 0.0, 1.0)
		var at: Vector2 = Vector2(24, under + 20 + i * 26)
		_bars.draw_string_outline(PaperTheme.font(), at, _toasts[i]["text"], HORIZONTAL_ALIGNMENT_LEFT, 640, 19, 6, Color(PaperTheme.PAPER, 0.9 * there))
		_bars.draw_string(PaperTheme.font(), at, _toasts[i]["text"], HORIZONTAL_ALIGNMENT_LEFT, 640, 19, Color(_toasts[i]["ink"], there))
	for one: Dictionary in _arena.signs():
		var spot: Vector2 = _arena.camera.unproject_position(one["at"]) if not _arena.camera.is_position_behind(one["at"]) else _far_out(one["at"])
		var held: Vector2 = spot.clamp(Vector2(60, 70), _bars.size - Vector2(60, 90))
		if taken.has_point(held):  # whoever stands there can still be seen
			if not one.has("always"):
				continue
			held.y = taken.end.y + 30.0
		var out: Vector2 = spot - held
		if one.has("always") and out.length() > 1.0:  # an arrow to where they are; a name here would belong to whoever stands below it
			var side: Vector2 = out.normalized().orthogonal() * 10.0
			_bars.draw_colored_polygon(PackedVector2Array([held + out.normalized() * 19.0 - side, held + out.normalized() * 34.0, held + out.normalized() * 19.0 + side]), one["ink"])
			_seal(held, one["seal"], one["ink"])
			continue
		_seal(held, one["seal"], one["ink"])
		_words(held + Vector2(0, 38), one["text"], 17)


## Behind the camera nothing can be projected: a point far outside, in the direction that leads there.
func _far_out(at: Vector3) -> Vector2:
	var way: Vector3 = (at - _arena.hero.position) * Vector3(1, 0, 1)
	var ahead: Vector3 = (-_arena.camera.basis.z * Vector3(1, 0, 1)).normalized()
	return _bars.size * 0.5 + Vector2(way.dot(_arena.camera.basis.x), -way.dot(ahead)).normalized() * 4000.0


## What to do now, on a slip of paper under the button. It makes room for the bar of a boss. Tells what must stay free for it.
func _draw_lesson() -> Rect2:
	var text: String = _arena.lesson()
	if text == "":
		return Rect2()
	var size: int = 22
	var wide: float = minf(560.0, _bars.size.x * 0.46)
	var need: Vector2 = PaperTheme.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, size)
	var top: float = 112.0
	if _arena.foes.any(func(foe: Foe) -> bool: return foe.alive() and foe.rank() == "boss"):
		top = 152.0 if Settings.on_touch else 118.0
	var at: Vector2 = Vector2((_bars.size.x - wide) * 0.5, top)
	var paper: Rect2 = Rect2(Vector2((_bars.size.x - need.x) * 0.5 - 16.0, top - 6.0), need + Vector2(32, 14))
	_bars.draw_rect(paper, Color(PaperTheme.PAPER, 0.9))
	_bars.draw_rect(Rect2(paper.position, Vector2(4, paper.size.y)), PaperTheme.SEAL)
	_bars.draw_multiline_string(PaperTheme.font(), at + Vector2(0, size * 0.9), text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, -1, PaperTheme.INK)
	return paper.grow_individual(40, paper.position.y, 40, 10)


## Shows how far a fallen hero has been helped up.
func _help_ring(who: Fighter, share: float) -> void:
	var at: Vector2 = _arena.camera.unproject_position(who.position)
	_bars.draw_arc(at, 34.0, 0, TAU, 40, Color(PaperTheme.INK, 0.25), 5.0, true)
	if share > 0.01:
		_bars.draw_arc(at, 34.0, -PI * 0.5, -PI * 0.5 + TAU * share, 40, PaperTheme.SEAL, 5.0, true)


func _words(at: Vector2, written: String, size: int, there: float = 1.0) -> void:
	var text: String = Words.say(written) if written != "" else ""
	var from: Vector2 = at - Vector2(400, 0)
	_bars.draw_string_outline(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 800, size, 6, Color(PaperTheme.PAPER, 0.9 * there))
	_bars.draw_string(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 800, size, Color(PaperTheme.INK, there))


func _bar(at: Vector2, size: Vector2, share: float, colour: Color) -> void:
	_bars.draw_rect(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), Color(PaperTheme.PAPER, 0.8))
	_bars.draw_rect(Rect2(at, Vector2(size.x * clampf(share, 0.0, 1.0), size.y)), colour)


func _seal(at: Vector2, text: String, colour: Color = PaperTheme.SEAL) -> void:
	_bars.draw_rect(Rect2(at - Vector2(15, 15), Vector2(30, 30)), colour)
	var said: String = Words.say(text)
	var tall: int = 22 if said.length() < 2 else 15 if said.length() < 4 else 11
	_bars.draw_string(PaperTheme.font(), at + Vector2(-15, 1.0 + tall * 0.32), said, HORIZONTAL_ALIGNMENT_CENTER, 30, tall, PaperTheme.PAPER)
