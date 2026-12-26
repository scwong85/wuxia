class_name FightHud
extends CanvasLayer
## Health, posture, the forms of both weapons and the arena's switches.

const PAUSES: Array[Array] = [["soft", 1.0], ["strong", 1.8], ["off", 0.0]]

var party: PartyPanel
var _arena: Arena
var _attacks: CheckButton
var _pause: int = 0
var _bars: Control
var _side: PanelContainer
var _forms: VBoxContainer
var _tally: Label
var _shown: String = ""
var _lack: float = 0.0  ## the 真气 bar blinks for a moment when a form costs too much


func _init(arena: Arena) -> void:
	_arena = arena


func _ready() -> void:
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)

	_side = _panel(Control.PRESET_BOTTOM_LEFT)
	_forms = VBoxContainer.new()
	_forms.add_theme_constant_override("separation", 1)
	_forms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(_forms)

	var top: PanelContainer = _panel(Control.PRESET_TOP_RIGHT)
	var rows: VBoxContainer = VBoxContainer.new()
	top.add_child(rows)
	var play: Button = Button.new()
	play.text = "Play together (P)"
	play.focus_mode = Control.FOCUS_NONE
	play.pressed.connect(func() -> void: party.visible = not party.visible)
	rows.add_child(play)
	var learn: Button = Button.new()
	learn.text = "内功 and styles (G)"
	learn.focus_mode = Control.FOCUS_NONE
	learn.pressed.connect(func() -> void: _arena.practice.visible = not _arena.practice.visible)
	rows.add_child(learn)
	_attacks = _switch(rows, "Dummies attack", _arena.set_attacks, _arena.attacks)
	_switch(rows, "Colour", Ink.show_pigment, true)
	var pause: Button = Button.new()
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func() -> void:
		_pause = (_pause + 1) % PAUSES.size()
		_show_pause(pause))
	_show_pause(pause)
	rows.add_child(pause)
	var look: Button = Button.new()
	look.text = "Change character"
	look.focus_mode = Control.FOCUS_NONE
	look.pressed.connect(func() -> void: _arena.next_look())
	rows.add_child(look)
	var tune: Button = Button.new()
	tune.text = "Tuning (T)"
	tune.focus_mode = Control.FOCUS_NONE
	tune.pressed.connect(func() -> void: _arena.tuning.visible = not _arena.tuning.visible)
	rows.add_child(tune)
	_tally = Label.new()
	rows.add_child(_tally)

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
	Events.short_of_qi.connect(func(who: Fighter) -> void:
		if who == _arena.hero:
			_lack = 0.5
			_arena.impact.sound.play("dry"))
	Settings.device_changed.connect(func() -> void: _shown = "")


func _panel(corner: Control.LayoutPreset) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme = PaperTheme.make(17)
	add_child(made)
	made.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 16)
	made.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_END
	made.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	return made


func _show_pause(button: Button) -> void:
	button.text = "Hit pause: " + str(PAUSES[_pause][0])
	FightClock.strength = PAUSES[_pause][1]


func _switch(parent: Node, text: String, action: Callable, on: bool) -> CheckButton:
	var made: CheckButton = CheckButton.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.button_pressed = on
	made.toggled.connect(action)
	parent.add_child(made)
	return made


func _process(delta: float) -> void:
	_lack = maxf(_lack - delta, 0.0)
	_bars.queue_redraw()
	_attacks.set_pressed_no_signal(_arena.attacks)
	_side.visible = not _arena.tuning.visible and not _arena.practice.visible
	_tally.text = "Hits %d   Parries %d\nBreaks %d   Finishers %d" % [_arena.counts["hits"], _arena.counts["parries"], _arena.counts["breaks"],
		_arena.counts["finishers"]]
	var style: Dictionary = _arena.hero.style()
	var showing: String = str(style["id"], _arena.hero.build.inner)
	if _shown == showing:
		return
	_shown = showing
	for old: Node in _forms.get_children():
		old.queue_free()
	_row(style["name"], Settings.label("swap") + " to swap", 23)
	_row("Light chain", Settings.label("light"))
	for i: int in style["forms"].size():
		var move: Dictionary = style["moves"][style["forms"][i]]
		_row("%s  %d" % [move["name"], roundi(float(move["qi"]) * _arena.hero.build.factor("qiCost"))], Settings.label("form_%d" % (i + 1)))
	_row("Parry", Settings.label("parry"))
	_row("Dodge", Settings.label("dodge"))


