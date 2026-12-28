class_name MapPage
## The world as far as this hero has seen it, and the tasks.

const HIGH: float = 330.0

var _book: Ledger


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord) -> void:
	var top: HBoxContainer = Screen.row(_book.rows, 12)
	Screen.button(top, "Back", _book.cancel)
	Screen.words(top, "A place that you have seen can be reached at once.", 18, 0.8)
	var both: HBoxContainer = Screen.row(_book.rows, 18)
	var sheet: Sheet = Sheet.new()
	sheet.custom_minimum_size = Vector2(0, HIGH)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_stretch_ratio = 1.5
	both.add_child(sheet)
	var here: String = _book.game.area()
	var areas: Dictionary = StyleData.world()["areas"]
	for id: String in areas:
		if World.in_opening(id) != hero.opening():
			continue
		var known: bool = hero.story.seen.has(id)
		var beside: bool = areas[id]["exits"].any(func(one: Dictionary) -> bool: return hero.story.seen.has(one["to"]))
		if not known and not beside:
			continue
		for one: Dictionary in areas[id]["exits"]:
			if known or hero.story.seen.has(one["to"]):
				sheet.lines.append([Terrain.pair(areas[id]["map"]), Terrain.pair(areas[one["to"]]["map"]), known and hero.story.seen.has(one["to"])])
		var at: Button = Screen.button(sheet, areas[id]["name"] if known else "?", func() -> void:
			_book.close()
			if id != here:
				_book.game.walk_to(id), known and not hero.opening() and not _book.game.in_run() and not _book.game.in_fight() and (id == here or _book.game.shared.keeps()))
		at.custom_minimum_size = Vector2(56, 48)
		if id == here and not _book.game.in_run():
			at.text = Words.say("%s (here)") % areas[id]["name"]
			PaperTheme.main(at)
		sheet.places.append([at, Terrain.pair(areas[id]["map"])])
	var list: VBoxContainer = Screen.column(both, 1.0, 8)
	if hero.story.tasks.is_empty() and hero.bounties.is_empty():
		Screen.words(list, "No task. People with a red sign have something to say.", 19, 0.8)
	for id: String in hero.story.tasks:
		var about: Dictionary = World.task(id)
		var card: VBoxContainer = Screen.slip(list, 0.7)
		Screen.words(card, about["name"], 23, 1.0, PaperTheme.SEAL if about.get("story", false) else PaperTheme.INK)
		Screen.words(card, about["about"], 17, 0.8)
		Screen.words(card, hero.story.step_text(id), 19)
	for one: Dictionary in hero.bounties:
		var card: VBoxContainer = Screen.slip(list, 0.7)
		Screen.words(card, "%s · %s" % [Words.say("Bounty"), Bounties.about(one["kind"])["name"]], 21)
		Screen.words(card, Bounties.text(one, hero) if not Bounties.ready(one, hero) else "Done. Any notice board pays you.", 18, 1.0, PaperTheme.GOOD if Bounties.ready(one, hero) else PaperTheme.INK)
	if not hero.story.items.is_empty():
		Screen.words(list, Words.say("You carry: %s") % Words.say(", ").join(hero.story.items.keys().map(func(id: String) -> String: return "%s ×%d" % [World.thing(id)["name"], hero.story.items[id]])), 17)
	if not hero.story.done.is_empty():
		Screen.words(list, Words.say("Done: %s") % Words.say(", ").join(Array(hero.story.done).map(func(id: String) -> String: return World.task(id)["name"])), 17, 0.7)


## Paper with paths between the places.
class Sheet:
	extends Control

	var lines: Array[Array] = []
	var places: Array[Array] = []

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
			_lay.call_deferred()

	func _lay() -> void:
		for one: Array in places:
			var it: Button = one[0]
			it.reset_size()
			it.position = (Vector2(one[1]) * size - it.size * 0.5).clamp(Vector2.ZERO, (size - it.size).max(Vector2.ZERO))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(PaperTheme.INK, 0.05))
		for one: Array in lines:
			if one[2]:
				draw_line(one[0] * size, one[1] * size, Color(PaperTheme.INK, 0.55), 4.0, true)
			else:
				draw_dashed_line(one[0] * size, one[1] * size, Color(PaperTheme.INK, 0.35), 3.0, 10.0)
		for one: Array in places:
			draw_rect(Rect2((one[0] as Button).position, (one[0] as Button).size), PaperTheme.PAPER)
