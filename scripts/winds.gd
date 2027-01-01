class_name Winds
extends RefCounted
## The rule of the cliff: in some places the wind goes straight up the rock, and whoever leaps into it is carried to the next ledge. Scraps of paper
## whirl where it rises. Going down costs nothing but a leap; whoever only steps off the edge comes down harder.
## "winds" of a zone: [{"at": [x, z], "to": [x, z], "if": [conditions]}, ...]
## Everybody rides it by themselves, so a party has nothing to agree about.

const REACH: float = 2.5
const LASTS: float = 1.5  ## seconds from ledge to ledge
const SCRAPS: int = 16
const SEEN: float = 46.0
const DEEP: float = 6.0  ## metres of a fall that hurt
const HURTS: float = 0.05
const BELOW: Color = Color("c9cdd2")  ## the mist at the foot; above it the sun shines
const TOP: float = 60.0

var rides: int = 0
var hard: int = 0  ## how often the hero came down harder than they meant to
var _game: Journey
var _drafts: Array[Dictionary] = []  ## {about, at, to, scraps: MultiMeshInstance3D}
var _time: float = 0.0
var _fell_from: float = -INF
var _riding: bool = false


func _init(game: Journey, about: Array) -> void:
	_game = game
	for one: Dictionary in about:
		var at: Vector3 = Fighter.land.footing(Terrain.pair(one["at"]), 0.6)
		var to: Vector3 = Fighter.land.footing(Terrain.pair(one["to"]), 0.6)
		_drafts.append({"about": one, "at": at, "to": to, "scraps": null})


func _blows(one: Dictionary) -> bool:
	return Story.all_hold(one["about"].get("if", []), _game.record)


func tick(delta: float) -> void:
	_time += delta
	var hero: Fighter = _game.hero
	for one: Dictionary in _drafts:
		_whirl(one, _blows(one) and (one["at"] as Vector3).distance_to(hero.position) < SEEN)
	if hero.leap == null:
		_riding = false
		if _fell_from > -INF:
			if hero.alive() and _fell_from - hero.position.y > DEEP:
				hard += 1
				hero.health = maxf(hero.health - hero.most_health * HURTS, 1.0)
				_game.impact.sound.play("body", 0.0, 0.8)
				_game.hud.toast("You came down faster than you'd meant to.", PaperTheme.SEAL, 4.0)
			_fell_from = -INF
		return
	if hero.leap.high <= 0.0:
		_fell_from = maxf(_fell_from, hero.leap.from.y)
		return
	if _riding or hero.leap is Glide:
		return
	for one: Dictionary in _drafts:
		if _in_it(one) and _blows(one):
			_ride(one)
			return


func _in_it(one: Dictionary) -> bool:
	var at: Vector3 = one["at"]
	return Fighter.flat(at - _game.hero.position).length() < REACH and absf(_game.hero.position.y - at.y - 2.0) < 5.0


func _ride(one: Dictionary) -> void:
	_riding = true
	rides += 1
	var way: Leap = Leap.new()
	way.from = _game.hero.position
	way.to = one["to"]
	way.seconds = LASTS
	way.high = 2.4
	_game.hero.fly(way)
	_game.impact.sound.play("dodge", 2.0, 0.6)
	_game.zone._remark("wind", "", _game.zone.about["lifted"])


func at_hand() -> Dictionary:
	var hero: Fighter = _game.hero
	if not hero.alive() or hero.leap != null:
		return {}
	for one: Dictionary in _drafts:
		if _in_it(one) and _blows(one):
			return {"text": Words.say("Into the wind"), "call": _ride.bind(one)}
	return {}


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for one: Dictionary in _drafts:
		if _blows(one) and (one["at"] as Vector3).distance_to(_game.hero.position) < 17.0:
			made.append({"at": one["at"] + Vector3(0, 3.0, 0), "seal": "风", "ink": PaperTheme.INK, "text": "Wind"})
	return made


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for one: Dictionary in _drafts:
		if _blows(one):
			made.append({"at": one["at"], "kind": "gate"})
	return made


func shade() -> Color:
	return BELOW.lerp(Color.WHITE, smoothstep(0.0, TOP * 0.6, _game.hero.position.y))


## Scraps of paper going round and up.
func _whirl(one: Dictionary, seen: bool) -> void:
	var node: MultiMeshInstance3D = one["scraps"]
	if node == null:
		if not seen:
			return
		node = MultiMeshInstance3D.new()
		node.multimesh = MultiMesh.new()
		node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		var paint: Brushwork = Brushwork.new()
		paint.box(Vector3(-0.16, -0.01, -0.11), Vector3(0.16, 0.01, 0.11), Color("fbf8ee"), 0.0)
		node.multimesh.mesh = paint.mesh()
		node.multimesh.instance_count = SCRAPS
		node.material_override = Ink.material("scenery")
		node.custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 14, 6))
		_game.scenery.add_child(node)
		node.position = one["at"]
		one["scraps"] = node
	node.visible = seen
	if not seen:
		return
	for i: int in SCRAPS:
		var share: float = fposmod(_time * 0.34 + float(i) / SCRAPS, 1.0)
		var turn: float = _time * 2.6 + i * 2.4
		var wide: float = 0.5 + 1.3 * share
		node.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(turn * 1.3, turn, turn * 0.7)), Vector3(cos(turn) * wide, 0.2 + share * 11.0, sin(turn) * wide)))


func leave() -> void:
	_drafts.clear()
