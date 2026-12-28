class_name Impact
extends Node
## Makes a hit felt. It listens to Events and plays ink, camera and sound together; the white flash and the
## hit-stop belong to the fighters themselves.

const EARTH: Color = Color(0.62, 0.36, 0.14, 1.0)
const MOON: Color = Color(0.56, 0.70, 0.84, 1.0)
const LEAF: Color = Color(0.30, 0.56, 0.30, 1.0)
const GOLD: Color = Color(0.93, 0.70, 0.22, 1.0)

var marks: InkMarks
var camera: FightCamera
var sound: FightSound
var watched: Fighter  ## the camera only answers to this fighter's fights
var rain: InkRain = InkRain.new()
var glyph: GroundGlyph = GroundGlyph.new()
var planted: Planted = Planted.new()
var now: float = 0.0
var _rained: Dictionary[Fighter, FormClock] = {}  ## whose running form has brought its rain
var _later: Array[Dictionary] = []
var _shadows: Array[Afterimage] = []
var _strokes: Dictionary[Fighter, Dictionary] = {}  ## the last stroke of whoever leaves afterimages: {clip, at, speed}


func _init(ink: InkMarks, eye: FightCamera, ear: FightSound, hero: Fighter) -> void:
	marks = ink
	camera = eye
	sound = ear
	watched = hero


func _ready() -> void:
	add_child(rain)
	add_child(glyph)
	add_child(planted)
	Events.hit_landed.connect(_on_hit)
	Events.thing_struck.connect(_on_thing)
	Events.parried.connect(_on_parried)
	Events.posture_broken.connect(_on_broken)
	Events.finished.connect(_on_finished)
	Events.art_shown.connect(_on_art)
	Events.deflected.connect(func(who: Fighter, at: Vector3) -> void:
		sound.play("parry", _quiet(who) - 4.0, 1.4)
		marks.splash(at, Vector3.UP * 0.5, now, Color(0.93, 0.78, 0.40, 1.0), 0.5))
	Events.swung.connect(_on_swung)
	Events.phase_begun.connect(func(who: Foe, _phase: Dictionary) -> void:
		sound.play("break", 0.0, 0.7)
		marks.shock(who.position, 3.2, now, Color(who.tint, 0.5))
		camera.kick(Vector3.DOWN, 1.0))
	Events.dodged.connect(func(who: Fighter) -> void: sound.play("dodge", _quiet(who)))
	Events.leapt.connect(func(who: Fighter) -> void:
		sound.play("dodge", _quiet(who) - 1.0, 0.75)
		marks.stain(who.position, 0.7, now, Color(who.tint, 0.4), InkMarks.Mark.RING))
	Events.landed.connect(func(who: Fighter) -> void:
		var wet: bool = Fighter.land.wet(Fighter.flat(who.position), who.position.y)
		sound.play("splash" if wet else "land", _quiet(who) - (6.0 if who == watched else 10.0))
		marks.stain(who.position, 0.9 if wet else 0.55, now, Color(0.75, 0.86, 0.9, 0.8) if wet else Color(who.tint, 0.2), InkMarks.Mark.RING))
	Events.sank.connect(func(who: Fighter) -> void:
		sound.play("splash", _quiet(who))
		marks.sparks(who.position, 1.0, now, Color(0.55, 0.70, 0.76, 1.0)))
	Events.swapped.connect(func(who: Fighter) -> void: sound.play("swap", _quiet(who)))


func tick(time: float) -> void:
	for one: Afterimage in _shadows:
		one.tick(time - now)
	now = time
	rain.tick(time)
	glyph.tick(time)
	planted.tick(time)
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
	if attacker.style().get("weapon", {}).get("model", "") == Person.GUARDS:
		sound.play("contact_iron", (-4.0 if heavy else -8.0) + quiet, 0.85 if heavy else 1.0)
	sound.play("body_heavy" if heavy else "body", (0.0 if heavy else -4.0) + quiet)
	if watched in [attacker, hit["target"]]:
		camera.kick(hit["direction"], 0.75 if heavy else (0.2 if hit["last"] else 0.08))


