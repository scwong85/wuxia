class_name RiceHeaps
extends CellarRoom
## The second room: the rice lies knee-deep, and the thieves who live in it go along underneath. Then they all come up at once, wherever they are.
## Whoever strikes the heap that moves brings the one below it out, coughing.

const UNDER: float = 6.0
const WARNS: float = 1.0
const OUT: float = 6.5
const WIDE: float = 1.9
const FEELS: float = 0.12

var under: bool = true
var held: float = 0.0
var dug_out: int = 0
var _round: int = 0
var _heaps: Array[MeshInstance3D] = []
var _up: Dictionary[Foe, bool] = {}  ## who has been brought out in this round
var _was: Dictionary[Foe, float] = {}
var _danger: Danger
var _bed: MeshInstance3D


func first() -> int:
	return 251000


func thieves() -> Array[Foe]:
	return band().foes.filter(func(foe: Foe) -> bool: return foe.alive() and not foe.waiting)


## Below the rice now.
func is_under(foe: Foe) -> bool:
	return under and not _up.has(foe)


func room(delta: float) -> void:
	if _bed == null and _near(place([0, 0]), 24.0):
		_lay_the_rice()
	if spent():
		return
	if inside():
		_say("near", "", "The rice had burst its sacks in here and lay from wall to wall. You'd gone three steps into it when you saw that it was moving. It was moving the way a blanket does, when there's somebody under it.")
	if not fights():
		if band().paid or band().gone:
			win()
		_show()
		return
	if _game.shared.keeps() and _round == 0:
		_go_to(first() + 1)
	held += delta
	for foe: Foe in thieves():
		if under and not _up.has(foe):
			var hurt: bool = _was.has(foe) and foe.health < _was[foe] - 0.01
			if hurt and _game.shared.keeps() and foe.state != Fighter.Kind.BROKEN:
				foe.break_open()
			if foe.state == Fighter.Kind.BROKEN:
				_bring_out(foe)
		_was[foe] = foe.health
		foe.dull = FEELS if is_under(foe) else 1.0
		foe.hushed = under and foe.state != Fighter.Kind.BROKEN
	var shown: Array[Dictionary] = []
	if under and held > UNDER - WARNS:
		for foe: Foe in thieves():
			if is_under(foe):
				shown.append({"at": foe.position, "wide": WIDE, "share": (held - UNDER + WARNS) / WARNS})
	_danger.show_all(shown)
	if _game.shared.keeps() and held > (UNDER if under else OUT):
		_go_to(first() + _round + 1)
	if fallen() > 0:
		_say("plain", "", trick())
	_show()


func _bring_out(foe: Foe) -> void:
	_up[foe] = true
	dug_out += 1
	_game.impact.sound.play("burst", 0.0, 1.1)
	_game.hero.show_art("quake", foe.position, Vector3.BACK, 0.8)
	_say("out", "", "He came out of there like a carrot, with rice in his ears, and he couldn't do a thing except cough.")


func _follow(tide: int) -> void:
	super(tide)
	if tide == over():
		return
	_round = tide - first()
	held = 0.0
	var was_under: bool = under
	under = _round % 2 == 1
	if under:
		_up.clear()
		_was.clear()
	elif was_under:
		_game.impact.sound.play("burst", 2.0, 0.8)
		for foe: Foe in thieves():
			if not _up.has(foe):
				_game.hero.show_art("quake", foe.position, Vector3.BACK, 1.1)
				var way: Vector3 = _game.hero.position - foe.position
				way.y = 0.0
				if way.length() < WIDE and _game.hero.leap == null and _game.hero.alive():
					strike_hero(way.normalized() if way.length() > 0.05 else Vector3.BACK, 0.07)


func _show() -> void:
	var all: Array[Foe] = thieves()
	while _heaps.size() < all.size():
		var paint: Brushwork = Brushwork.new()
		paint._cone(Vector3.ZERO, 1.15, Vector3(0, 0.6, 0), 0.72, RICE.darkened(0.2), 9)
		paint._cone(Vector3(0, 0.6, 0), 0.72, Vector3(0, 1.0, 0), 0.14, RICE.lightened(0.45), 9)
		var node: MeshInstance3D = made_of(paint)
		_game.scenery.add_child(node)
		_heaps.append(node)
	for i: int in _heaps.size():
		_heaps[i].visible = i < all.size() and is_under(all[i])
		if i < all.size():
			_heaps[i].position = all[i].position
			_heaps[i].rotation.y = all[i].position.x + all[i].position.z
	for foe: Foe in all:
		foe.hide_in_reeds(is_under(foe))


func busy() -> bool:
	return not spent() and fights()


func status() -> String:
	return Words.say("They come up in %d") % ceili(maxf(UNDER - held, 0.0)) if under else Words.say("They're out of the rice")


func trick() -> String:
	return "Strike the heap that moves. Whoever is under it comes up coughing, and can do nothing for a while."


## The heap nearest to the hero has the mark.
func signs() -> Array[Dictionary]:
	if not busy() or not under:
		return []
	var found: Foe = null
	for foe: Foe in thieves():
		if is_under(foe) and (found == null or foe.position.distance_to(_game.hero.position) < found.position.distance_to(_game.hero.position)):
			found = foe
	return [LeadMark.sign_over(found.position + Vector3(0, 1.9, 0), "打", "Strike the heap")] if found != null else []


func _lay_the_rice() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	var paint: Brushwork = Brushwork.new()
	var half: float = float(_about["half"]) - 0.5
	paint.box(Vector3(-half, 0.0, -4.9), Vector3(half, 0.03, 4.9), RICE, 0.0)
	for i: int in 26:
		var turn: float = i * 2.4
		var at: Vector3 = Vector3(cos(turn) * half * 0.92, 0.0, sin(turn) * 4.6) * (0.35 + 0.65 * fposmod(i * 0.37, 1.0))
		paint._cone(at, 0.9 + 0.5 * fposmod(i * 0.61, 1.0), at + Vector3(0, 0.05, 0), 0.4, RICE.darkened(0.03 * (i % 3)), 8)
	_bed = made_of(paint)
	_game.scenery.add_child(_bed)
	_bed.position = place([0, 0])


func leave() -> void:
	super()
	for one: Node3D in _heaps + ([_bed, _danger] if _bed != null else []):
		one.queue_free()
	_heaps.clear()
	_bed = null
