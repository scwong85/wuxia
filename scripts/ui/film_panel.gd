class_name FilmPanel
extends Control
## Plays a painted film from data/films.json over the game: ink pictures that spread, sway and pass at different depths,
## with a line of text and a piece of music. Any film can be skipped at any time.
##
## A film: {seconds, track, shots, lines: {en, zh}}; each language has its own text at its own times. A shot: {from, to, paper: how long its paper spreads, camera: [[t, x, y, zoom]], layers}.
## A layer: {art, at: [[t, x, y, scale]], alpha: [[t, 0..1]], turn: [[t, degrees]], show: [from, to], depth, even,
## reveal: [from, to, way], sway: [part, "top" or "bottom"], frames, fps or frame: [[t, which]], drift: how many}. All times are
## seconds of the film; places are on a sheet of 1600 x 900, which always fills the window.

signal ended

const SHEET: Vector2 = Vector2(1600, 900)
const WAYS: PackedStringArray = ["spread", "right", "left", "up", "down", "written"]
const AHEAD: float = 4.5  ## seconds before a shot in which its pictures are read, one after another
const LINE: int = 32

var clock: float = 0.0
var _film: Dictionary = {}
var _stage: Node2D
var _shots: Array[Dictionary] = []  ## {about, node, paper, layers: [{about, node, art}]}
var _voice: AudioStreamPlayer
var _skip: Button
var _words: Control
var _rest: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	visible = false
	theme = PaperTheme.make(19)
	add_to_group("over")
	add_to_group("menus")
	_stage = Node2D.new()
	add_child(_stage)
	_words = Control.new()
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_line)
	add_child(_words)
	_skip = Button.new()
	_skip.modulate.a = 0.75
	_skip.set_meta("first", true)
	_skip.pressed.connect(cancel)
	add_child(_skip)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)


static func films() -> Dictionary:
	return StyleData.films()


func start(id: String) -> void:
	_film = films()[id]
	clock = 0.0
	_clear()
	_skip.text = "Skip"
	for about: Dictionary in _film["shots"]:
		_shots.append({"about": about, "node": null, "layers": []})
	while _fetch():  # what is seen first has to be there
		pass
	visible = true
	var volume: float = clampf(float(Settings.kept("music", 0.7)), 0.0, 1.0)
	_voice.stream = load("res://assets/music/%s.ogg" % _film["track"])
	(_voice.stream as AudioStreamOggVorbis).loop = false
	_voice.volume_db = -3.0 + linear_to_db(maxf(volume, 0.001) / 0.7)
	_voice.play()
	show_at(0.0)


func open() -> bool:
	return visible


## Skips the rest.
func cancel() -> void:
	if not visible:
		return
	visible = false
	_voice.stop()
	_clear()
	ended.emit()


func _clear() -> void:
	for shot: Dictionary in _shots:
		if shot["node"] != null:
			(shot["node"] as Node).queue_free()
	_shots.clear()


func _process(delta: float) -> void:
	if not visible:
		return
	clock += minf(delta, 0.1)
	if _voice.playing:  # the picture follows the music
		var heard: float = _voice.get_playback_position()
		if absf(heard - clock) > 0.15:
			clock = maxf(clock, heard) if heard > clock else clock - delta * 0.5
	_rest -= delta
	if _rest <= 0.0:
		_rest = 0.1
		_fetch()
	if clock >= float(_film["seconds"]):
		cancel()
		return
	show_at(clock)


## Reads one more picture that will soon be needed. False when there is none.
func _fetch() -> bool:
	for shot: Dictionary in _shots:
		var about: Dictionary = shot["about"]
		if float(about["from"]) > clock + (0.1 if clock == 0.0 else AHEAD) or clock > float(about["to"]):
			continue
		if shot["node"] == null:
			_open_shot(shot)
			return true
		var layers: Array = shot["layers"]
		if layers.size() < (about["layers"] as Array).size():
			layers.append(_hang((about["layers"] as Array)[layers.size()], shot["node"]))
			return true
	return false


