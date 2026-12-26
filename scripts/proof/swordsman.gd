class_name Swordsman
extends Person
## The hero of the performance proof: runs, and plays the moves of one style with their brush strokes.
## The real `Fighter` and form runner arrive in milestone 1.

signal struck(move: Dictionary, from: Vector3, direction: Vector3)  ## the hit window is open

const SPEED: float = 5.2
const BLEND: float = 0.06
const FINE_STEP: float = 0.004  ## strokes follow the blade this finely at any frame rate

var style: Dictionary
var move: Dictionary = {}
var elapsed: float = 0.0
var strokes: Array[RibbonStroke] = []
var _stroke: RibbonStroke
var _heading: Vector3 = Vector3(0, 0, 1)


func _init(style_id: String) -> void:
	super("Hero", "Sword")
	style = StyleData.load_style(style_id)
	for i: int in 4:
		var stroke: RibbonStroke = RibbonStroke.new()
		strokes.append(stroke)
		add_child(stroke)
	play(str(style["stance"]), 0.0)


func busy() -> bool:
	return not move.is_empty() and elapsed * 1000.0 < float(move["cancelFromMs"])


func start(id: String, direction: Vector3) -> bool:
	if busy():
		return false
	_end_stroke(0.0)
	move = style["moves"][id]
	elapsed = 0.0
	_heading = direction.normalized()
	face(_heading)
	play(str(move["clip"]), BLEND, float(move["clipSpeed"]), float(move["clipFromMs"]) / 1000.0)
	return true


func walk(direction: Vector3, delta: float) -> void:
	if busy():
		return
	if direction.length() > 0.1:
		_end_stroke(0.0)
		move = {}
		position += direction.limit_length(1.0) * SPEED * delta
		face(direction)
		if player.current_animation != "run":
			play("run", 0.1, 1.15)
	elif move.is_empty() and player.current_animation != str(style["stance"]):
		play(str(style["stance"]), 0.18)


## `now` is the time at the end of this frame, `view` points from the scene to the camera.
func advance(delta: float, now: float, view: Vector3) -> void:
	if move.is_empty():
		tick(delta)
		return
	var left: float = delta
	while left > 0.0:
		var ms: float = elapsed * 1000.0
		var drawing: bool = ms < float(move["strokeMs"][1]) and ms + left * 1000.0 >= float(move["strokeMs"][0])
		var part: float = minf(left, FINE_STEP) if drawing else left
		_step(part, now - left + part)
		left -= part
	if _stroke != null:
		_stroke.draw(view)
	if elapsed * 1000.0 >= float(move["lengthMs"]):
		_end_stroke(now)
		move = {}
		play(str(style["stance"]), 0.18)


func _step(delta: float, time: float) -> void:
	var before: float = elapsed * 1000.0
	elapsed += delta
	var after: float = elapsed * 1000.0
	tick(delta)
	# The dash covers its distance from just before the hit window to its end.
	var from: float = float(move["hitWindowMs"][0]) - 50.0
	var to: float = float(move["hitWindowMs"][1])
	position += _heading * float(move["dash"]) * (smoothstep(from, to, after) - smoothstep(from, to, before))
	var hit_at: float = float(move["hitWindowMs"][0])
	if before < hit_at and after >= hit_at:
		struck.emit(move, position, _heading)
	if after >= float(move["strokeMs"][0]) and after <= float(move["strokeMs"][1]):
		if _stroke == null:
			_stroke = strokes.pop_front()
			strokes.append(_stroke)
			_stroke.start(move["stroke"])
		var line: PackedVector3Array = weapon_line()
		_stroke.add(line[0], line[1], time)
	elif _stroke != null and after > float(move["strokeMs"][1]):
		_stroke.finish(time)
		_stroke = null


func _end_stroke(time: float) -> void:
	if _stroke != null:
		_stroke.finish(time if time > 0.0 else _stroke.path.births[-1])
		_stroke = null


func tick_strokes(now: float) -> void:
	for stroke: RibbonStroke in strokes:
		stroke.tick(now)
