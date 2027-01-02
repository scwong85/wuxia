class_name LearnedPanel
extends Screen
## A page that says which new art the hero has learned, how it is used and where it is found in the book.
## It waits until no fight goes on. The art keeps a mark in the book until somebody has looked at it, see HeroRecord.fresh.

const GROWS: float = 0.28  ## seconds in which the page comes up

var art: String = ""
var _game: Journey
var _age: float = 0.0


func _init(game: Journey) -> void:
	_game = game
	super(Vector2(860, 330))


func show_art(id: String) -> void:
	art = id
	_age = 0.0
	var hero: HeroRecord = _game.record
	var is_inner: bool = StyleData.inners().has(id)
	var about: Dictionary = StyleData.inner(id) if is_inner else StyleData.load_style(id)
	clear()
	_seal("You learned an 内功" if is_inner else "You learned a style")
	words(rows, StyleData.told_name(id), 46, 1.0, ArtsPage.ink_of(id).darkened(0.35)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words(rows, about["about"], 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var card: VBoxContainer = slip(rows, 0.8)
	words(card, "How to use it", 17, 1.0, PaperTheme.SEAL)
	words(card, ArtGuide.usage(id).get("play", ""), 19)
	words(rows, _where(hero, id, is_inner), 18, 0.85).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot: HBoxContainer = row(rows, 12)
	if is_inner and hero.inner != id and _game.may_change():
		main_button(foot, "Use it now", _use)
	button(foot, "Show it in the book", _look)
	var on: Button = button(foot, "Go on", close)
	on.set_meta("first", true)  # somebody who still presses buttons from the fight must not change anything
	for one: Node in foot.get_children():
		(one as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = true
	_game.impact.sound.play("burst")


## Where it is now, or what is missing to use it.
func _where(hero: HeroRecord, id: String, is_inner: bool) -> String:
	if hero.in_use().has(id):
		return "You are using it already."
	if is_inner:
		return Words.say("Only one 内功 is active at a time. Now it is %s. Change it in your book under 内功 and styles.") % StyleData.told_name(hero.inner)
	if hero.fits(0, id) or hero.fits(1, id):
		return "It suits a weapon that you carry. Choose it in your book under 内功 and styles."
	return Words.say("It needs another kind of weapon: %s. Equip one, then choose it in your book under 内功 and styles.") % Loot.kind_name(HeroRecord.family_of(id))


func _seal(text: String) -> void:
	var one: Label = words(rows, text, 22, 1.0, PaperTheme.PAPER)
	one.autowrap_mode = TextServer.AUTOWRAP_OFF
	one.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var red: StyleBoxFlat = StyleBoxFlat.new()
	red.bg_color = PaperTheme.SEAL
	red.set_corner_radius_all(5)
	red.content_margin_left = 16
	red.content_margin_right = 16
	red.content_margin_top = 5
	red.content_margin_bottom = 5
	one.add_theme_stylebox_override("normal", red)


func _use() -> void:
	var hero: HeroRecord = _game.record
	hero.inner = art
	hero.look_at_art(art)
	_game.wear_record()
	_game.save()
	close()


func _look() -> void:
	close()
	_game.ledger.open("arts")
	_game.ledger.arts.open_guide(art)


func close() -> void:
	visible = false
	get_viewport().gui_release_focus()


func cancel() -> void:
	close()


## As tall as its words need.
func _process(delta: float) -> void:
	if visible and _scroll != null:
		_scroll.custom_minimum_size.y = minf(rows.get_combined_minimum_size().y + 2.0, 640.0)
		reset_size()
	super(delta)
	if visible and _age < GROWS:
		_age += delta
		modulate.a = clampf(_age / GROWS, 0.0, 1.0)
