class_name Portrait
extends Control
## The face of somebody who speaks, with the expression that goes with the words. Only a few people have one, see data/portraits.json.
## Nobody is shown while a story is told, even when it quotes them. Until somebody's sheet is there, an ink silhouette stands in for them.

const MOODS: PackedStringArray = ["calm", "warm", "stern", "worried", "sad", "startled"]  ## in the order of a sheet
const FOLDER: String = "res://assets/portraits/"
const KEPT: int = 12  ## pictures that are remembered: about 12 MB
const HEAD: Rect2 = Rect2(106, 4, 300, 300)  ## the part of a picture that is shown beside a caption
const LOWER: Dictionary[String, Rect2] = {"shi": Rect2(106, 104, 300, 300), "huo": Rect2(106, 112, 300, 300)}  ## broad people are smaller, and their heads are lower
## How a silhouette holds itself: {turn in degrees, sideways, up}, in shares of its size.
const BEARING: Dictionary[String, Vector3] = {"calm": Vector3.ZERO, "warm": Vector3(3, 0.01, 0.0), "stern": Vector3(-1, 0.02, 0.0), "worried": Vector3(-4, -0.02, -0.01), "sad": Vector3(4, 0.0, -0.035), "startled": Vector3(-3, -0.02, 0.0)}

static var _kept: Array[Texture2D] = []
static var _words: Dictionary[String, String] = {}  ## what is said -> mood, in the present language
static var _names: Dictionary[String, String] = {}  ## as it is written above the words -> id of a person
static var _language: String = ""
static var _gray: ShaderMaterial

var who: String = ""
var mood: String = "calm"
var small: bool = false  ## only the head, on a card of its own
var _picture: Texture2D
var _real: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _learn() -> void:
	if _language == Words.language and not _words.is_empty():
		return
	_language = Words.language
	_words.clear()
	_names.clear()
	for one: String in StyleData.portraits()["moods"]:
		for text: String in StyleData.portraits()["moods"][one]:
			for mark: String in ["", "@"]:
				_words[Words.say(mark + text).trim_prefix(mark)] = one
	for id: String in StyleData.portraits()["people"]:
		_names[Words.say(str(World.person(id)["name"]))] = id


## Who is to be seen while `speaker` says this, as [portrait, mood]. Nobody for a speaker without one and for what is only told.
static func of(speaker: String, text: String, record: HeroRecord = null) -> PackedStringArray:
	_learn()
	if record != null and speaker != "" and speaker == record.name:
		return PackedStringArray([of_hero(record), "stern"])  # a hero is only heard when they shout
	var made: String = mood_of(text)
	var id: String = _names.get(Words.say(speaker), "") if speaker != "" else ""
	return PackedStringArray() if id == "" or made == "told" else PackedStringArray([StyleData.portraits()["people"][id], "taken" if World.person(id).get("taken", false) else made])


static func mood_of(text: String) -> String:
	_learn()
	return _words.get(Words.say(text), "calm")


static func of_hero(record: HeroRecord) -> String:
	return ["man", "woman"][int(record.appearance["gender"])] if record != null else ""


func face(whose: String, how: String = "calm") -> void:
	if whose == who and how == mood and _picture != null:
		return
	who = whose
	mood = how
	_picture = null
	if who != "":
		for one: String in [mood if mood != "taken" else "calm", "calm", "shade"]:
			_picture = _load("%s%s_%s.webp" % [FOLDER, who, one])
			_real = one != "shade"
			if _picture != null:
				break
	material = _drained() if mood == "taken" else null
	visible = _picture != null
	queue_redraw()


static func _load(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var made: Texture2D = load(path)
	_kept.erase(made)
	_kept.append(made)
	if _kept.size() > KEPT:
		_kept.pop_front()
	return made


## One Voice speaks through them: the colour goes out of a calm face.
static func _drained() -> ShaderMaterial:
	if _gray == null:
		_gray = ShaderMaterial.new()
		_gray.shader = Shader.new()
		_gray.shader.code = "shader_type canvas_item;\nvoid fragment() { float l = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)); COLOR.rgb = mix(vec3(l), vec3(0.93, 0.92, 0.89) * l, 0.5) * 1.04; }"
	return _gray


func _draw() -> void:
	if _picture == null:
		return
	if small:
		draw_rect(Rect2(Vector2.ZERO, size), PaperTheme.PAPER)
		draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, size), LOWER.get(who, HEAD) if _real else HEAD)
		draw_rect(Rect2(Vector2.ZERO, size), PaperTheme.INK, false, 2.0)
		if not _real:
			_mark(Vector2(size.x * 0.82, size.y * 0.2), size.x * 0.2)
		return
	if _real:
		draw_texture_rect(_picture, Rect2(Vector2.ZERO, size), false)
		return
	var bearing: Vector3 = BEARING.get(mood, Vector3.ZERO)
	var foot: Vector2 = Vector2(size.x * 0.5, size.y)
	# They lean from the foot up, so that the lower edge stays on the box.
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-tan(deg_to_rad(bearing.x)), 1), foot + Vector2(bearing.y * size.x, 0)))
	var sunk: float = 1.0 + minf(bearing.z, 0.0)
	draw_texture_rect_region(_picture, Rect2(-foot.x, -size.y * sunk, size.x, size.y * sunk), Rect2(0, 0, _picture.get_width(), _picture.get_height() * sunk))
	draw_set_transform(Vector2.ZERO)
	_mark(Vector2(size.x * 0.84, size.y * 0.2), size.x * 0.13)


## A few strokes of the brush say what a silhouette cannot.
func _mark(at: Vector2, wide: float) -> void:
	var lines: Array[PackedVector2Array] = []
	match mood:
		"warm":
			lines = [_curve(func(t: float) -> Vector2: return Vector2(t - 0.5, 0.25 * sin(PI * t)))]
		"stern":
			lines = [PackedVector2Array([Vector2(-0.5, -0.25), Vector2(0.1, 0.1)]), PackedVector2Array([Vector2(0.5, -0.25), Vector2(0.15, 0.3)])]
		"worried":
			lines = [_curve(func(t: float) -> Vector2: return Vector2(t - 0.5, 0.13 * sin(TAU * 1.5 * t)))]
		"sad":
			lines = [_curve(func(t: float) -> Vector2: return Vector2(-0.12 + 0.24 * t * t, t - 0.5))]
		"startled":
			for turn: float in [-0.7, 0.0, 0.7]:
				lines.append(PackedVector2Array([Vector2(0, -0.2).rotated(turn), Vector2(0, -0.62).rotated(turn)]))
	for line: PackedVector2Array in lines:
		var drawn: PackedVector2Array = []
		for p: Vector2 in line:
			drawn.append(at + p * wide)
		if not small:
			draw_polyline(drawn, PaperTheme.PAPER, wide * 0.3, true)
		draw_polyline(drawn, PaperTheme.SEAL, wide * 0.13, true)


static func _curve(shape: Callable) -> PackedVector2Array:
	var made: PackedVector2Array = []
	for i: int in 13:
		made.append(shape.call(i / 12.0))
	return made
