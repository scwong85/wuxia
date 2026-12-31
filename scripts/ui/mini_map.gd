class_name MiniMap
extends Control
## The present place in a corner of the screen, with north up as the camera sees it. The ground is drawn once and only moved
## after that; the marks on it are drawn anew. What is out of reach but matters stands at the edge. A press opens the map page.

const SIDE: float = 150.0
const PER_METRE: float = 4.2
const EDGE: float = 9.0
const INKS: Dictionary[String, Color] = {"foe": PaperTheme.SEAL, "calm": Color(0.45, 0.42, 0.40), "friend": Color(0.25, 0.47, 0.55), "person": PaperTheme.INK, "news": PaperTheme.SEAL,
	"exit": PaperTheme.INK, "gate": PaperTheme.SEAL, "find": PaperTheme.GOOD, "board": Color(0.62, 0.45, 0.14), "goal": Color(0.10, 0.36, 0.38), "last": PaperTheme.SEAL, "bundle": PaperTheme.GOOD}
const FAR: PackedStringArray = ["news", "exit", "gate", "goal", "last", "bundle"]  ## these are shown at the edge

var _stage: Stage
var _ground: Ground
var _marks: Control
var _of: Terrain  ## what the ground was drawn from
var _was_window: bool = false
var _picture: Texture2D  ## of a zone, see ZonePaint


func _init(stage: Stage) -> void:
	_stage = stage


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * SIDE
	size = custom_minimum_size
	clip_contents = true
	_ground = Ground.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ground)
	_marks = Control.new()
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_stage.open_map()


func _process(_delta: float) -> void:
	if not visible:
		return
	if _of != Fighter.land:
		_of = Fighter.land
		_ground.land = _of
		_ground.queue_redraw()
		_picture = ImageTexture.create_from_image(_of.picture) if _of != null and _of.picture != null else null
	_ground.position = size * 0.5 - Fighter.flat(_stage.hero.position) * PER_METRE
	_marks.queue_redraw()
	if _picture != null or _was_window:
		queue_redraw()


## The picture of the land has changed.
func look_again() -> void:
	_of = null


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(PaperTheme.PAPER, 0.88))
	_was_window = _picture != null
	if _picture != null:
		_draw_window()


## The part of a zone around the hero, and over it what this hero has not seen yet.
func _draw_window() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(PaperTheme.INK, 0.16))  # beyond the edge nobody can go
	var part: Rect2 = Rect2(Fighter.flat(_stage.hero.position) + _of.half - size * 0.5 / PER_METRE, size / PER_METRE)  # in metres from the corner
	var there: Rect2 = part.intersection(Rect2(Vector2.ZERO, _of.half * 2.0))
	if not there.has_area():
		return
	var on_map: Rect2 = Rect2((there.position - part.position) * PER_METRE, there.size * PER_METRE)
	for sheet: Texture2D in [_picture, _stage.map_veil()] as Array[Texture2D]:
		if sheet != null:
			var dots: Vector2 = sheet.get_size() / (_of.half * 2.0)
			draw_texture_rect_region(sheet, on_map, Rect2(there.position * dots, there.size * dots))


## Where a spot of the world lies on the map, and whether it is in sight there.
func spot(at: Vector3) -> Vector2:
	return size * 0.5 + (Fighter.flat(at) - Fighter.flat(_stage.hero.position)) * PER_METRE


func _draw_marks() -> void:
	var inside: Rect2 = Rect2(Vector2.ZERO, size).grow(-EDGE)
	for one: Dictionary in _stage.map_points():
		var at: Vector2 = spot(one["at"])
		var kind: String = one["kind"]
		if not inside.has_point(at):
			if not FAR.has(kind):
				continue
			at = at.clamp(inside.position, inside.end)
		var ink: Color = INKS[kind]
		match kind:
			"exit", "gate", "goal":
				_marks.draw_colored_polygon([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)] as PackedVector2Array, ink)
			"news":
				_marks.draw_circle(at, 7.0, ink, true, -1.0, true)
				_marks.draw_string(PaperTheme.font(), at + Vector2(-7, 5), "!", HORIZONTAL_ALIGNMENT_CENTER, 14, 14, PaperTheme.PAPER)
			"bundle":
				_marks.draw_circle(at, 7.0, ink, true, -1.0, true)
				_marks.draw_string(PaperTheme.font(), at + Vector2(-7, 5), "包", HORIZONTAL_ALIGNMENT_CENTER, 14, 12, PaperTheme.PAPER)
			"board":
				_marks.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), ink)
			_:
				_marks.draw_circle(at, 3.0 if kind == "find" else 4.0, ink, true, -1.0, true)
	# The hero is a small arrow.
	var way: Vector2 = Fighter.flat(_stage.hero.facing()).normalized()
	var side: Vector2 = way.orthogonal()
	var here: Vector2 = size * 0.5
	_marks.draw_colored_polygon([here + way * 9.0, here - way * 6.0 + side * 6.0, here - way * 2.5, here - way * 6.0 - side * 6.0] as PackedVector2Array, PaperTheme.INK)
	if not Settings.on_touch:  # what opens the map of the world
		var press: String = Settings.label("map")
		var wide: float = PaperTheme.font().get_string_size(press, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
		_marks.draw_rect(Rect2(size - Vector2(wide, 19), Vector2(wide, 19)), Color(PaperTheme.PAPER, 0.92))
		_marks.draw_string(PaperTheme.font(), size - Vector2(wide - 5.0, 5), press, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PaperTheme.INK)
	_marks.draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), PaperTheme.INK, false, 2.0)


## Water, houses and rocks, at (0, 0) of the world.
class Ground:
	extends Control

	var land: Terrain

	func _draw() -> void:
		if land == null:
			return
		if land.picture != null:  # hundreds of rocks: painted once, see ZonePaint and _draw_window
			return
		if land.abyss:
			draw_rect(Rect2(Vector2(-900, -900), Vector2(1800, 1800)), Color(PaperTheme.INK, 0.30))
			for one: Dictionary in land.floors:
				_shape(one, PaperTheme.PAPER)
		elif land.half.x < 900.0:  # beyond this nobody can go
			var edge: Vector2 = land.half * PER_METRE
			for strip: Rect2 in [Rect2(-edge.x - SIDE, -edge.y - SIDE, edge.x * 2.0 + SIDE * 2.0, SIDE), Rect2(-edge.x - SIDE, edge.y, edge.x * 2.0 + SIDE * 2.0, SIDE), Rect2(-edge.x - SIDE, -edge.y, SIDE, edge.y * 2.0), Rect2(edge.x, -edge.y, SIDE, edge.y * 2.0)] as Array[Rect2]:
				draw_rect(strip, Color(PaperTheme.INK, 0.16))
		for one: Dictionary in land.waters:
			_shape(one, Color(0.45, 0.62, 0.68, 0.75))
		for one: Dictionary in land.solids:
			_shape(one, Color(PaperTheme.INK, 0.42 if float(one["top"]) > 1.0 else 0.18))

	func _shape(one: Dictionary, ink: Color) -> void:
		var half: Vector2 = one["half"]
		if one["round"]:
			draw_circle((one["at"] as Vector2) * PER_METRE, half.x * PER_METRE, ink, true, -1.0, true)
			return
		var points: PackedVector2Array = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(((half * corner).rotated(-float(one["turn"])) + (one["at"] as Vector2)) * PER_METRE)
		draw_colored_polygon(points, ink)
