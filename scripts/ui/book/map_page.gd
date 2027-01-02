class_name MapPage
## The world as far as this hero has seen it. The quests have a page of their own, see QuestPage.

const HIGH: float = 330.0
const ABOVE: float = 150.0  ## what stands over the map of the world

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
	var here: String = World.on_map(_book.game.area())
	var near: PackedStringArray = World.joined(here)
	if _book.elsewhere:
		near = _other(hero, near)
	if _book.elsewhere or not _other(hero, near).is_empty():  # no road joins the two
		Screen.button(top, "The other map", func() -> void:
			_book.elsewhere = not _book.elsewhere
			_book.refresh())
	var open: PackedStringArray = World.open_from(_book.game.area(), hero)
	if _book.elsewhere:  # left over from the first worlds, and no story holds anybody there
		open = near
	Screen.words(top, "A place that you have seen can be reached at once. You are at the dark one." if open.size() > 1 else "You can't leave this place yet.", 18, 0.8)
	if not hero.story.items.is_empty():
		Screen.words(_book.rows, Words.say("You carry: %s") % Words.say(", ").join(hero.story.items.keys().map(func(id: String) -> String: return "%s ×%d" % [World.thing(id)["name"], hero.story.items[id]])), 17)
	var sheet: Sheet = Sheet.new()
	sheet.custom_minimum_size = Vector2(0, maxf(HIGH, _book.get_viewport_rect().size.y - (ABOVE if hero.story.items.is_empty() else ABOVE + 34.0)))
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.clip_contents = true
	sheet.river = near.has("library")
	_book.rows.add_child(sheet)
	var areas: Dictionary = StyleData.world()["areas"]
	for id: String in near:
		var known: bool = hero.story.seen.has(id) or id == here
		for one: Dictionary in areas[id]["exits"]:
			var there: String = one["to"]
			if World.on_map(there) != there or not (known or hero.story.seen.has(there)):
				continue
			sheet.lines.append([Terrain.pair(areas[id]["map"]), Terrain.pair(areas[there]["map"]), known and hero.story.seen.has(there)])
		if not known and not areas[id]["exits"].any(func(one: Dictionary) -> bool: return hero.story.seen.has(one["to"])):
			continue
		var at: Button = Screen.button(sheet, areas[id]["name"] if known else "?", func() -> void:
			_book.close()
			if id != _book.game.area():
				_book.game.walk_to(id), known and not hero.opening() and not _book.game.in_run() and not _book.game.in_fight() and (id == here and here == _book.game.area() or open.has(id) and _book.game.shared.keeps()))
		at.name = "place_" + id
		at.custom_minimum_size = Vector2(56, 48)
		if id == here and not _book.game.in_run():
			PaperTheme.main(at)
		sheet.places.append([at, Terrain.pair(areas[id]["map"])])


## Places that the hero has seen and that no road joins to these.
func _other(hero: HeroRecord, near: PackedStringArray) -> PackedStringArray:
	return PackedStringArray(Array(hero.story.seen).filter(func(id: String) -> bool:
		return World.has_area(id) and World.on_map(id) == id and not near.has(id) and World.in_opening(id) == hero.opening()))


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
	if not World.peaceful(_book.game.area()):
		Screen.button(list, "Lay it out anew", func() -> void:
			_book.close()
			World.grounds.erase(_book.game.area())
			_book.game.walk_to(_book.game.area()), _book.game.shared.keeps() and zone.may_go())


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
	var river: bool = false

	const RIVER: PackedVector2Array = [Vector2(0.37, -0.06), Vector2(0.45, 0.1), Vector2(0.58, 0.2), Vector2(0.585, 0.42), Vector2(0.66, 0.6), Vector2(0.8, 0.62), Vector2(1.03, 0.58)]
	const HILLS: Array[Vector3] = [Vector3(0.17, 0.19, 0.16), Vector3(0.21, 0.22, 0.11), Vector3(0.2, 0.75, 0.13), Vector3(0.38, 0.8, 0.12), Vector3(0.62, 0.84, 0.1), Vector3(0.81, 0.41, 0.09), Vector3(0.14, 0.9, 0.1)]  ## foot, and how high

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
		if river:
			_paint_land()
		for one: Array in lines:
			if one[2]:
				draw_line(one[0] * size, one[1] * size, Color(PaperTheme.INK, 0.55), 4.0, true)
			else:
				draw_dashed_line(one[0] * size, one[1] * size, Color(PaperTheme.INK, 0.35), 3.0, 10.0)
		for one: Array in places:
			draw_rect(Rect2((one[0] as Button).position, (one[0] as Button).size), PaperTheme.PAPER)

	## The river, the hills and the bamboo, so pale that the names stay easy to read.
	func _paint_land() -> void:
		var curve: Curve2D = Curve2D.new()
		for i: int in RIVER.size():
			var along: Vector2 = (RIVER[mini(i + 1, RIVER.size() - 1)] - RIVER[maxi(i - 1, 0)]) * size / 6.0
			curve.add_point(RIVER[i] * size, -along, along)
		var bends: PackedVector2Array = curve.get_baked_points()
		draw_polyline(bends, Color("#9fb6b8", 0.55), size.y * 0.075, true)
		draw_polyline(bends, Color("#5f868c", 0.5), 2.5, true)
		for one: Vector3 in HILLS:
			var foot: Vector2 = Vector2(one.x, one.y) * size
			var high: float = one.z * size.y
			var top: Vector2 = foot + Vector2(high * 0.06, -high)
			draw_colored_polygon([foot + Vector2(-high * 0.62, 0), top, foot + Vector2(high * 0.7, 0)] as PackedVector2Array, Color("#c3b48f", 0.5))
			draw_polyline([foot + Vector2(-high * 0.62, 0), top, foot + Vector2(high * 0.7, 0)] as PackedVector2Array, Color(PaperTheme.INK, 0.4), 2.5, true)
			draw_line(top + Vector2(0, high * 0.15), foot + Vector2(high * 0.12, -high * 0.25), Color(PaperTheme.INK, 0.2), 2.0, true)
		for i: int in 15:
			var root: Vector2 = Vector2(0.018 + 0.0115 * i, 0.55 + 0.035 * sin(i * 2.4)) * size
			var long: float = size.y * (0.1 + 0.02 * sin(i * 1.7))
			draw_line(root, root + Vector2(4, -long), Color("#3f6b4a", 0.45), 3.0, true)
			for leaf: int in 3:
				var at: Vector2 = root + Vector2(3, -long * (0.55 + 0.2 * leaf))
				draw_line(at, at + Vector2(9 if leaf % 2 == 0 else -9, 7), Color("#3f6b4a", 0.45), 2.5, true)