func _open_shot(shot: Dictionary) -> void:
	var node: Node2D = Node2D.new()
	node.visible = false
	_stage.add_child(node)
	_stage.move_child(node, _shots.find(shot) if _shots.find(shot) < _stage.get_child_count() else -1)
	shot["node"] = node
	var paper: ColorRect = ColorRect.new()
	paper.color = Color(str(shot["about"].get("colour", "#f0e9da")))
	paper.size = SHEET * 1.6
	paper.position = -SHEET * 0.3
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.material = _brush(paper.size)
	(paper.material as ShaderMaterial).set_shader_parameter("grain", 0.08)
	node.add_child(paper)
	shot["paper"] = paper


func _brush(shape: Vector2) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = preload("res://shaders/film.gdshader")
	made.set_shader_parameter("ink_noise", preload("res://assets/textures/ink_noise.png"))
	made.set_shader_parameter("shape", shape)
	return made


func _hang(about: Dictionary, parent: Node2D) -> Dictionary:
	var node: Node2D = Node2D.new()
	node.visible = false
	parent.add_child(node)
	var picture: Texture2D = load("res://assets/film/%s.webp" % about["art"])
	var paint: ShaderMaterial = _brush(Vector2(picture.get_size()) / Vector2(float(about.get("frames", 1)), 1))
	if about.has("reveal"):
		paint.set_shader_parameter("way", WAYS.find(about["reveal"][2]))
		if about["reveal"][2] == "written":
			paint.set_shader_parameter("when", load("res://assets/film/%s_when.webp" % about["art"]))
	if about.has("sway"):
		paint.set_shader_parameter("sway", float(about["sway"][0]))
		paint.set_shader_parameter("pinned", 1.0 if about["sway"][1] == "bottom" else 0.0)
	for i: int in int(about.get("drift", 1)):
		var one: Sprite2D = Sprite2D.new()
		one.texture = picture
		one.hframes = int(about.get("frames", 1))
		one.material = paint
		node.add_child(one)
	return {"about": about, "node": node, "paint": paint}


## Puts everything where it is at this second.
func show_at(now: float) -> void:
	var view: Vector2 = get_viewport_rect().size
	var fill: float = maxf(view.x / SHEET.x, view.y / SHEET.y)
	_stage.scale = Vector2.ONE * fill
	_stage.position = (view - SHEET * fill) * 0.5
	_skip.position = Vector2(view.x - _skip.size.x - 20.0, 16.0)
	for shot: Dictionary in _shots:
		var about: Dictionary = shot["about"]
		if shot["node"] == null:
			continue
		var node: Node2D = shot["node"]
		if now > float(about["to"]):
			node.queue_free()
			shot["node"] = null
			(shot["layers"] as Array).clear()
			continue
		node.visible = now >= float(about["from"])
		if node.visible:
			_show_shot(shot, now)
	_words.queue_redraw()


func _show_shot(shot: Dictionary, now: float) -> void:
	var about: Dictionary = shot["about"]
	var paper: ShaderMaterial = (shot["paper"] as ColorRect).material
	var spread: float = float(about.get("paper", 0.0))
	paper.set_shader_parameter("reveal", 1.0 if spread <= 0.0 else clampf((now - float(about["from"])) / spread, 0.0, 1.0))
	if about.has("leaves"):
		(shot["paper"] as ColorRect).color.a = clampf(1.0 - (now - float(about["leaves"])) / (float(about["to"]) - float(about["leaves"])), 0.0, 1.0)
	var eye: PackedFloat64Array = at_time(about.get("camera", [[0, 0, 0, 1]]), now)
	for layer: Dictionary in shot["layers"]:
		_show_layer(layer, now, eye)


