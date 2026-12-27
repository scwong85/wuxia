class_name Bot
extends RefCounted
## Plays the hero for tests and films: it parries what comes, dodges what cannot be parried, finishes what is broken and
## shows every form. `skill` is the share of attacks it answers in time.

const PLAN: PackedStringArray = ["light", "light", "light", "form_1", "light", "form_2", "light", "form_3", "light", "light", "form_4",
	"swap", "light", "form_5"]

var skill: float = 1.0
var _stage: Stage
var _next: float = 0.0
var _count: int = 0
var _judged: Dictionary = {}  ## attack -> whether it means to answer it
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(stage: Stage) -> void:
	_stage = stage
	_rng.seed = 3


func play(_delta: float) -> void:
	var hero: Fighter = _stage.hero
	hero.wish = Vector3.ZERO
	if _stage.seconds > 0.0 and _stage.fought > _stage.seconds or not hero.alive():
		return
	for ally: Ally in _stage.shared.allies.values():
		if not ally.alive() and ally.position.distance_to(hero.position) < 12.0:
			var there: Vector3 = ally.position - hero.position
			hero.wish = there.normalized() if there.length() > 1.2 else Vector3.ZERO
			return
	var near: Foe = null
	var least: float = INF
	for foe: Foe in _stage.foes:
		if not foe.alive():
			continue
		var far: float = hero.position.distance_to(foe.position)
		if foe.winding_up() and far < _danger(foe) and hero.state != Fighter.Kind.HURT and _answers(foe):
			var left: float = foe.form.windows[0]["from"] - foe.form.ms
			var hard: bool = foe.form.move.get("unparryable", false)
			if left < (130.0 if hard else 90.0):
				hero.aim = foe.position - hero.position
				if hard:
					hero.wish = hero.position - foe.position
				hero.press("dodge" if hard else "parry", _stage.now)
			if left < (650.0 if hard else 500.0):
				if hard and left > 130.0:
					hero.wish = (hero.position - foe.position).normalized()
				return
		# A broken enemy is worth a walk. A raised lamp is better left alone.
		var cost: float = far - (6.0 if foe.state == Fighter.Kind.BROKEN else 0.0) + (4.0 if foe._answers({}) else 0.0)
		if cost < least:
			near = foe
			least = cost
	if near == null:
		return
	var way: Vector3 = near.position - hero.position
	way.y = 0.0
	hero.aim = way
	if near._answers({}) and _rng.randf() < skill:
		return
	if absf(near.position.y - hero.position.y) > 1.0 and hero.leap == null and near.leap == null and not hero.busy():
		hero.leap_goal = Fighter.land.landing(hero.position, near.position)
		hero.press("leap", _stage.now)
		return
	if way.length() > 2.0 and hero.state == Fighter.Kind.FREE:
		hero.wish = way.normalized()
	if _stage.now < _next or way.length() > 2.6:
		return
	hero.press("light" if near.state == Fighter.Kind.BROKEN else PLAN[_count % PLAN.size()], _stage.now)
	_next = _stage.now + 0.3
	_count += 1


func _danger(foe: Foe) -> float:
	var shape: Dictionary = foe.form.move["shape"]
	return 3.2 if foe is Dummy else float(shape.get("radius", 1.0)) + float(shape.get("length", 0.0)) + minf(float(shape.get("range", 0.0)), 1.5) \
			+ foe.form.dash_between(foe.form.ms, foe.form.windows[0]["from"]) + 0.8


func _answers(foe: Foe) -> bool:
	if not _judged.has(foe.form):
		if _judged.size() > 30:
			_judged.clear()
		_judged[foe.form] = _rng.randf() < skill
	return _judged[foe.form]
