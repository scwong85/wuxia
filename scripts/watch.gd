class_name Watch
extends RefCounted
## The rule of a land that is guarded: they keep watch. Whoever has "eyes" ({"far": metres, "wide": degrees}) sees what the wash of ink on
## the ground before them shows, and nothing else: it stops at walls and at the edge of a terrace. A hero in it is noticed
## little by little. Whoever has been noticed has a few seconds until somebody strikes the gong, and then the nearest others come as well.
## Unseen one chooses one's fights, and the first blow counts more than twice. Who knows the word can give it, as long as nobody is fighting.

const SURPRISE: float = 2.4  ## how much harder a blow is that nobody saw coming
const RAYS: int = 13
const STEP: float = 0.5
const SHOWN: float = 27.0  ## metres
const SOON: float = 0.55  ## seconds to be noticed right before their eyes
const LATE: float = 1.7  ## and at the end of their sight
const FORGETS: float = 0.45  ## how fast they stop wondering
const GONG_AFTER: float = 8.0
const GONG_CALLS: int = 2
const GONG_REACH: float = 44.0
const GONG_LASTS: float = 14.0
const GONG_AGAIN: float = 40.0
const KNOWN: float = 0.2  ## how far noticed one has to be before they ask for the word
const ASKS_AT: float = 5.5
const WORD: String = "valley_word"  ## the flag of who knows it

var truce: bool = false  ## everybody stands still, see LuoFight
var _game: Journey
var _sight: Dictionary[Foe, Dictionary] = {}  ## {rays: metres each, node, seen: 0 to 1}
var _passed: Dictionary[Band, bool] = {}
var _rang: Dictionary[Band, bool] = {}
var _silent: float = 0.0  ## seconds until a gong can be heard again
var _turn: int = 0
var _burnt: float = 0.0  ## seconds in which the word is worth nothing, because they have seen who you are
static var _told: bool = false


func _init(game: Journey) -> void:
	_game = game


func tick(delta: float) -> void:
	_silent = maxf(_silent - delta, 0.0)
	_burnt = maxf(_burnt - delta, 0.0)
	var watching: Array[Foe] = []
	for band: Band in _game.bands:
		if not band.here:
			continue
		if truce and band.about.get("camp", false):
			band.call_off()
		var calm: bool = band.mood == Band.Mood.CALM
		for foe: Foe in band.foes:
			foe.unaware = calm and foe.alive()
			if calm and band.about.has("eyes") and foe.alive() and foe.position.distance_to(_game.hero.position) < SHOWN:
				watching.append(foe)
		if band.mood == Band.Mood.FIGHT and band.about.has("eyes") and not truce:
			_burnt = 12.0
			_passed.clear()
			_think_of_the_gong(band)
		elif calm:
			_rang.erase(band)
	for foe: Foe in _sight.keys():
		if not is_instance_valid(foe) or not watching.has(foe):
			(_sight[foe]["node"] as Node3D).queue_free()
			_sight.erase(foe)
	if watching.is_empty():
		return
	_turn += 1
	for i: int in watching.size():
		var foe: Foe = watching[i]
		if not _sight.has(foe):
			_sight[foe] = {"rays": PackedFloat32Array(), "node": _cone(), "seen": 0.0}
			_look(foe)
		elif (_turn + i) % maxi(watching.size(), 3) == 0:  # one or two in each frame
			_look(foe)
		var node: MeshInstance3D = _sight[foe]["node"]
		node.position = foe.position + Vector3(0, 0.07, 0)
		node.rotation.y = atan2(foe.facing().x, foe.facing().z)
		_wonder(foe, delta)
		node.set_instance_shader_parameter("filled", _sight[foe]["seen"])
		node.set_instance_shader_parameter("friendly", 1.0 if _passed.has(_game.band_of(foe)) else 0.0)


