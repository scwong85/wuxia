class_name KindIcon
extends Control
## A small ink drawing for each place of equipment: weapon, robe, shoes and pendant.

const LINES: Dictionary[String, Array] = {
	"weapon": [[4, 20, 8, 16], [5, 13, 11, 19], [8, 16, 20, 4]],
	"robe": [[8, 3, 3, 7, 5, 11, 7, 10, 7, 21, 17, 21, 17, 10, 19, 11, 21, 7, 16, 3, 12, 8, 8, 3], [12, 8, 12, 21]],
	"shoes": [[8, 3, 15, 3, 14, 13, 21, 17, 21, 20, 6, 20, 8, 3]],
	"jade": [[12, 1, 12, 6], [12, 15, 12, 22], [9, 17, 9, 21], [15, 17, 15, 21]],
}

var kind: String


static func put(parent: Node, wanted: String, size_of_it: float = 20.0) -> void:
	var made: KindIcon = KindIcon.new()
	made.kind = wanted
	made.custom_minimum_size = Vector2.ONE * size_of_it
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)


func _draw() -> void:
	var by: float = size.y / 24.0
	for line: Array in LINES.get(kind, []):
		var path: PackedVector2Array = []
		for i: int in range(0, line.size(), 2):
			path.append(Vector2(line[i], line[i + 1]) * by)
		draw_polyline(path, PaperTheme.INK, 2.0 * by, true)
	if kind == "weapon":
		draw_line(Vector2(10, 14) * by, Vector2(20, 4) * by, PaperTheme.INK, 4.0 * by, true)
	elif kind == "jade":
		draw_arc(Vector2(12, 10.5) * by, 4.2 * by, 0.0, TAU, 20, PaperTheme.INK, 2.4 * by, true)
