class_name Shoots
extends SetPiece
## After the rain the ground has bumps. Whoever steps on one wakes it: a shoot as thick as a leg comes up, hard, and it does not ask who stands there.
##   "bumps": [[x, z], ...]   "gives", "gear"

const WARNS: float = 0.95
const WIDE: float = 1.45
const STANDS: float = 3.2
const SINKS: float = 1.2
const HITS: float = 0.5
const HURTS: float = 0.07
const TREADS: float = 0.95

var struck: int = 0  ## raiders
var _bumps: Array[Dictionary] = []  ## {"at", "node", "since": -1 as long as it sleeps}
var _danger: Danger


func tick(delta: float) -> void:
	if _bumps.is_empty():
		if _near(place([0, 0]), 45.0):
			_build()
		return
	var shown: Array[Dictionary] = []
	for one: Dictionary in _bumps:
		var at: Vector3 = one["at"]
		if one["since"] < 0.0:
			if _game.everyone.any(func(who: Fighter) -> bool: return who.alive() and who.leap == null and not (who is Foe and (who as Foe).waiting) and not who is Follower and Fighter.flat(who.position - at).length() < TREADS + who.girth * 0.5):
				one["since"] = 0.0
			else:
				continue
		var before: float = one["since"]
		one["since"] += delta
		var time: float = one["since"]
		if time < WARNS:
			shown.append({"at": at, "wide": WIDE, "share": time / WARNS})
			(one["node"] as Node3D).position = at + Vector3(sin(time * 60.0) * 0.03, -2.15 + 0.25 * time / WARNS, 0)
		else:
			if before < WARNS:
				_come_up(at)
			var high: float = minf((time - WARNS) / 0.12, 1.0) - clampf((time - WARNS - STANDS) / SINKS, 0.0, 1.0)
			(one["node"] as Node3D).position = at + Vector3(0, lerpf(-2.15, 0.0, high), 0)
			if time > WARNS + STANDS + SINKS + 1.0:
				one["since"] = -1.0
	_danger.show_all(shown)
	if not spent() and bands() > 0 and band().gone and band().paid:
		finish(_about)


func _come_up(at: Vector3) -> void:
	_game.impact.sound.play("break", -2.0 - at.distance_to(_game.hero.position) * 0.3, 0.7)
	if at.distance_to(_game.hero.position) < 12.0:
		_game.camera.kick(Vector3.UP, 0.4)
	for who: Fighter in _game.everyone.duplicate():
		if not who.alive() or who.leap != null or Fighter.flat(who.position - at).length() > WIDE:
			continue
		var way: Vector3 = ((who.position - at) * Vector3(1, 0, 1)).normalized()
		if who == _game.hero:
			if who.state != Fighter.Kind.DODGE:
				strike_hero(way, HURTS)
		elif who is Foe:
			struck += 1
			Shoots.hurt(_game, who as Foe, HITS, -way)
			_say("first", "", "It came up under him like an elbow.")


## Something of the land strikes an enemy: `share` of its health, half of it for an elite, a fifth for a boss.
static func hurt(game: Journey, foe: Foe, share: float, way: Vector3) -> void:
	foe.flash_white()
	game.impact.sound.play("body", 0.0, 0.9)
	if not game.shared.keeps() or foe.waiting or foe.spared:
		return
	share *= {"elite": 0.5, "boss": 0.2}.get(foe.rank(), 1.0)
	if foe.health > foe.most_health * share:
		foe.health -= foe.most_health * share
		if foe.state != Fighter.Kind.BROKEN and foe.rank() != "boss":
			foe.stagger(true, way)
	elif foe.rank() == "boss":
		foe.health = maxf(foe.health, 1.0)
	else:
		foe.health = 0.0
		foe.fall()
		Events.felled.emit(foe)


func signs() -> Array[Dictionary]:
	if spent() or _bumps.is_empty() or not fights():
		return []
	var nearest: Dictionary = _bumps[0]
	for one: Dictionary in _bumps:
		if one["since"] < 0.0 and (one["at"] as Vector3).distance_to(_game.hero.position) < (nearest["at"] as Vector3).distance_to(_game.hero.position):
			nearest = one
	return [{"at": (nearest["at"] as Vector3) + Vector3(0, 1.1, 0), "seal": "笋", "ink": PaperTheme.INK, "text": "Get them to step on it"}]


func _build() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	for at: Array in _about["bumps"]:
		var paint: Brushwork = Brushwork.new()
		for i: int in 4:  # one sheath in the other
			paint._cone(Vector3(0, 0.55 * i - 0.1, 0), 0.34 - 0.07 * i, Vector3(0, 0.55 * i + 0.62, 0), 0.24 - 0.072 * i, Color("7c5f3e").lerp(Color("9aa35a"), i * 0.28), 8)
		paint._cone(Vector3(0, 2.1, 0), 0.05, Vector3(0.03, 2.5, 0), 0.01, Color("8fa556"), 5)
		var node: Node3D = CellarRoom.made_of(paint)
		_game.scenery.add_child(node)
		node.position = place(at) + Vector3(0, -2.15, 0)
		var heap: Brushwork = Brushwork.new()
		heap.knoll(0.55, 0.2)
		var mound: Node3D = CellarRoom.made_of(heap)
		_game.scenery.add_child(mound)
		mound.position = place(at) - Vector3(0, 0.03, 0)
		_bumps.append({"at": place(at), "node": node, "mound": mound, "since": -1.0})


func leave() -> void:
	for one: Dictionary in _bumps:
		(one["node"] as Node3D).queue_free()
		(one["mound"] as Node3D).queue_free()
	if not _bumps.is_empty():
		_danger.queue_free()
	_bumps.clear()