## How far they see to each side, from left to right.
func _look(foe: Foe) -> void:
	var eyes: Dictionary = _game.band_of(foe).about["eyes"]
	var far: float = eyes["far"]
	var wide: float = deg_to_rad(float(eyes["wide"]))
	var from: Vector2 = Fighter.flat(foe.position)
	var ahead: Vector2 = Fighter.flat(foe.facing())
	var rays: PackedFloat32Array = []
	for i: int in RAYS:
		rays.append(reach(from, ahead.rotated(-wide * (float(i) / (RAYS - 1) - 0.5)), far, foe.position.y))
	_sight[foe]["rays"] = rays
	_draw(_sight[foe]["node"], rays, wide, far)


## Metres to the first wall, or to where the land rises or falls.
static func reach(from: Vector2, way: Vector2, far: float, y: float) -> float:
	var land: Terrain = Fighter.land
	var at: float = STEP
	while at < far:
		var p: Vector2 = from + way * at
		var here: float = land.surface(p, y)
		if absf(here - y) > Terrain.STEP:
			return at - STEP * 0.5
		for solid: Dictionary in land.near(p):
			if Terrain.covers(solid, p) and Terrain.top_of(solid, p) > y + Terrain.HIGH and float(solid["base"]) < y + Terrain.HIGH:
				return at - STEP * 0.5
		at += STEP
	return far


## Whether this one sees that spot: what is painted on the ground, and nothing else.
func sees(foe: Foe, at: Vector3) -> bool:
	if not _sight.has(foe) or absf(at.y - foe.position.y) > 1.2:
		return false
	var wide: float = deg_to_rad(float(_game.band_of(foe).about["eyes"]["wide"]))
	var way: Vector2 = Fighter.flat(at - foe.position)
	var turn: float = Fighter.flat(foe.facing()).angle_to(way)
	if absf(turn) > wide * 0.5:
		return way.length() < 1.1  # they have ears
	var rays: PackedFloat32Array = _sight[foe]["rays"]
	return way.length() < rays[clampi(roundi((0.5 - turn / wide) * (RAYS - 1)), 0, RAYS - 1)]


func _wonder(foe: Foe, delta: float) -> void:
	var band: Band = _game.band_of(foe)
	var far: float = band.about["eyes"]["far"]
	var most: float = 0.0
	for one: Fighter in _game.everyone:
		if one is Foe or one is Follower or not one.alive() or not sees(foe, one.position) or _may_pass(band, one):
			continue
		most = maxf(most, 1.0 / lerpf(SOON, LATE, clampf(one.position.distance_to(foe.position) / far, 0.0, 1.0)))
	if truce or band.holds:
		most = 0.0
	elif most > 0.0 and knows_word():
		most *= 0.4  # they are waiting for you to say something
	var seen: float = clampf(_sight[foe]["seen"] + (most if most > 0.0 else -FORGETS) * delta, 0.0, 1.0)
	_sight[foe]["seen"] = seen
	if seen > 0.05 and not _told:
		_told = true
		_game.hud.toast("The ink on the ground is what a sentry sees. When it's full, they've seen you. Step out of it, or get behind them: the first blow counts double.", PaperTheme.INK, 10.0)
	if seen >= 1.0:
		band.notice()
		_game.impact.sound.play("contact_iron", -2.0)


## A friend who stands before them and does nothing has said the word as well, if this hero knows it: the others cannot tell.
func _may_pass(band: Band, one: Fighter) -> bool:
	return _passed.has(band) if one == _game.hero else _passed.has(band) or knows_word() and one.position.distance_to(band.foes[0].position) < ASKS_AT and one.heading().length() < 0.2


func knows_word() -> bool:
	return _game.record.story.flags.has(WORD) and _burnt <= 0.0


# --- The word

func _asking() -> Band:
	if not knows_word() or truce or _game.in_fight():
		return null
	for foe: Foe in _sight:
		if is_instance_valid(foe) and _sight[foe]["seen"] > KNOWN and not _passed.has(_game.band_of(foe)) and foe.position.distance_to(_game.hero.position) < ASKS_AT + 3.0:
			return _game.band_of(foe)
	return null


func at_hand() -> Dictionary:
	return {"text": Words.say("Say it: “The nineteenth.”"), "call": give_word} if _asking() != null else {}