## Something of the scenery was struck: a dull sound, and a puff of its own colour when it breaks.
func _on_thing(kind: String, at: Vector3, way: Vector3, from: Fighter, broke: bool) -> void:
	var about: Dictionary = Breakables.about(kind)
	sound.play(about["sound"], (-5.0 if broke else -9.0) + _quiet(from), 1.25)
	if broke:
		marks.splash(at + Vector3(0, float(about.get("at", 0.5)), 0), way, now, Color(Color(str(about.get("dust", about.get("leaf")))), 0.7), 0.45)
		if from == watched:
			camera.kick(way, 0.06)


## What a 内功 did, each in its own way of spreading.
func _on_art(who: Fighter, what: String, at: Vector3, direction: Vector3, size: float) -> void:
	var ink: Color = Color(who.tint, 1.0)
	var wide: float = size * lerpf(0.7, 1.0, who.faint)
	if what.begins_with("plant:"):
		planted.plant(what.get_slice(":", 1), at, direction, now + size * 4.0)
		marks.stain(at, 0.6, now, Color(ink, 0.6), InkMarks.Mark.RING)
		if what != "plant:Stone":
			sound.play("land", _quiet(who) - 2.0, 0.8)
		return
	if what.begins_with("lift:"):
		planted.lift(what.get_slice(":", 1), at)
		return
	match what:
		"banner":
			marks.stain(at, Signature.BANNER_REACH, now, Color(ink, 0.55), InkMarks.Mark.RING)
		"fog":
			var grey: Color = ink.lerp(Color(0.52, 0.50, 0.58), 0.6)
			for i: int in 4 if Settings.low_detail() else 7:
				var side: float = TAU * i / 7.0 + now * 1.7
				var spot: Vector3 = at + Vector3(cos(side), 0, sin(side)) * size * (0.25 + 0.55 * fmod(i * 0.37 + now * 0.3, 1.0))
				marks.stain(spot, 1.5, now, Color(grey, 0.42))
				marks.splash(spot + Vector3(0, 0.6, 0), Vector3(cos(side + 1.6), 0.5, sin(side + 1.6)) * 0.4, now, Color(grey, 0.5), 0.9 * who.faint)
			rain.fall(at, size, 10 if Settings.low_detail() else 22, now, grey, who.faint, "flakes")
			marks.stain(at, size, now, Color(ink, 0.35), InkMarks.Mark.RING)
		"burst":
			marks.sparks(at + Vector3(0, 0.9, 0), wide, now, ink)
			marks.stain(at, wide, now, Color(ink, 0.8), InkMarks.Mark.RING)
			sound.play("burst", _quiet(who))
		"frost":
			marks.stain(at + direction * 0.3, wide, now, Color(ink, 0.85), InkMarks.Mark.FROST)
		"shatter":
			marks.splash(at + Vector3(0, 1.15, 0), direction, now, Color(0.75, 0.88, 0.96, 1.0), 2.2 * who.faint)
			marks.stain(at, wide * 1.4, now, Color(ink, 0.9), InkMarks.Mark.FROST)
			sound.play("shatter", _quiet(who))
		"wave":
			for i: int in 3:
				marks.stain(at + direction * i * 1.2, wide * (0.6 + 0.25 * i), now, Color(ink, 0.7), InkMarks.Mark.RING)
			sound.play("body_heavy", _quiet(who) - 2.0, 0.7)
		"sweep":  # a 变招 that turns a cut into a circle
			marks.stain(at, wide, now, Color(ink, 0.75), InkMarks.Mark.RING)
			marks.shock(at, wide * 0.7, now, Color(ink, 0.6))
		"spill":  # a blow passes on to the neighbours
			marks.stain(at, wide, now, Color(ink, 0.6), InkMarks.Mark.RING)
			marks.splash(at + Vector3(0, 0.9, 0), direction, now, ink, 0.8 * who.faint)
		"again":  # one more blow at the same enemy: thin needles, all on one spot
			if _rains(who):
				rain.fall(at, 0.3, roundi(8 * lerpf(0.4, 1.0, who.faint)), now, who.tint, who.faint)
			marks.splash(at + Vector3(0, 1.15, 0), direction, now, ink, 0.7 * who.faint)
			marks.stain(at, 0.8 * who.faint, now, Color(ink, 0.8), InkMarks.Mark.RING)
		"pass":  # the ink runs on from the target to a neighbour
			for i: int in 4:
				var step: Vector3 = at + direction * size * (i + 1) / 4.0
				_later.append({"at": now + 0.035 * i, "do": func() -> void:
					if _rains(who):
						rain.fall(step, 0.4, roundi(6 * lerpf(0.4, 1.0, who.faint)), now, who.tint, who.faint)
					marks.splash(step + Vector3(0, 0.9 if i == 3 else 0.4, 0), direction, now, ink, (0.9 if i == 3 else 0.35) * who.faint)})
		"curtain":  # a thrust that has become a wide front
			var side: Vector3 = direction.cross(Vector3.UP).normalized()
			for i: int in 5:
				var row: Vector3 = at + direction * size * (0.35 + 0.16 * i)
				_later.append({"at": now + 0.05 + 0.04 * i, "do": func() -> void:
					for across: float in [-1.1, -0.4, 0.4, 1.1]:
						for spot: Vector3 in rain.fall(row + side * across, 0.35, roundi(4 * lerpf(0.4, 1.0, who.faint)), now, who.tint, who.faint):
							marks.splash(spot + Vector3(0, 0.15, 0), direction, now, ink, 0.25 * who.faint)})
		"fall":  # what goes on after an ultimate
			var kind: String = "rain" if _rains(who) or who.style()["id"] in ["duanjiang", "talang", "tuichao"] else "flakes"
			var drops: int = roundi((26.0 if Settings.low_detail() else 44.0) * lerpf(0.4, 1.0, who.faint))
			for spot: Vector3 in rain.fall(at, size, drops, now, who.tint, who.faint, kind):
				marks.splash(spot + Vector3(0, 0.15, 0), Vector3.UP * 0.35, now, Color(ink, 0.8), 0.25 * who.faint)
			marks.stain(at, minf(size * 0.8, 3.6) * who.faint, now, Color(ink, 0.3), InkMarks.Mark.RING)
		"echo":
			marks.splash(at + Vector3(0, 1.15, 0), direction, now, ink, 0.6 * who.faint)
			_step_out(who, at)
		"enter":
			marks.gather(at, wide, now, Color(ink, 0.3))
			marks.stain(at, wide, now, Color(0, 0, 0, 0))
		"gone":
			marks.splash(at + Vector3(0, 0.6, 0), Vector3.UP * 0.4, now, Color(ink, 0.2), 0.8)
		"slip":
			marks.gather(at, wide, now, ink)
			sound.play("dodge", _quiet(who), 1.3)
		"fresh":
			marks.sparks(at + Vector3(0, 1.0, 0), wide * 0.7, now, Color(0.93, 0.78, 0.40, 1.0))
			sound.play("swap", _quiet(who), 1.25)
		"perfect":
			marks.gather(at, 1.5, now, Color(0.93, 0.78, 0.40, 1.0))
			marks.stain(at, 2.0 * who.faint, now, Color(0.93, 0.78, 0.40, 0.9), InkMarks.Mark.RING)
			sound.play("parry", _quiet(who) + 1.0, 1.25)
			sound.play("charge", _quiet(who) - 3.0, 1.5)
			if who == watched:
				camera.kick(-direction, 0.7)
		"spirits":
			marks.gather(at, 2.6, now, ink)
			marks.shock(at, 2.2 * who.faint, now, Color(ink, 0.8))
			sound.play("dragon", _quiet(who) + 2.0)
			if who == watched:
				camera.kick(Vector3.UP, 0.8)
		# What the attributes bring: earth for 力道, moonlight for 身法, green for 根骨, gold for 悟性.
		"quake":
			marks.shock(at, wide * 0.8, now, Color(EARTH, 0.9))
			marks.stain(at, wide, now, Color(EARTH, 0.8), InkMarks.Mark.RING)
			marks.stain(at, wide * 0.6, now, Color(EARTH, 0.7), InkMarks.Mark.RING)
			sound.play("body_heavy", _quiet(who) + 1.0, 0.6)
			if who == watched:
				camera.kick(Vector3.DOWN, 0.9)
		"shove":
			marks.sparks(at + Vector3(0, 0.8, 0), wide * 0.7, now, EARTH)
			marks.stain(at, wide, now, Color(EARTH, 0.8), InkMarks.Mark.RING)
			sound.play("body_heavy", _quiet(who) - 2.0, 0.9)
		"decoy":
			marks.gather(at, 1.0, now, MOON)
			var free: Array[Afterimage] = _shadows.filter(func(one: Afterimage) -> bool: return not one.visible)
			if not free.is_empty():
				free[0].stand_in(who, at, FeatArt.IMAGE_TIME)
		"still":
			marks.gather(at, FeatArt.STILL_REACH * 0.7, now, MOON)
			marks.stain(at, FeatArt.STILL_REACH * 0.8 * who.faint, now, Color(MOON, 0.9), InkMarks.Mark.FROST)
			marks.stain(at, FeatArt.STILL_REACH * who.faint, now, Color(MOON, 0.8), InkMarks.Mark.RING)
		"mend":
			marks.gather(at, wide, now, LEAF)
			marks.stain(at, wide, now, Color(LEAF, 0.8), InkMarks.Mark.RING)
		"firm":
			marks.stain(at, 1.0, now, Color(LEAF, 0.95), InkMarks.Mark.RING)
			marks.stain(at, 1.4, now, Color(LEAF, 0.6), InkMarks.Mark.RING)
			sound.play("parry", _quiet(who) - 5.0, 0.6)
		"cling":
			marks.shock(at, 2.0 * who.faint, now, Color(LEAF, 0.9))
			marks.gather(at, 2.4, now, LEAF)
			sound.play("break", _quiet(who) - 2.0, 1.3)
			if who == watched:
				camera.kick(Vector3.UP, 1.0)
		"brim":
			marks.sparks(at + Vector3(0, 1.1, 0), wide * 0.6, now, Color(0.25, 0.55, 0.66, 1.0))
		"ready":
			marks.gather(at, 1.2, now, GOLD)
			marks.sparks(at + Vector3(0, 1.2, 0), 0.7 * who.faint, now, GOLD)
			sound.play("charge", _quiet(who) - 5.0, 1.7)
		"shed":
			marks.splash(at, direction, now, ink, wide)
		# The wandering 内功: no element, only the ink of their own colour.
		"breathe":
			marks.gather(at, wide, now, Color(LEAF, 0.6))
			marks.stain(at, wide * 0.9, now, Color(ink, 0.5), InkMarks.Mark.RING)
		"keen":
			marks.sparks(at + Vector3(0, 1.2, 0), wide, now, Color(0.98, 0.95, 0.86, 1.0))
			marks.splash(at + Vector3(0, 1.2, 0), direction, now, Color(0.75, 0.14, 0.10, 1.0), 1.1 * who.faint)
			sound.play("parry", _quiet(who) - 3.0, 1.6)
			if who == watched:
				camera.kick(direction, 0.35)
		"mirror":
			marks.gather(at, 1.8, now, MOON)
			marks.stain(at, 1.3 * who.faint, now, Color(MOON, 0.95), InkMarks.Mark.RING)
			sound.play("charge", _quiet(who) - 5.0, 1.8)
		"turned":
			marks.shock(at, wide, now, Color(MOON, 0.9))
			marks.sparks(at + Vector3(0, 1.2, 0), wide * 0.8, now, MOON)
			sound.play("parry", _quiet(who), 1.0)
		"back":
			marks.sparks(at + Vector3(0, 1.0, 0), wide * 0.6, now, MOON)
			marks.stain(at, wide, now, Color(MOON, 0.7), InkMarks.Mark.RING)
		"venom":
			marks.splash(at + Vector3(0, 0.9, 0), Vector3.UP * 0.3, now, Color(ink, 0.8), wide * 0.6)
			marks.stain(at, wide * 0.7, now, Color(ink, 0.5))
		"outbreak":
			marks.shock(at, wide, now, Color(ink, 0.9))
			marks.splash(at + Vector3(0, 1.0, 0), Vector3.UP * 0.6, now, ink, 1.4 * who.faint)
			marks.stain(at, wide, now, Color(ink, 0.8), InkMarks.Mark.RING)
			sound.play("burst", _quiet(who) - 1.0, 0.75)
		"whet":
			marks.gather(at, wide, now, Color(0.75, 0.14, 0.10, 0.9))
			sound.play("swap", _quiet(who) - 1.0, 0.8)
		"pull":
			marks.gather(at, wide, now, ink)
		"charge":
			marks.gather(at, wide * 1.4, now, ink)
			marks.stain(at, wide, now, Color(ink, 0.9), InkMarks.Mark.RING)
			sound.play("charge", _quiet(who))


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
	if who.build.inner != "" and StyleData.inner(who.build.inner)["rule"] == "afterimage":
		_strokes[who] = {"clip": who.player.current_animation, "at": who.player.current_animation_position, "speed": who.player.get_playing_speed()}
	sound.play("swing_" + str(StyleData.family(who.family())["sound"]) + ("_heavy" if heavy else ""), -2.0 if who == watched else -8.0)
	_paint_more(who, move)
	if move.has("shock"):
		# The ground answers when the blow lands, 45 ms after the swing starts.
		_later.append({"at": now + 0.045, "do": func() -> void:
			marks.shock(who.position + who.facing() * 0.9, float(move["shock"]) * who.faint, now, Color(who.tint, 0.8))
			sound.play("body_heavy", 1.0 + _quiet(who), 0.8)
			if who == watched:
				camera.kick(Vector3.DOWN, 0.9)})


