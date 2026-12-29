class_name MapPage
## The world as far as this hero has seen it, and the tasks.

const HIGH: float = 330.0

var _book: Ledger


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord) -> void:
	var top: HBoxContainer = Screen.row(_book.rows, 12)
	Screen.button(top, "Back", _book.cancel)
	if _book.game.zone != null:
		Screen.button(top, "The world" if not _book.world else World.area(_book.game.area())["name"], func() -> void:
			_book.world = not _book.world
			_book.refresh())
		if not _book.world:
			_show_zone(top, _book.game.zone)
			return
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


## The zone around the hero as far as they have seen it, the way back to where they have been, and how it went so far.
func _show_zone(top: Control, zone: Roaming) -> void:
	Screen.words(top, "What you have not seen yet is bare paper.", 18, 0.8)
	var both: HBoxContainer = Screen.row(_book.rows, 18)
	var sheet: ZoneSheet = ZoneSheet.new(_book.game)
	sheet.custom_minimum_size = _sheet_size(zone)
	sheet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	both.custom_minimum_size.y = HIGH * 1.12
	both.add_child(sheet)
	var list: VBoxContainer = Screen.column(both, 1.0, 6)
	if not zone.my["marks"].is_empty():
		Screen.words(list, "Go back to", 21)
	for i: int in zone.layout["marks"].size():
		if zone.my["marks"].has(i):
			Screen.button(list, zone.layout["marks"][i]["name"], func() -> void:
				_book.close()
				zone.go_to(i), zone.may_go())
	var card: VBoxContainer = Screen.slip(list, 0.7)
	for line: PackedStringArray in zone.report():
		var one: HBoxContainer = Screen.row(card, 8)
		Screen.words(one, line[0], 18, 0.8)
		Screen.words(one, line[1], 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Screen.button(list, "Lay it out anew", func() -> void:
		_book.close()
		World.grounds.erase(_book.game.area())
		_book.game.walk_to(_book.game.area(), World.area(_book.game.area())["exits"][0]["to"]), _book.game.shared.keeps() and zone.may_go())


## As large as there is room, in the shape of the land.
func _sheet_size(zone: Roaming) -> Vector2:
	var half: Vector2 = Terrain.pair(zone.layout["half"])
	var most: Vector2 = Vector2(HIGH * 1.65, HIGH * 1.12)
	return half * minf(most.x / half.x, most.y / half.y)


## The small map, all of it at once.
class ZoneSheet:
	extends Control

	var _game: Journey
	var _picture: Texture2D

	func _init(game: Journey) -> void:
		_game = game
		_picture = ImageTexture.create_from_image(Fighter.land.picture)

	func _draw() -> void:
		var all: Rect2 = Rect2(Vector2.ZERO, size)
		draw_texture_rect(_picture, all, false)
		draw_texture_rect(_game.zone.veil, all, false)
		for one: Dictionary in _game.map_points():
			if one["kind"] in ["foe", "calm"]:
				continue
			var at: Vector2 = _on_paper(one["at"])
			if one["kind"] == "last":
				draw_circle(at, 5.0, MiniMap.INKS["last"], true, -1.0, true)
				continue
			draw_colored_polygon([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)] as PackedVector2Array, MiniMap.INKS[one["kind"]])
		for i: int in _game.zone.layout["marks"].size():
			var there: Vector2 = _on_paper(_game.zone._mark(i))
			if _game.zone.my["marks"].has(i) or i == int(_game.zone.about["goal"]):
				var text: String = _game.zone.layout["marks"][i]["name"]
				var from: Vector2 = Vector2(clampf(there.x - 60, 0, size.x - 120), there.y + 22)
				draw_string_outline(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 5, PaperTheme.PAPER)
				draw_string(PaperTheme.font(), from, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 16, PaperTheme.INK)
		draw_circle(_on_paper(_game.hero.position), 6.0, PaperTheme.SEAL, true, -1.0, true)
		draw_arc(_on_paper(_game.hero.position), 9.0, 0, TAU, 24, PaperTheme.SEAL, 2.0, true)
		draw_rect(all, PaperTheme.INK, false, 2.0)

	func _on_paper(at: Vector3) -> Vector2:
		return (Fighter.flat(at) / (Fighter.land.half * 2.0) + Vector2(0.5, 0.5)) * size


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
