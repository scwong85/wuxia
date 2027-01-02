class_name ZonePaint
## Paints the ground of a zone from its layout, a dot for every metre: worn path in red, mud in green, sand in blue. A
## layout with "green" is farming country: ploughed fields take the place of the mud, and meadows that of the sand. The shader
## of the ground gives it ragged edges. The picture for the map comes from the same paint, with rocks and houses on it.

const WHAT: Dictionary[String, int] = {"path": 0, "mud": 1, "field": 1, "sand": 2, "meadow": 2}
const MAP: int = 2  ## dots of the map for a metre
const PAPER: Color = Color(0.90, 0.87, 0.78)
const PATH: Color = Color(0.72, 0.60, 0.44)
const MUD: Color = Color(0.72, 0.68, 0.61)
const SAND: Color = Color(0.93, 0.87, 0.70)
const FIELD: Color = Color(0.78, 0.70, 0.55)
const MEADOW: Color = Color(0.80, 0.85, 0.66)
const CANES: Color = Color(0.55, 0.64, 0.45)
const GORGE: Color = Color(0.36, 0.40, 0.42)
const WATER: Color = Color(0.50, 0.65, 0.70)
const ROCK: Color = Color(0.42, 0.42, 0.40)
const EDGE: Color = Color(0.60, 0.55, 0.46)
const HOUSE: Color = Color(0.50, 0.30, 0.24)

var ground: Texture2D
var _green: bool
var _size: Vector2i
var _half: Vector2
var _dots: PackedByteArray = []


func _init(layout: Dictionary, terrain: Terrain) -> void:
	_half = terrain.half
	_green = layout.get("green", false)
	_size = Vector2i(_half * 2.0)
	_dots.resize(_size.x * _size.y * 3)
	for one: Dictionary in layout["paint"]:
		var part: int = WHAT[one["what"]]
		if one.has("points"):
			for i: int in one["points"].size() - 1:
				_stroke(Terrain.pair(one["points"][i]), Terrain.pair(one["points"][i + 1]), float(one["wide"]) * 0.5, part)
		else:
			_blot(Terrain.pair(one["at"]), Terrain.pair(one["size"]) * 0.5, part)
	ground = ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, _dots))
	terrain.picture = _map(terrain)


func _dab(x: int, y: int, part: int, strength: float) -> void:
	if x >= 0 and y >= 0 and x < _size.x and y < _size.y and strength > 0.0:
		var at: int = (y * _size.x + x) * 3 + part
		_dots[at] = maxi(_dots[at], int(minf(strength, 1.0) * 255.0))


func _stroke(from: Vector2, to: Vector2, wide: float, part: int) -> void:
	from += _half
	to += _half
	var a: Vector2i = Vector2i(from.min(to) - Vector2(wide + 1.5, wide + 1.5))
	var b: Vector2i = Vector2i(from.max(to) + Vector2(wide + 1.5, wide + 1.5))
	for y: int in range(a.y, b.y + 1):
		for x: int in range(a.x, b.x + 1):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			_dab(x, y, part, (wide + 1.0 - p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to))) * 0.5)


func _blot(at: Vector2, half: Vector2, part: int) -> void:
	at += _half
	for y: int in range(int(at.y - half.y), int(at.y + half.y) + 1):
		for x: int in range(int(at.x - half.x), int(at.x + half.x) + 1):
			_dab(x, y, part, (1.0 - ((Vector2(x + 0.5, y + 0.5) - at) / half).length()) * 3.0)


func _map(terrain: Terrain) -> Image:
	var made: PackedByteArray = []
	made.resize(_size.x * _size.y * 3)
	for i: int in _size.x * _size.y:
		var ink: Color = PAPER
		if _dots[i * 3 + 2] > 100:
			ink = MEADOW if _green else SAND
		if _dots[i * 3 + 1] > 100:
			ink = FIELD if _green else MUD
		if _dots[i * 3] > 100:
			ink = PATH
		made[i * 3] = ink.r8
		made[i * 3 + 1] = ink.g8
		made[i * 3 + 2] = ink.b8
	var map: Image = Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, made)
	map.resize(_size.x * MAP, _size.y * MAP, Image.INTERPOLATE_BILINEAR)
	for cell: Vector2i in terrain.canes:
		cane(map, cell, _half, CANES.darkened(0.06 * ((cell.x * 7 + cell.y * 3) % 3)))
	for one: Dictionary in terrain.waters:
		stamp(map, one, _half, GORGE if one.get("gorge", false) else WATER)
	for one: Dictionary in terrain.levels:
		_edge(map, one)
	for one: Dictionary in terrain.solids:
		if one.has("level"):
			continue
		if float(one["top"]) - float(one.get("lift", 0.0)) > Terrain.STEP:
			stamp(map, one, _half, HOUSE if one.has("ridge") else PATH if one["round"] and float(one["top"]) < 1.0 and (one["half"] as Vector2).x > 8.0 else ROCK)
	return map


## A terrace is a line around lighter ground, and its steps are part of the path.
func _edge(map: Image, one: Dictionary) -> void:
	var half: Vector2 = one["half"]
	if minf(half.x, half.y) < 6.0:
		stamp(map, one, _half, PATH)
		return
	var from: Vector2 = (one["at"] as Vector2) - half
	for side: Rect2 in [Rect2(from, Vector2(half.x * 2.0, 1)), Rect2(from + Vector2(0, half.y * 2.0 - 1.0), Vector2(half.x * 2.0, 1)), Rect2(from, Vector2(1, half.y * 2.0)), Rect2(from + Vector2(half.x * 2.0 - 1.0, 0), Vector2(1, half.y * 2.0))]:
		map.fill_rect(Rect2i(Vector2i((side.position + _half) * MAP), Vector2i(side.size * MAP)), EDGE)


## One cell of a thicket, see Terrain.canes.
static func cane(map: Image, cell: Vector2i, half_land: Vector2, ink: Color) -> void:
	var from: Vector2i = Vector2i((Vector2(cell) * Terrain.CANE + half_land) * MAP)
	var to: Vector2i = Vector2i((Vector2(cell + Vector2i.ONE) * Terrain.CANE + half_land) * MAP)
	map.fill_rect(Rect2i(from, to - from), ink)


static func stamp(map: Image, one: Dictionary, half_land: Vector2, ink: Color) -> void:
	var half: Vector2 = one["half"]
	var reach: float = half.x if one["round"] else half.length()
	var at: Vector2 = one["at"]
	var from: Vector2i = Vector2i(((at + half_land - Vector2(reach, reach)) * MAP).max(Vector2.ZERO))
	var to: Vector2i = Vector2i(((at + half_land + Vector2(reach, reach)) * MAP).min(Vector2(map.get_size() - Vector2i.ONE)))
	if not one["round"] and is_zero_approx(one["turn"]):
		map.fill_rect(Rect2i(from, to - from).intersection(Rect2i(Vector2i(((at + half_land - half) * MAP).max(Vector2.ZERO)), Vector2i(half * 2.0 * MAP))), ink)
		return
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			if Terrain.covers(one, (Vector2(x, y) + Vector2(0.5, 0.5)) / MAP - half_land):
				map.set_pixel(x, y, ink)
