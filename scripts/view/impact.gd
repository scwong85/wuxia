class_name Impact
extends Node
## Makes a hit felt. It listens to Events and plays ink, camera and sound together; the white flash and the
## hit-stop belong to the fighters themselves.

var marks: InkMarks
var camera: FightCamera
var sound: FightSound
var watched: Fighter  ## the camera only answers to this fighter's fights
var now: float = 0.0
var _later: Array[Dictionary] = []


func _init(ink: InkMarks, eye: FightCamera, ear: FightSound, hero: Fighter) -> void:
	marks = ink
	camera = eye
	sound = ear
	watched = hero


func _ready() -> void:
	Events.hit_landed.connect(_on_hit)
	Events.parried.connect(_on_parried)
	Events.posture_broken.connect(_on_broken)
	Events.finished.connect(_on_finished)
	Events.swung.connect(_on_swung)
	Events.dodged.connect(func(who: Fighter) -> void: sound.play("dodge", _quiet(who)))
	Events.swapped.connect(func(who: Fighter) -> void: sound.play("swap", _quiet(who)))


func tick(time: float) -> void:
	now = time
	for i: int in range(_later.size() - 1, -1, -1):
		if time >= _later[i]["at"]:
			(_later[i]["do"] as Callable).call()
			_later.remove_at(i)


func _on_hit(hit: Dictionary) -> void:
	var family: Dictionary = StyleData.family(hit["family"])
	var heavy: bool = hit["heavy"]
	var attacker: Fighter = hit["attacker"]
	var ink: Color = Color(attacker.tint, 0.85)
	var spill: Callable = func() -> void: marks.splash(hit["at"], hit["direction"], now, ink, (1.7 if heavy else 1.0) * attacker.faint)
	# A heavy clean cut opens a moment after the blade has passed. Light hits answer at once.
	if heavy and family["splashDelayMs"] > 0.0:
		_later.append({"at": now + float(family["splashDelayMs"]) / 1000.0, "do": spill})
	else:
		spill.call()
	var quiet: float = _quiet(attacker)
	sound.play("contact_" + family["sound"], (0.0 if heavy else -3.0) + quiet, 0.9 if heavy else 1.0)
	sound.play("body_heavy" if heavy else "body", (0.0 if heavy else -4.0) + quiet)
	if watched in [attacker, hit["target"]]:
		camera.kick(hit["direction"], 0.75 if heavy else (0.2 if hit["last"] else 0.08))


func _on_parried(hit: Dictionary) -> void:
	sound.play("parry", _quiet(hit["target"]))
	marks.splash(hit["at"], Vector3.UP * 0.6, now, Color(0.93, 0.78, 0.40, 1.0), 1.2)
	if hit["target"] == watched:
		camera.kick(-hit["direction"], 0.6)


func _on_broken(who: Fighter) -> void:
	sound.play("break")
	marks.shock(who.position, 1.3, now, Color(who.tint, 0.6))


func _on_finished(hit: Dictionary) -> void:
	sound.play("finisher", _quiet(hit["attacker"]))
	marks.splash(hit["at"], hit["direction"], now, Color(hit["attacker"].tint, 1.0), 3.0 * hit["attacker"].faint)
	if hit["attacker"] == watched:
		camera.kick(hit["direction"], 1.0)


func _on_swung(who: Fighter, move: Dictionary) -> void:
	var heavy: bool = move.get("heavy", false)
	sound.play("swing_" + str(StyleData.family(who.family())["sound"]) + ("_heavy" if heavy else ""), -2.0 if who == watched else -8.0)
	if move.has("shock"):
		# The ground answers when the blow lands, 45 ms after the swing starts.
		_later.append({"at": now + 0.045, "do": func() -> void:
			marks.shock(who.position + who.facing() * 0.9, float(move["shock"]) * who.faint, now, Color(who.tint, 0.8))
			sound.play("body_heavy", 1.0 + _quiet(who), 0.8)
			if who == watched:
				camera.kick(Vector3.DOWN, 0.9)})


## Decibels to take off for a friend, so the own hits stay clear.
func _quiet(who: Fighter) -> float:
	return -9.0 if who.faint < 1.0 else 0.0
