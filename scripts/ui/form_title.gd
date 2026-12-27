class_name FormTitle
extends Control
## The name of a great form, written beside whoever performs it: for every ultimate, and for every strong attack of a master.

const LIFE: float = 1.1

var _arena: Node
var _written: Array[Dictionary] = []


func _init(arena: Node) -> void:
	_arena = arena
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	Events.began_form.connect(func(who: Fighter, move: Dictionary) -> void:
		var cost: float = move["qi"]
		if cost >= 40.0 or cost > 0.0 and who.build.tier_of(who.style()["id"]) >= Build.TOP:
			_written.append({"who": who, "text": move["name"], "age": 0.0, "big": cost >= 40.0}))


func _process(delta: float) -> void:
	if _written.is_empty():
		return
	for one: Dictionary in _written.duplicate():
		one["age"] += delta
		if one["age"] > LIFE or not is_instance_valid(one["who"]):
			_written.erase(one)
	queue_redraw()


func _draw() -> void:
	var eye: Camera3D = _arena.camera
	for one: Dictionary in _written:
		var who: Fighter = one["who"]
		var at: Vector2 = eye.unproject_position(who.position + Vector3(0, 2.2, 0)) + Vector2(70, -30)
		var size: int = 44 if one["big"] else 28
		var text: String = one["text"]
		var shown: float = one["age"] / LIFE
		if Words.language != "zh":  # letters stand beside each other
			var seen: float = clampf(shown * 14.0, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, shown)) * who.faint
			draw_string_outline(PaperTheme.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * 0.7), 8, Color(PaperTheme.PAPER, seen * 0.8))
			draw_string(PaperTheme.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * 0.7), Color(who.tint.lerp(PaperTheme.INK, 0.55), seen))
			continue
		for i: int in text.length():
			# The characters appear one after another, as if written, and fade together.
			var there: float = clampf((shown - i * 0.05) * 14.0, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, shown)) * who.faint
			var spot: Vector2 = at + Vector2(0, i * size * 1.05)
			draw_string_outline(PaperTheme.font(), spot, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(PaperTheme.PAPER, there * 0.8))
			draw_string(PaperTheme.font(), spot, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(who.tint.lerp(PaperTheme.INK, 0.55), there))
