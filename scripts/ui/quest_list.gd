class_name QuestList
## What the hero has to do, drawn under the bars: the main story first, then side quests, each with where it is.
## The whole list with everything about it is in the book, see QuestPage.

const LEFT: float = 24.0
const TOP: float = 84.0
const WIDE: float = 330.0
const MAIN: Color = PaperTheme.SEAL
const SIDE: Color = Color(0.25, 0.47, 0.55)
const LEAST: float = 6.0  ## metres: nearer than this no arrow is needed


static func shows(stage: Stage) -> bool:
	return Settings.kept("quest_list", true) and not stage.quests().is_empty()


## Returns where it ends below.
static func draw(on: Control, stage: Stage) -> float:
	if not shows(stage):
		return TOP
	var all: Array[Dictionary] = stage.quests()
	var most: int = 2 if Settings.on_touch else 3
	var there: float = 0.55 if stage.in_fight() else 1.0  # the fight comes first
	var y: float = TOP
	for one: Dictionary in all.slice(0, most):
		y = _one(on, stage, one, y, there) + 9.0
	if all.size() > most:
		_line(on, Vector2(LEFT, y + 14.0), Words.say("and %d more in your book") % (all.size() - most), 15, there * 0.8)
		y += 22.0
	return y


static func _one(on: Control, stage: Stage, one: Dictionary, y: float, there: float) -> float:
	var ink: Color = Color(MAIN if one["main"] else SIDE, there)
	var tag: String = Words.say(one["tag"])
	var font: Font = PaperTheme.font()
	var tag_wide: float = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 10.0
	on.draw_rect(Rect2(LEFT, y, tag_wide, 21.0), ink)
	on.draw_string(font, Vector2(LEFT + 5.0, y + 16.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(PaperTheme.PAPER, there))
	var x: float = LEFT + tag_wide + 7.0
	_line(on, Vector2(x, y + 17.0), one["name"], 18, there)
	if one["at"] != Vector3.INF:
		x += font.get_string_size(one["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0
		var way: Vector3 = (one["at"] - stage.hero.position) * Vector3(1, 0, 1)
		if way.length() > LEAST:
			var ahead: Vector3 = (-stage.camera.basis.z * Vector3(1, 0, 1)).normalized()
			_arrow(on, Vector2(x, y + 11.0), Vector2(way.dot(stage.camera.basis.x), -way.dot(ahead)).normalized(), ink)
			_line(on, Vector2(x + 14.0, y + 17.0), "%d" % roundi(way.length()), 16, there)
	y += 25.0
	var need: Vector2 = font.get_multiline_string_size(one["text"], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16)
	var at: Vector2 = Vector2(LEFT, y + 14.0)
	on.draw_multiline_string_outline(font, at, one["text"], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16, 3, 5, Color(PaperTheme.PAPER, 0.9 * there))
	on.draw_multiline_string(font, at, one["text"], HORIZONTAL_ALIGNMENT_LEFT, WIDE, 16, 3, Color(PaperTheme.INK, there))
	return y + minf(need.y, font.get_height(16) * 3.0)


static func _line(on: Control, at: Vector2, text: String, size: int, there: float) -> void:
	on.draw_string_outline(PaperTheme.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(PaperTheme.PAPER, 0.9 * there))
	on.draw_string(PaperTheme.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(PaperTheme.INK, there))


static func _arrow(on: Control, at: Vector2, to: Vector2, ink: Color) -> void:
	var side: Vector2 = to.orthogonal() * 6.0
	on.draw_circle(at, 11.0, Color(PaperTheme.PAPER, 0.8 * ink.a), true, -1.0, true)
	on.draw_colored_polygon(PackedVector2Array([at + to * 10.0, at - to * 6.0 + side, at - to * 2.0, at - to * 6.0 - side]), ink)
