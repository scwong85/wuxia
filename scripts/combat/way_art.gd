class_name WayArt
## What the chosen 变招 of a hero do while a fight goes on. Like InnerArt it runs only in the game of its owner; blows that it
## adds are the plain move "air.touch" with their strength in the Power, so friends need no more than that.

const TOUCH: String = "air.touch"
const PAUSE: float = 0.08
const ALONE: float = 4.0
const CROWD: float = 5.0
const LOW: float = 0.35
const SAME_MOST: int = 5
const OTHERS: float = 0.75  ## what is left for the others when a way seeks the strongest

var who: Fighter
var _coming: Array[Dictionary] = []
var _fields: Array[Dictionary] = []
var _last: Fighter
var _struck: Array[Fighter] = []  ## in this dash
var _pass_in: float = 0.0
var _row: int = 0  ## hits on _last without another in between
var _done: Dictionary[Fighter, FormClock] = {}  ## for whom this form has already had its extra blows


func _init(fighter: Fighter) -> void:
	who = fighter


func way(id: String) -> Dictionary:
	return who.build.way_for(who.style(), id)


func form_started(form: FormClock) -> void:
	_done.clear()
	var here: Dictionary = way(form.id)
	if here.get("around", false):
		who.show_art("sweep", who.position, who.facing(), minf(float(form.move["shape"].get("radius", 2.5)), 4.0))
	if here.has("wide") and form.move["shape"].has("length"):
		who.show_art("curtain", who.position, form_way(), minf(float(form.move["shape"]["length"]), 4.0))
	if here.has("linger"):
		var about: Dictionary = here["linger"]
		_fields.append({"in": float(form.move["hitWindowsMs"][-1][0]) / 1000.0, "left": float(about["seconds"]), "at": who.position, "about": about, "way": here})


func form_way() -> Vector3:
	return who.heading() if who.heading().length() > 0.05 else who.facing()


## A hit is about to land. `power` may still be changed.
func hit_landing(target: Fighter, power: Power, id: String) -> void:
	var here: Dictionary = way(id)
	if target == _last:
		_row = mini(_row + 1, SAME_MOST)
	else:
		_last = target
		_row = 0
	if here.is_empty():
		return
	var more: float = float(here.get("damage", 1.0))
	if here.has("alone") and near(target.position, ALONE).size() <= 1:
		more += float(here["alone"])
	if here.has("crowd") and near(who.position, CROWD).size() >= 3:
		more += float(here["crowd"])
	if here.has("low") and target.health < target.most_health * LOW:
		more += float(here["low"])
	if here.has("focus"):
		more *= 1.0 + float(here["focus"]) if target == _strongest() else OTHERS
	var steady: float = 1.0 + float(here.get("same", 0.0)) * _row
	power.damage *= more * steady
	power.posture *= float(here.get("posture", 1.0)) * steady
	power.knock *= float(here.get("knock", 1.0))
	power.bleed += float(here.get("bleed", 0.0)) * Damage.BASE
	power.chill += float(here.get("chill", 0.0))
	power.pull = maxf(power.pull, float(here.get("pull", 0.0)))
	if here.has("hold"):
		if power.hold == Power.Hold.NONE:
			power.hold = Power.Hold.POINT
		power.hold_ms = maxf(power.hold_ms, float(here["hold"]))


func hit_landed(hit: Dictionary, id: String) -> void:
	var here: Dictionary = way(id)
	if here.is_empty():
		return
	if here.has("ready"):
		who.kit.sooner(who.style(), float(here["ready"]))
	var target: Fighter = hit["target"]
	if not hit["last"] or _done.has(target):
		return
	_done[target] = who.form
	var strength: float = (hit["power"] as Power).damage * float(hit["move"]["damage"])
	var inner: float = (hit["power"] as Power).inner
	if here.has("again"):
		for i: int in int(here["again"]["count"]):
			again(hit, float(here["again"]["share"]), i + 1)
	if here.has("splash"):
		var others: Array[Fighter] = near(target.position, float(here["splash"]["radius"]))
		if others.size() > 1:
			who.show_art("spill", target.position, hit["direction"], float(here["splash"]["radius"]) * 0.8)
		for foe: Fighter in others:
			if foe != target:
				var over: Vector3 = foe.position - target.position
				who.show_art("pass", target.position, over.normalized() if over.length() > 0.05 else who.facing(), minf(over.length(), 4.0))
				touch(foe, foe.position - target.position, strength * float(here["splash"]["share"]), inner)