func _row(text: String, button: String, size: int = 17) -> void:
	var row: HBoxContainer = HBoxContainer.new()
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
	if not _arena.ready_to_play:
		return
	var hero: Fighter = _arena.hero
	_bar(Vector2(24, 24), Vector2(300, 14), hero.health / hero.most_health, PaperTheme.INK)
	_bar(Vector2(24, 44), Vector2(220, 7), hero.posture.value / hero.posture.most, Color(0.80, 0.56, 0.20))
	var breath: Color = Color(0.25, 0.47, 0.55) if _lack <= 0.0 or fmod(_lack, 0.2) < 0.1 else PaperTheme.SEAL
	_bar(Vector2(24, 57), Vector2(260, 9), hero.qi / Fighter.QI, breath)
	if hero.build.inner != "":
		_seal(Vector2(352, 40), str(hero.build.about()["name"]).left(1), hero.build.inner_ink())
		if hero.art.stored() > 0.0:
			_bars.draw_arc(Vector2(352, 40), 21.0, -PI * 0.5, -PI * 0.5 + TAU * hero.art.stored(), 24, hero.tint, 4.0, true)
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
	for dummy: Dummy in _arena.dummies:
		if not dummy.alive():
			continue
		var head: Vector3 = dummy.position + Vector3(0, 2.25 * dummy.scale.y, 0)
		if _arena.camera.is_position_behind(head):
			continue
		var at: Vector2 = _arena.camera.unproject_position(head)
		if dummy.health < dummy.most_health:
			_bar(at - Vector2(32, 0), Vector2(64, 5), dummy.health / dummy.most_health, PaperTheme.INK)
		if dummy.posture.value > 0.0:
			_bar(at - Vector2(32, -8), Vector2(64, 4), dummy.posture.value / dummy.posture.most, Color(0.80, 0.56, 0.20))
		for layer: int in roundi(dummy.chill):
			_bars.draw_circle(at + Vector2(-28 + layer * 11, 18), 4.0, Color(0.20, 0.42, 0.62))
		if dummy.state == Fighter.Kind.HELD:
			_seal(at - Vector2(0, 24), "冰" if dummy.hold == Power.Hold.FROST else "定", Color(0.20, 0.42, 0.62))
		if dummy.state == Fighter.Kind.BROKEN:
			_seal(at - Vector2(0, 24), "破")
		elif dummy.winding_up():
			# The ring closes as the blow comes down. Parry when it meets the dot.
			var left: float = 1.0 - dummy.form.ms / float(dummy.form.windows[0]["from"])
			_bars.draw_circle(at - Vector2(0, 22), 6.0, PaperTheme.SEAL)
			_bars.draw_arc(at - Vector2(0, 22), 7.0 + 22.0 * left, 0, TAU, 32, PaperTheme.SEAL, 2.5, true)


## Shows how far a fallen hero has been helped up.
func _help_ring(who: Fighter, share: float) -> void:
	var at: Vector2 = _arena.camera.unproject_position(who.position)
	_bars.draw_arc(at, 34.0, 0, TAU, 40, Color(PaperTheme.INK, 0.25), 5.0, true)
	if share > 0.01:
		_bars.draw_arc(at, 34.0, -PI * 0.5, -PI * 0.5 + TAU * share, 40, PaperTheme.SEAL, 5.0, true)


func _words(at: Vector2, text: String, size: int) -> void:
	var from: Vector2 = at - Vector2(400, 0)
	_bars.draw_string_outline(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 800, size, 6, Color(PaperTheme.PAPER, 0.9))
	_bars.draw_string(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 800, size, PaperTheme.INK)


func _bar(at: Vector2, size: Vector2, share: float, colour: Color) -> void:
	_bars.draw_rect(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), Color(PaperTheme.PAPER, 0.8))
	_bars.draw_rect(Rect2(at, Vector2(size.x * clampf(share, 0.0, 1.0), size.y)), colour)


func _seal(at: Vector2, text: String, colour: Color = PaperTheme.SEAL) -> void:
	_bars.draw_rect(Rect2(at - Vector2(15, 15), Vector2(30, 30)), colour)
	_bars.draw_string(PaperTheme.font(), at + Vector2(-15, 8), text, HORIZONTAL_ALIGNMENT_CENTER, 30, 22, PaperTheme.PAPER)
