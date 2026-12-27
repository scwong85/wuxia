class_name Damage
## Combat numbers. What the attacker adds comes as a Power.
## Some enemies are warded: 甲 armour holds off 外功, 罡 a guard of breath holds off 内劲. What the one resists, it is weak to the
## other. Nobody is immune, posture damage is never held off, and whoever is 破 has no ward until it recovers.

enum Ward { NONE, ARMOUR, BREATH }

const BASE: float = 20.0
const BROKEN_BONUS: float = 1.5
const HELD_OFF: float = 0.7
const WEAK: float = 1.15


static func health(move: Dictionary, target_broken: bool, power: Power, ward: Ward = Ward.NONE) -> float:
	return BASE * float(move["damage"]) * power.damage * (BROKEN_BONUS if target_broken else bite(power, ward))


static func posture(move: Dictionary, target_broken: bool, power: Power) -> float:
	return 0.0 if target_broken else float(move["posture"]) * power.posture


## What a ward leaves of a blow.
static func bite(power: Power, ward: Ward) -> float:
	match ward:
		Ward.ARMOUR:
			return lerpf(HELD_OFF, WEAK, power.inner)
		Ward.BREATH:
			return lerpf(WEAK, HELD_OFF, power.inner)
	return 1.0


## As data/enemies.json writes it.
static func ward_of(word: String) -> Ward:
	return {"armour": Ward.ARMOUR, "breath": Ward.BREATH}.get(word, Ward.NONE)