## The same blow once more, a moment later.
func again(hit: Dictionary, share: float, place: int = 1) -> void:
	var power: Power = hit["power"]
	_coming.append({"in": PAUSE * place, "target": hit["target"], "way": hit["direction"], "strength": power.damage * float(hit["move"]["damage"]) * share, "inner": power.inner})


func tick(delta: float) -> void:
	_pass_by(delta)
	for one: Dictionary in _coming.duplicate():
		one["in"] -= delta
		if one["in"] <= 0.0:
			_coming.erase(one)
			if is_instance_valid(one["target"]) and one["target"].alive():
				who.show_art("again", one["target"].position, one["way"], 1.0)
				touch(one["target"], one["way"], one["strength"], one["inner"])
	for field: Dictionary in _fields.duplicate():
		field["in"] -= delta
		if field["in"] > 0.0:
			continue
		var about: Dictionary = field["about"]
		field["in"] = float(about["every"])
		field["left"] -= float(about["every"])
		if field["left"] < 0.0 or not who.alive():
			_fields.erase(field)
			continue
		if about.get("follows", false):
			field["at"] = who.position
		who.show_art("fall", field["at"], Vector3.UP, float(about["radius"]))
		var power: Power = who.build.power(who.style()["id"], "ultimate")
		for foe: Fighter in near(field["at"], float(about["radius"])):
			touch(foe, foe.position - field["at"], power.damage * float(about["share"]), power.inner, field["way"])


## A dash, a swap or a landing. What has come on the road may make a blow of it.
func moment(what: String) -> void:
	for one: Dictionary in Epiphanies.at(what, who.build.epiphanies):
		var about: Dictionary = one["strike"]
		var power: Power = who.build.power(who.style()["id"])
		who.show_art("sweep" if what != "land" else "wave", who.position, who.facing(), float(about["radius"]))
		for foe: Fighter in near(who.position, float(about["radius"])):
			if not _struck.has(foe) or what != "dash":
				_struck.append(foe)
				touch(foe, foe.position - who.position, power.damage * float(about["share"]), power.inner, one)


## Along the way of a dash.
func _pass_by(delta: float) -> void:
	if who.state != Fighter.Kind.DODGE:
		_struck.clear()
		return
	_pass_in -= delta
	if _pass_in <= 0.0 and not Epiphanies.at("dash", who.build.epiphanies).is_empty():
		_pass_in = 0.07
		moment("dash")


func going() -> bool:
	return not _coming.is_empty() or not _fields.is_empty()


## Ends everything that still goes on, for a new room.
func clear() -> void:
	_coming.clear()
	_fields.clear()
	_last = null
	_row = 0


## A blow of its own: `strength` is damage in the measure of a move, `move` air.touch or the heavy air.shove.
func touch(target: Fighter, direction: Vector3, strength: float, inner: float, here: Dictionary = {}, move: String = TOUCH) -> void:
	if not target.alive():
		return
	direction.y = 0.0
	var power: Power = Power.new()
	power.damage = strength
	power.inner = inner
	power.posture = who.build.factor("posture") * strength
	power.knock = float(here.get("knock", 0.4))
	power.chill = float(here.get("chill", 0.0))
	power.pull = float(here.get("pull", 0.0))
	power.bleed = float(here.get("bleed", 0.0)) * Damage.BASE
	if here.has("by"):
		power.hold = Power.Hold[str(here["by"]).to_upper()]
		power.hold_ms = float(here["hold"])
	if here.has("venom"):
		power.venom = clampf(4.0 - target.venom, 0.0, float(here["venom"]))
		power.venom_bite = Damage.BASE * who.build.power(who.style()["id"]).damage * 0.02
		power.venom_s = 2.5
		power.feeble = float(here.get("feeble", 0.0))
	HitResolver.extra(who, target, move, direction.normalized() if direction.length() > 0.05 else who.facing(), power)


func near(there: Vector3, reach: float) -> Array[Fighter]:
	return who.foes.filter(func(foe: Fighter) -> bool: return is_instance_valid(foe) and foe.alive() and foe.position.distance_to(there) <= reach + Fighter.RADIUS)


func _strongest() -> Fighter:
	var best: Fighter
	for foe: Fighter in near(who.position, 14.0):
		if best == null or foe.most_health > best.most_health or foe.most_health == best.most_health and foe.health < best.health:
			best = foe
	return best
