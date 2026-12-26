class_name Mastery
## How practice turns into tiers. Points alone reach the end of a tier; the next one opens with a breakthrough.

const NEEDS: PackedFloat32Array = [0.0, 120.0, 420.0, 1100.0]
const HIT: float = 1.0
const KILL: float = 4.0


## The tier for these points when `opened` breakthroughs are behind the hero.
static func tier(points: float, opened: int) -> int:
	var reached: int = 0
	for i: int in range(1, NEEDS.size()):
		if points >= NEEDS[i]:
			reached = i
	return mini(reached, opened)


## True when only a breakthrough is missing.
static func ripe(points: float, opened: int) -> bool:
	return opened < Build.TOP and points >= NEEDS[opened + 1]


## 0 to 1 on the way to the next tier.
static func progress(points: float, opened: int) -> float:
	var now: int = tier(points, opened)
	if now >= Build.TOP:
		return 1.0
	return clampf((points - NEEDS[now]) / (NEEDS[now + 1] - NEEDS[now]), 0.0, 1.0)


## Points after a hit. Practice beyond a missing breakthrough is lost. `easy` is less than 1 against weak enemies.
static func practise(points: float, opened: int, gain: float, easy: float = 1.0) -> float:
	var most: float = NEEDS[mini(opened + 1, Build.TOP)]
	return minf(points + gain * easy, maxf(most, points))
