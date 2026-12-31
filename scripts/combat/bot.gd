class_name Bot
extends RefCounted
## Plays the hero for tests and films: it dashes away from what comes at the last moment, answers, finishes what is broken and
## uses every button. `skill` is the share of attacks it answers in time.

const PLAN: PackedStringArray = ["light", "light", "light", "light", "strong", "light", "light", "light", "ultimate", "light", "light", "dodge", "strong",
	"light", "swap"]

var skill: float = 1.0
var errand: Vector3 = Vector3.INF  ## where to go when nobody is left to fight
var prey: Foe = null  ## whom it goes for before all others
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
				hero.press("dodge", _stage.now)
			if left < (650.0 if hard else 500.0):
				if hard and left > 130.0:
					hero.wish = (hero.position - foe.position).normalized()
				return
		# A broken enemy is worth a walk. A raised lamp is better left alone.
		var cost: float = far - (6.0 if foe.state == Fighter.Kind.BROKEN else 0.0) + (4.0 if foe._answers({}) else 0.0) - (20.0 if foe == prey else 0.0)
		if cost < least:
			near = foe
			least = cost
	if near == null or errand != Vector3.INF and near.position.distance_to(hero.position) > 9.0:
		_run_errand(hero)
		return
	if near.position.distance_to(hero.position) > 3.0 and not Fighter.land.clear(Fighter.flat(hero.position), Fighter.flat(near.position), hero.position.y):
		var before: Vector3 = errand
		errand = near.position
		_run_errand(hero)
		errand = before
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
	var stands: Array = hero.style().get("stands", [0.0, 2.0])  # whoever throws keeps away
	if hero.state == Fighter.Kind.FREE:
		if way.length() > float(stands[1]) or not Fighter.land.clear(Fighter.flat(hero.position), Fighter.flat(near.position), hero.position.y):
			hero.wish = way.normalized()
		elif way.length() < float(stands[0]):
			hero.wish = -way.normalized().rotated(Vector3.UP, 0.6)
	if hero.kit.opening > 0.0:
		hero.press("strong", _stage.now)
	if _stage.now < _next or way.length() > float(stands[1]) + 0.6:
		return
	hero.press("light" if near.state == Fighter.Kind.BROKEN else PLAN[_count % PLAN.size()], _stage.now)
	_next = _stage.now + 0.3
	_count += 1


## Walks there, or leaps to whatever lies nearest to it.
func _run_errand(hero: Fighter) -> void:
	if errand == Vector3.INF or hero.leap != null:
		return
	var way: Vector3 = (errand - hero.position) * Vector3(1, 0, 1)
	var from: Vector2 = Fighter.flat(hero.position)
	if way.length() < 0.5 and absf(errand.y - hero.position.y) < 1.0:
		return
	if absf(errand.y - hero.position.y) < 0.6 and Fighter.land.clear(from, Fighter.flat(errand), hero.position.y):
		hero.wish = way.limit_length(1.0)
		return
	if hero.busy() or hero.qi < 25.0:
		return
	var best: Vector3 = Fighter.land.landing(hero.position, errand)
	var least: float = best.distance_to(errand) if best != Vector3.INF and not Fighter.land.wet(Fighter.flat(best), best.y) else INF
	for i: int in 16:
		for far: float in [3.0, 5.0, 7.5]:
			var there: Vector3 = Fighter.land.landing(hero.position, hero.position + Vector3(far, 0, 0).rotated(Vector3.UP, TAU * i / 16.0), true)
			if there != Vector3.INF and not Fighter.land.wet(Fighter.flat(there), there.y) and there.distance_to(errand) < least:
				best = there
				least = there.distance_to(errand)
	hero.leap_goal = best
	hero.press("leap", _stage.now)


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
