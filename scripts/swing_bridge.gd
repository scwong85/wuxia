class_name SwingBridge
extends SetPiece
## A rope bridge over a gap that no leap crosses, and a man in the middle of it. It swings. When it swings your way he can't keep his feet, and your blows
## tell; when it swings his way, his do. Nobody gets past him before he is beaten.
##   "from", "to": [x, z]   "high": metres above the ground there   "gives", "gear"

const SWINGS: float = 3.6  ## seconds there and back
const LEANS: float = 0.13
const DULL: float = 0.35
const WIDE: float = 2.6

var _time: float = 0.0
var _deck: Node3D = null
var _solid: Dictionary = {}
var _gold: LeadMark = null
var _along: Vector2
var _long: float


func man() -> Foe:
	return band().foes[0] if band().here and not band().foes.is_empty() else null


func _stands() -> bool:
	return not (band().gone or band().here and not band().up()) and not spent()


func busy() -> bool:
	return fights()


func status() -> String:
	return Words.say("It swings your way. Now!") if yours() else Words.say("It swings his way")


func trick() -> String:
	return "Strike while there's gold under him. The bridge swings your way then, and he can't keep his feet."


func yours() -> bool:
	return sin(_time * TAU / SWINGS) > 0.1


func signs() -> Array[Dictionary]:
	var he: Foe = man()
	return [LeadMark.sign_over(he.position + Vector3(0, 2.8, 0), "晃", "Now!")] if he != null and he.alive() and busy() and yours() else [] as Array[Dictionary]


func tick(delta: float) -> void:
	_time += delta
	if _deck == null:
		if not _near(place([0, 0]), 55.0):
			return
		_build()
	_deck.rotation = Vector3(0, -_along.angle(), 0)
	_deck.rotate_object_local(Vector3.RIGHT, sin(_time * TAU / SWINGS) * LEANS)
	var he: Foe = man()
	if he == null or not he.alive():
		if _gold != null:
			_gold.away()
			_gold = null
		if band().here and not band().up() and not spent():
			finish(_about)
		return
	var middle_of_it: Vector2 = Fighter.flat(place(_about["from"])).lerp(Fighter.flat(place(_about["to"])), 0.55)
	he.ground = Rect2(middle_of_it - Vector2(1.6, 0.5), Vector2(3.2, 1.0))
	if he.position.y < _deck.position.y - 2.0:  # he was set down before there was anything to stand on
		he.leap = null
		he.position = Vector3(middle_of_it.x, _deck.position.y, middle_of_it.y)
	he.dull = 1.0 if yours() else DULL
	he.hushed = yours()
	if busy():
		_say("first", "", _about["say"])
		if fallen() > 0:
			_say("plain", "", trick())
	if busy() and yours() and _gold == null:
		_gold = LeadMark.over(_game, he)
	elif _gold != null and not (busy() and yours()):
		_gold.away()
		_gold = null
	_hold_the_way(he)


## He has both hands on the ropes, and there is no way around him.
func _hold_the_way(he: Foe) -> void:
	var hero: Fighter = _game.hero
	var far: float = (Fighter.flat(hero.position) - Fighter.flat(place(_about["from"]))).dot(_along)
	var his: float = (Fighter.flat(he.position) - Fighter.flat(place(_about["from"]))).dot(_along) - 1.0
	var aside: float = absf((Fighter.flat(hero.position) - Fighter.flat(place(_about["from"]))).dot(_along.orthogonal()))
	if far <= his or aside > 9.0 or far > _long + 1.0 or absf(hero.position.y - he.position.y) > 6.0:
		return
	if hero.leap != null:
		hero.leap = null
		hero._rest()
		_game.hud.toast("He shook the ropes, and down you came.", PaperTheme.SEAL, 4.0)
	var p: Vector2 = Fighter.flat(hero.position) + _along * (his - far)
	hero.position = Fighter.land.footing(p if aside < WIDE * 0.5 else Fighter.flat(place(_about["from"])) - _along * 1.5, he.position.y + 0.4)


func _build() -> void:
	var from: Vector3 = place(_about["from"])
	var to: Vector3 = place(_about["to"])
	_along = (Fighter.flat(to) - Fighter.flat(from)).normalized()
	_long = Fighter.flat(from).distance_to(Fighter.flat(to))
	var at: Vector3 = (from + to) * 0.5
	_solid = Fighter.land.add({"kind": "deck", "at": [at.x, at.z], "size": [_long, WIDE], "turn": -rad_to_deg(_along.angle()), "top": from.y, "base": from.y - 0.4, "lift": 0.0})
	Fighter.land.sort_again()
	var paint: Brushwork = Brushwork.new()
	var half: float = _long * 0.5
	var count: int = int(_long / 0.55)
	for i: int in count:
		var x: float = lerpf(-half, half, (i + 0.5) / count)
		paint.box(Vector3(x - 0.2, -0.08, -WIDE * 0.5), Vector3(x + 0.2, 0.0, WIDE * 0.5), Brushwork.PLANK)
	for side: float in [-1.0, 1.0]:
		paint._cone(Vector3(-half, 1.0, side * WIDE * 0.52), 0.05, Vector3(half, 1.0, side * WIDE * 0.52), 0.05, Brushwork.WOOD, 5)
		for i: int in 8:
			var x: float = lerpf(-half, half, i / 7.0)
			paint.box(Vector3(x - 0.05, 0, side * WIDE * 0.52 - 0.05), Vector3(x + 0.05, 1.0 if i % 7 != 0 else 1.5, side * WIDE * 0.52 + 0.05), Brushwork.WOOD)
	_deck = CellarRoom.made_of(paint)
	_game.scenery.add_child(_deck)
	_deck.position = Vector3(at.x, from.y, at.z)


func leave() -> void:
	if not _solid.is_empty():
		Fighter.land.remove(_solid)
		_solid = {}
	_deck = null
	_gold = null