## The afterimage of 流岚诀: a double of mist leaves the hero and repeats the last stroke at the same enemy.
func _step_out(who: Fighter, at: Vector3) -> void:
	if not _strokes.has(who) or _shadows.any(func(one: Afterimage) -> bool: return one.of == who and one.age < 0.1 and one.life == Afterimage.LIFE):
		return  # one is enough for a blow that hit several
	var free: Array[Afterimage] = _shadows.filter(func(one: Afterimage) -> bool: return not one.visible)
	if free.is_empty():
		return
	free[0].step_out(who, at, _strokes[who])


## Needles suit the sword of rain and what flies.
static func _rains(who: Fighter) -> bool:
	return who.style()["id"] in ["tingyu", "liuying", "qiansi", "guiyan"]


## What only a high tier brings: rain over the field, and a character under it all.
func _paint_more(who: Fighter, move: Dictionary) -> void:
	var first: bool = _rained.get(who) != who.form
	_rained[who] = who.form
	if first and move.has("glyph"):
		glyph.write(move["glyph"], who.position, now, who.tint)
	var about: Dictionary = move.get("rain", {})
	if about.is_empty() or who.tier() < int(about["tier"]) or not first and not about.get("each", false):
		return
	var count: int = roundi(float(about["count"]) * (0.55 if Settings.low_detail() else 1.0) * lerpf(0.4, 1.0, who.faint))
	var middle: Vector3 = who.position + who.heading() * minf(who.form.dash, 2.0) if who.form != null else who.position
	for spot: Vector3 in rain.fall(middle, float(about["radius"]), count, now, who.tint, who.faint, str(about.get("kind", "rain"))):
		_later.append({"at": now + 0.15, "do": func() -> void: marks.splash(spot + Vector3(0, 0.15, 0), Vector3.UP * 0.35, now, Color(who.tint, 0.8), 0.22 * who.faint)})


## Behind the loading screen, so the first rain and the first landing do not stutter.
func rehearse() -> void:
	for i: int in 3 if Settings.low_detail() else 5:
		_shadows.append(Afterimage.new())
		add_child(_shadows[i])
	_shadows[0].rehearse(watched)
	rain.fall(Vector3.ZERO, 2.0, 6, 0.0, Color.WHITE, 1.0)
	rain.fall(Vector3.ZERO, 2.0, 6, 0.0, Color.WHITE, 1.0, "flakes")
	rain.tick(0.1)
	glyph.write("雨", Vector3.ZERO, 0.0, Color.WHITE)
	glyph.tick(0.1)
	marks.stain(Vector3(2, 0, 1), 0.7, 0.0, Color.WHITE, InkMarks.Mark.RING)


func end_rehearsal() -> void:
	_shadows[0].visible = false
	rain.clear()
	glyph.visible = false


## Decibels to take off for a friend, so the own hits stay clear.
func _quiet(who: Fighter) -> float:
	return -9.0 if who.faint < 1.0 else 0.0
