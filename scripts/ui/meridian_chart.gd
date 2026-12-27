class_name MeridianChart
extends Control
## 经脉图: the ten levels of an art as points on a sitting figure. At a breakthrough the line forks into the two 变招.
## It only shows and reports a touch; Ledger decides what that means.

signal touched(level: int)
signal wants(place: int, pick: int)  ## a fork was touched

const SIZE: Vector2 = Vector2(430, 486)
const STEP: float = 45.0

var level: int = 1
var chosen: int = 1  ## the point that is looked at
var ripe: bool = false
var share: float = 0.0  ## of the way to the next level
var forks: Dictionary[int, Array] = {}  ## level -> [name of the one way, name of the other, the pick]
var ink: Color = PaperTheme.INK


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	for at: int in range(1, Mastery.TOP + 1):
		var point: Button = _spot(place_of(at), Vector2(64, STEP - 2.0))
		point.name = "Point%d" % at
		if at == chosen:
			point.set_meta("first", true)
		point.pressed.connect(func() -> void: touched.emit(at), CONNECT_DEFERRED)
	for at: int in forks:
		for pick: int in 2:
			var node: Button = _spot(_end(at, pick), Vector2(104, 42))
			node.name = "Fork%d_%d" % [at, pick]
			node.text = forks[at][pick]
			if Words.language != "zh":
				node.add_theme_font_size_override("font_size", 14)
			node.modulate.a = 1.0 if at <= level else 0.5
			if at <= level and int(forks[at][2]) == pick:
				PaperTheme.main(node)
			node.pressed.connect(func() -> void: wants.emit(Mastery.tier_of(at) - 1, pick), CONNECT_DEFERRED)


func _spot(middle: Vector2, wide: Vector2) -> Button:
	var made: Button = Button.new()
	made.size = wide
	made.position = middle - wide * 0.5
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	if wide.x < 80.0:
		made.flat = true
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			made.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(made)
	return made


static func place_of(at: int) -> Vector2:
	return Vector2(SIZE.x * 0.5 + sin(at * 0.9) * 7.0, SIZE.y - 26.0 - (at - 1) * STEP - (6.0 if at == 10 else 0.0))


static func _end(at: int, pick: int) -> Vector2:
	return place_of(at) + Vector2(-140.0 if pick == 0 else 140.0, -13.0 if at < 10 else 10.0)


func _draw() -> void:
	_figure()
	for at: int in forks:
		for pick: int in 2:
			var taken: bool = at <= level and int(forks[at][2]) == pick
			var from: Vector2 = place_of(at)
			var to: Vector2 = _end(at, pick)
			var line: PackedVector2Array = []
			for i: int in 13:
				line.append(from.bezier_interpolate(from + Vector2((to.x - from.x) * 0.5, 0), Vector2((from.x + to.x) * 0.5, to.y), to, i / 12.0))
			draw_polyline(line, Color(PaperTheme.INK, 0.9 if taken else 0.25), 4.0 if taken else 2.0, true)
	for at: int in range(1, Mastery.TOP):
		var from: Vector2 = place_of(at)
		var to: Vector2 = place_of(at + 1)
		draw_line(from, to, Color(PaperTheme.INK, 0.25), 3.0, true)
		if at < level:
			draw_line(from, to, ink, 5.0, true)
		elif at == level:
			draw_line(from, from.lerp(to, share), ink, 5.0, true)
	for at: int in range(1, Mastery.TOP + 1):
		var big: float = 15.0 if at in Mastery.GATES else 10.0
		var here: Vector2 = place_of(at)
		draw_circle(here, big, PaperTheme.PAPER)
		if at <= level:
			draw_circle(here, big - 3.0, ink)
		elif ripe and at == level + 1:
			draw_circle(here, big - 3.0, PaperTheme.SEAL)
		draw_arc(here, big, 0.0, TAU, 28, PaperTheme.SEAL if ripe and at == level + 1 else PaperTheme.INK, 2.0, true)
		if at == chosen:
			draw_arc(here, big + 6.0, 0.0, TAU, 32, PaperTheme.SEAL, 2.5, true)


## Somebody who sits with crossed legs and the hands on the knees, in thin ink.
func _figure() -> void:
	var faint: Color = Color(PaperTheme.INK, 0.10)
	var x: float = SIZE.x * 0.5
	var body: PackedVector2Array = []
	var half: PackedVector2Array = [Vector2(13, 118), Vector2(20, 132), Vector2(62, 150), Vector2(80, 172), Vector2(92, 240), Vector2(122, 316), Vector2(150, 352), Vector2(172, 392), Vector2(166, 426),
		Vector2(120, 446), Vector2(40, 452)]
	for spot: Vector2 in half:
		body.append(Vector2(x + spot.x, spot.y))
	for i: int in range(half.size() - 1, -1, -1):
		body.append(Vector2(x - half[i].x, half[i].y))
	draw_colored_polygon(body, faint)
	draw_circle(Vector2(x, 80), 37.0, faint)
	draw_circle(Vector2(x, 36), 13.0, faint)
	var line: Color = Color(PaperTheme.INK, 0.22)
	draw_arc(Vector2(x, 80), 37.0, 0.0, TAU, 40, line, 2.0, true)
	draw_polyline(body, line, 2.5, true)
	for side: float in [-1.0, 1.0]:
		draw_polyline([Vector2(x + 56 * side, 214), Vector2(x + 64 * side, 296), Vector2(x + 112 * side, 352)] as PackedVector2Array, line, 2.0, true)
		draw_polyline([Vector2(x + 150 * side, 396), Vector2(x + 70 * side, 392), Vector2(x - 24 * side, 430)] as PackedVector2Array, line, 2.0, true)
