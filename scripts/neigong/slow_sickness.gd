extends InnerArt
## 沉疴诀: blows leave poison in layers. It eats at health, makes the enemy's own blows weaker, and a strong attack can call it
## all out at once.

const APART: float = 0.3  ## seconds between two layers on one enemy, so that quick weapons are not ahead
const RIPE: float = 5.0  ## layers that a strong attack calls out
const REACH: float = 3.5

var _rests: Dictionary[Fighter, float] = {}
var _called: FormClock


func hit_landing(target: Fighter, _move: Dictionary, power: Power) -> void:
	if _rests.has(target):
		return
	_rests[target] = APART
	_poison(target, power, 1.0)


## Never more layers than this tier allows; a full enemy only stays sick for longer.
func _poison(target: Fighter, power: Power, layers: float) -> void:
	power.venom = clampf(float(rule["most"]) - target.venom, 0.0, layers)
	power.venom_bite = Damage.BASE * who.build.power(who.style()["id"]).damage * float(rule["bite"]) * might()
	power.venom_s = float(rule["lasts"])
	power.feeble = float(rule.get("feeble", 0.0)) * might()


func hit_landed(hit: Dictionary) -> void:
	var target: Fighter = hit["target"]
	who.show_art("venom", target.position, hit["direction"], 0.5 + 0.06 * target.venom)
	if rule.has("outbreak") and who.form != null and who.form != _called and target.alive() and target.venom >= RIPE and who.part_of(hit["id"]) in ["strong", "ultimate"]:
		_called = who.form
		_break_out(target, hit["direction"])


func _break_out(target: Fighter, way: Vector3) -> void:
	var power: Power = who.build.power(who.style()["id"])
	power.damage *= target.venom * float(rule["outbreak"]) * might()
	power.inner = 1.0
	power.knock = 0.4
	power.venom = -99.0
	who.show_art("outbreak", target.position, way, 1.6)
	HitResolver.extra(who, target, WayArt.TOUCH, way, power)
	if not target.alive():
		did()
	if rule.has("spread"):
		_pass_on(target)


func killed(target: Fighter) -> void:
	if target.venom > 0.0:
		did()
		if rule.has("spread"):
			_pass_on(target)


func _pass_on(from: Fighter) -> void:
	who.show_art("outbreak", from.position, Vector3.UP, REACH * 0.7)
	for foe: Fighter in who.way_art.near(from.position, REACH):
		if foe != from:
			_touch(foe, foe.position - from.position, 0.1, float(rule["spread"]))


func _touch(foe: Fighter, way: Vector3, strength: float, layers: float) -> void:
	var power: Power = who.build.power(who.style()["id"])
	power.damage *= strength
	power.posture *= strength
	power.inner = 1.0
	power.knock = 0.2
	_poison(foe, power, layers)
	HitResolver.extra(who, foe, WayArt.TOUCH, way.normalized() if way.length() > 0.05 else who.facing(), power)


func tick(delta: float) -> void:
	for foe: Fighter in _rests.keys():
		_rests[foe] -= delta
		if _rests[foe] <= 0.0:
			_rests.erase(foe)


func release(at: Vector3, _way: Vector3, share: float) -> void:
	who.show_art("outbreak", at, Vector3.UP, REACH * 0.7)
	for foe: Fighter in who.way_art.near(at, REACH):
		_touch(foe, foe.position - at, 0.3 * share, 3.0)
