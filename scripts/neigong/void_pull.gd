extends InnerArt
## 归墟诀: hits drag enemies closer. Damage taken charges the next form.

const FULL: float = 0.4  ## losing this share of health charges completely

var charge: float = 0.0
var _spending: FormClock
var _bonus: float = 0.0


func form_started(form: FormClock) -> void:
	_spending = null
	if charge < 0.05 or float(form.move["qi"]) <= 0.0:
		return
	_spending = form
	_bonus = charge
	who.show_art("charge", who.position, who.facing(), 1.0 + charge)
	charge = 0.0


func hit_landing(target: Fighter, _move: Dictionary, power: Power) -> void:
	if target.position.distance_to(who.position) > 1.3:
		power.pull = maxf(power.pull, float(rule["pull"]))
	if _spending != null and _spending == who.form:
		power.damage *= 1.0 + _bonus
		power.posture *= 1.0 + _bonus


func hit_landed(hit: Dictionary) -> void:
	who.show_art("pull", hit["target"].position, -hit["direction"], 0.8)


func hit_taken(damage: float) -> void:
	charge = minf(charge + damage / who.most_health / FULL * float(rule["charge"]), float(rule["charge"]))


func stored() -> float:
	return charge / float(rule["charge"])
