class_name FightState
## What a fighter can be doing, and what may interrupt it.

enum Kind { FREE, ATTACK, PARRY, DODGE, HURT, BROKEN, DOWN, HELD, LEAP }

const PARRY_WINDOW_MS: float = 150.0
const PARRY_MS: float = 380.0
const DODGE_MS: float = 340.0
const DODGE_SAFE_MS: float = 230.0
const DODGE_CANCEL_MS: float = 210.0
const BROKEN_MS: float = 2700.0


## `ms` is the time since the state began, `move` the running move when attacking.
static func allows(kind: Kind, ms: float, action: String, move: Dictionary = {}) -> bool:
	match kind:
		Kind.FREE:
			return true
		Kind.ATTACK:
			return ms >= float(move["dodgeFromMs"] if action == "dodge" else move["cancelFromMs"])
		Kind.PARRY:
			return ms >= PARRY_MS
		Kind.DODGE:
			return ms >= (DODGE_MS if action == "dodge" else DODGE_CANCEL_MS)
		Kind.LEAP:
			return action == "light" and ms >= 80.0 or action == "leap" and ms >= 220.0
	return false


static func parries(kind: Kind, ms: float, more: float = 0.0) -> bool:
	return kind == Kind.PARRY and ms <= PARRY_WINDOW_MS + more


static func evades(kind: Kind, ms: float, more: float = 0.0) -> bool:
	return kind == Kind.DODGE and ms <= DODGE_SAFE_MS + more
