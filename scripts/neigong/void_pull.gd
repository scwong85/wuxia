extends InnerArt
## 归墟诀: hits drag enemies closer. Damage taken charges the next strong attack or ultimate.

const BLOW: float = 0.5  ## a move that does less is a guard and keeps the charge for the blow after it
const FULL: float = 0.4  ## losing this share of health charges completely

var charge: float = 0.0
var _spending: FormClock
var _bonus: float = 0.0


func form_started(form: FormClock) -> void:
	_spending = null
	var part: String = who.part_of(form.id)
	if charge < 0.05 or not part in ["strong", "ultimate"] or float(form.move["damage"]) < BLOW:
		return
	_spending = form
	_bonus = charge * (float(rule.get("release", 1.0)) if part == "ultimate" else 1.0) * might()
	who.show_art("charge", who.position, who.facing(), 1.0 + charge)
	charge = 0.0


func hit_landing(target: Fighter, _move: Dictionary, power: Power) -> void:
	if target.position.distance_to(who.position) > 1.3:
		power.pull = maxf(power.pull, float(rule["pull"]))
	if _spending != null and _spending == who.form:
		power.damage *= 1.0 + _bonus
		power.posture *= 1.0 + _bonus


func hit_landed(hit: Dictionary) -> void:
	who.gain_qi(float(rule.get("breath", 0.0)))
	who.show_art("pull", hit["target"].position, -hit["direction"], 0.8)


func hit_taken(damage: float) -> void:
	charge = minf(charge + damage / who.most_health / FULL * float(rule["charge"]), float(rule["charge"]))


func stored() -> float:
	return charge / float(rule["charge"])


func release(at: Vector3, _way: Vector3, share: float) -> void:
	who.show_art("pull", at, Vector3.UP, 2.2)
	for foe: Fighter in who.way_art.near(at, 5.0):
		who.way_art.touch(foe, foe.position - who.position, 0.4 * share, 1.0, {"pull": rule["pull"]})
