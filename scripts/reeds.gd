class_name Reeds
extends RefCounted
## The rule of a land full of tall reeds: nobody sees into them. An enemy who stands in them and is not close by is not shown, but the
## stalks shake wherever somebody walks. Whoever is about to strike shows at once. It works both ways: a hero in the reeds is
## noticed later, see Band. Every blow cuts them, and what is cut stays cut, see Breakables.

const CLOSE: float = 4.6  ## metres at which the hero sees somebody between the stalks
const MOVERS: int = 12  ## as in shaders/ink_body.gdshaderinc
const FAR: float = 26.0
const SIGHT: float = 0.55  ## the share of its sight with which a band notices a hero in there

var others: Array[Vector3] = []  ## where else they shake now; whoever wants that puts it here every frame
var _game: Journey
var _asked: float = 0.0
var _told: bool = false


func _init(game: Journey) -> void:
	_game = game


func tick(delta: float) -> void:
	var things: Breakables = _game.things()
	var hero: Vector3 = _game.hero.position
	_asked -= delta
	if _asked <= 0.0:
		_asked = 0.12
		for one: Fighter in _game.everyone:
			one.covered = things.covers(one.position)
	var spots: Array[Vector4] = []
	for one: Fighter in _game.everyone:
		if one is Foe:
			(one as Foe).hide_in_reeds(one.covered and one.position.distance_to(hero) > CLOSE and one.alive() and not (one as Foe).winding_up() and one.state == Fighter.Kind.FREE)
		if one.visible and one.position.distance_to(hero) < FAR and (one == _game.hero or one.covered or one.position.distance_to(hero) < 9.0):
			spots.append(Vector4(one.position.x, one.position.z, 1.0 if one.heading().length() > 0.3 else 0.35, 1.5))
	for one: Vector3 in others:
		if one.distance_to(hero) < FAR:
			spots.append(Vector4(one.x, one.z, 1.0, 1.6))
	others.clear()
	if not _told and _game.foes.any(func(foe: Foe) -> bool: return foe.unseen and foe.position.distance_to(hero) < 12.0):
		_told = true
		_game.zone._remark("rustle", "", "The stalks were shaking, over there, in a line. The wind wasn't blowing in a line.")
	spots.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x - hero.x, a.y - hero.z).length_squared() < Vector2(b.x - hero.x, b.y - hero.z).length_squared())
	var made: PackedVector4Array = []
	for i: int in MOVERS:
		made.append(spots[i] if i < spots.size() else Vector4.ZERO)
	Ink.material("reeds").set_shader_parameter("movers", made)
	Ink.material("reeds").set_shader_parameter("moving", mini(spots.size(), MOVERS))