func give_word() -> void:
	var band: Band = _asking()
	if band == null:
		return
	_passed[band] = true
	for foe: Foe in band.foes:
		if _sight.has(foe):
			_sight[foe]["seen"] = 0.0
	_game.impact.sound.play("parry", -8.0)
	_game.zone._remark("word%d" % mini(_passed.size(), 2), "", "“Pass, the nineteenth,” said the old man. He even saluted. Then he looked after you for a while, as if he'd remembered something, and lost it." if not _game.zone.my["said"].has("word1") else "“Pass, the nineteenth.” They said it the way you say good morning.")


# --- The gong

func _think_of_the_gong(band: Band) -> void:
	if _rang.has(band) or _silent > 0.0 or band.since < GONG_AFTER or band.alarm > 0.0:
		return
	_rang[band] = true
	if not band.foes.any(func(foe: Foe) -> bool: return foe.alive() and not foe.state in [Fighter.Kind.BROKEN, Fighter.Kind.HELD]):
		return
	strike_the_gong()


func strike_the_gong() -> void:
	_silent = GONG_AGAIN
	_game.impact.sound.play("break", 3.0, 0.45)
	_game.camera.kick(Vector3.DOWN, 0.4)
	_game.hud.announce("The gong", "The nearest patrols are on their way to you.")
	_game.zone._remark("gong", "", "So much for that. All over the hillside, old men were putting on their helmets.")
	var others: Array[Band] = _game.bands.filter(func(one: Band) -> bool: return one.about.get("camp", false) and one.here and one.up() and one.mood == Band.Mood.CALM and one.foes[0].position.y > _game.hero.position.y - 0.7 and one.spot.distance_to(_game.hero.position) < GONG_REACH)
	others.sort_custom(func(a: Band, b: Band) -> bool: return a.spot.distance_to(_game.hero.position) < b.spot.distance_to(_game.hero.position))
	for i: int in mini(GONG_CALLS, others.size()):
		others[i].alarm = GONG_LASTS
		others[i].notice()


## Seconds until it is struck, or -1.
func gong_in() -> float:
	if _silent > 0.0 or truce:
		return -1.0
	var least: float = INF
	for band: Band in _game.bands:
		if band.here and band.mood == Band.Mood.FIGHT and band.about.has("eyes") and not _rang.has(band) and band.alarm <= 0.0:
			least = minf(least, GONG_AFTER - band.since)
	return maxf(least, 0.0) if least < INF else -1.0


func status() -> String:
	return Words.say("They've seen you. The gong in %d") % ceili(gong_in()) if gong_in() >= 0.0 else ""


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for foe: Foe in _sight:
		if is_instance_valid(foe) and _sight[foe]["seen"] > 0.08:
			made.append({"at": foe.position + Vector3(0, 2.5, 0), "seal": "疑", "ink": PaperTheme.INK, "text": Words.say("Who's there?") if _sight[foe]["seen"] > 0.4 else "", "always": true})
	return made


# --- The wash of ink

func _cone() -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ArrayMesh.new()
	node.material_override = Ink.material("sight")
	(node.material_override as ShaderMaterial).render_priority = 20
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-16, -1, -16), Vector3(32, 2, 32))
	_game.add_child(node)
	return node


static func _draw(node: MeshInstance3D, rays: PackedFloat32Array, wide: float, far: float) -> void:
	var points: PackedVector3Array = []
	var marks: PackedVector2Array = []
	for i: int in RAYS - 1:
		for j: int in [-1, i, i + 1]:
			if j < 0:
				points.append(Vector3.ZERO)
				marks.append(Vector2.ZERO)
			else:
				var turn: float = wide * (float(j) / (RAYS - 1) - 0.5)
				points.append(Vector3(sin(turn), 0, cos(turn)) * rays[j])
				marks.append(Vector2(rays[j] / far, 1.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = marks
	var mesh: ArrayMesh = node.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func leave() -> void:
	for foe: Foe in _sight:
		(_sight[foe]["node"] as Node3D).queue_free()
	_sight.clear()
