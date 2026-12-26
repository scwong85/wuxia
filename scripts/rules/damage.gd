class_name Damage
## Combat numbers. What the attacker adds comes as a Power.

const BASE: float = 20.0
const BROKEN_BONUS: float = 1.5


static func health(move: Dictionary, target_broken: bool, power: Power) -> float:
	return BASE * float(move["damage"]) * power.damage * (BROKEN_BONUS if target_broken else 1.0)


static func posture(move: Dictionary, target_broken: bool, power: Power) -> float:
	return 0.0 if target_broken else float(move["posture"]) * power.posture