func _show_layer(layer: Dictionary, now: float, eye: PackedFloat64Array) -> void:
	var about: Dictionary = layer["about"]
	var node: Node2D = layer["node"]
	var show: Array = about.get("show", [0.0, INF])
	var there: float = at_time(about["alpha"], now)[0] if about.has("alpha") else 1.0
	node.visible = now >= float(show[0]) and now < float(show[1]) and there > 0.003 and (not about.has("reveal") or now > float(about["reveal"][0]))
	if not node.visible:
		return
	var place: PackedFloat64Array = at_time(about["at"], now, about.get("even", false))
	var depth: float = float(about.get("depth", 1.0))
	var near: float = 1.0 + (eye[2] - 1.0) * depth
	node.position = SHEET * 0.5 + (Vector2(place[0], place[1]) - SHEET * 0.5 - Vector2(eye[0], eye[1]) * depth) * near
	node.scale = Vector2.ONE * place[2] * near
	node.rotation_degrees = at_time(about["turn"], now)[0] if about.has("turn") else 0.0
	node.modulate.a = there
	var paint: ShaderMaterial = layer["paint"]
	paint.set_shader_parameter("clock", now)
	if about.has("reveal"):
		paint.set_shader_parameter("reveal", clampf((now - float(about["reveal"][0])) / (float(about["reveal"][1]) - float(about["reveal"][0])), 0.0, 1.0))
	var which: int = 0
	if about.has("frame"):
		for one: Array in about["frame"]:
			which = int(one[1]) if now >= float(one[0]) else which
	elif about.has("fps"):
		which = int(now * float(about["fps"])) % int(about["frames"])
	for i: int in node.get_child_count():
		var one: Sprite2D = node.get_child(i)
		one.frame = which
		if about.has("drift"):  # leaves: each on its own way, always the same way
			var seedling: float = float(i) * 0.6180339
			var gone: float = fposmod(seedling + now * (0.10 + 0.05 * fposmod(seedling * 7.0, 1.0)), 1.0)
			one.position = Vector2(lerpf(900.0, -900.0, gone), (fposmod(seedling * 5.0, 1.0) - 0.6) * 800.0 + gone * 320.0 + sin(now * 2.0 + i * 1.7) * 26.0)
			one.rotation = now * (1.0 + fposmod(seedling * 3.0, 1.0)) + i
			one.scale = Vector2.ONE * (0.5 + 0.5 * fposmod(seedling * 11.0, 1.0))


## The values between two moments of a list [[t, a, b, ...]], with a soft start and end unless `even`.
static func at_time(keys: Array, now: float, even: bool = false) -> PackedFloat64Array:
	var before: Array = keys[0]
	var after: Array = keys[0]
	for one: Array in keys:
		after = one
		if float(one[0]) > now:
			break
		before = one
	var long: float = float(after[0]) - float(before[0])
	var share: float = clampf((now - float(before[0])) / long, 0.0, 1.0) if long > 0.0 else 1.0
	if not even:
		share = share * share * (3.0 - 2.0 * share)
	var made: PackedFloat64Array = []
	for i: int in range(1, before.size()):
		made.append(lerpf(float(before[i]), float(after[i]), share))
	return made


func _draw_line() -> void:
	for one: Dictionary in _film.get("lines", {}).get(Words.language, []):
		var there: float = minf(clampf((clock - float(one["from"])) / 0.5, 0.0, 1.0), clampf((float(one["to"]) - clock) / 0.4, 0.0, 1.0))
		if there <= 0.0:
			continue
		var light: bool = one.get("light", false)
		var ink: Color = PaperTheme.PAPER if light else PaperTheme.INK
		var rim: Color = PaperTheme.INK if light else PaperTheme.PAPER
		var size_of_it: int = 60 if one.get("title", false) else LINE
		var wide: float = minf(_words.size.x - 80.0, 1100.0)
		var text: String = one["text"]
		var font: Font = PaperTheme.font()
		var tall: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, size_of_it).y
		var from: Vector2 = Vector2((_words.size.x - wide) * 0.5, _words.size.y * (0.90 if not one.get("title", false) else 0.30) - tall + size_of_it)
		if not one.get("title", false):  # a veil of paper, so that every line can be read
			var under: Rect2 = Rect2(from.x - 60.0, from.y - size_of_it - 16.0, wide + 120.0, tall + 34.0)
			var clear: Color = Color(rim, 0.0)
			var veil: Color = Color(rim, 0.72 * there)
			var middle: float = under.get_center().x
			for side: float in [under.position.x, under.end.x]:
				_words.draw_polygon([Vector2(side, under.position.y), Vector2(middle, under.position.y), Vector2(middle, under.get_center().y), Vector2(side, under.get_center().y)], [clear, clear, veil, clear])
				_words.draw_polygon([Vector2(side, under.get_center().y), Vector2(middle, under.get_center().y), Vector2(middle, under.end.y), Vector2(side, under.end.y)], [clear, veil, clear, clear])
		_words.draw_multiline_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size_of_it, -1, 12, Color(rim, 0.95 * there))
		_words.draw_multiline_string(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size_of_it, -1, Color(ink, there))
