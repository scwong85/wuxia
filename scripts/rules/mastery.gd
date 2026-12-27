class_name Mastery
## How practice turns into the ten levels (重) of an art. Levels 4, 7 and 10 are the tiers of Build.TIERS and need a
## breakthrough (突破) besides practice. Practice beyond a missing one waits in a reserve of up to one level.

const NEEDS: PackedFloat32Array = [0.0, 0.0, 40.0, 80.0, 120.0, 210.0, 310.0, 420.0, 620.0, 850.0, 1100.0]  ## by level
const GATES: PackedInt32Array = [4, 7, 10]
const TOP: int = 10
const HIT: float = 1.0
const KILL: float = 4.0
const ANSWER: float = 3.0
const FINISH: float = 3.0
const BREAK: float = 2.0
const UNTOUCHED: float = 10.0
const KINDRED: float = 1.5  ## once another art of the same kind is mastered
const WORDS: PackedStringArray = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]


## The level for these points when `opened` breakthroughs are behind the hero.
static func level(points: float, opened: int) -> int:
	var most: int = TOP if opened >= GATES.size() else GATES[opened] - 1
	var now: int = 1
	while now < most and points >= NEEDS[now + 1]:
		now += 1
	return now


static func tier_of(at_level: int) -> int:
	return int(at_level >= 4) + int(at_level >= 7) + int(at_level >= 10)


## The first level of a tier.
static func level_of(tier_wanted: int) -> int:
	return 1 if tier_wanted <= 0 else GATES[mini(tier_wanted, GATES.size()) - 1]


static func tier(points: float, opened: int) -> int:
	return tier_of(level(points, opened))


static func name_of(at_level: int) -> String:
	return Words.say("第%s重") % (WORDS[at_level] if Words.language == "zh" else str(at_level))


## True when only a breakthrough is missing.
static func ripe(points: float, opened: int) -> bool:
	return opened < GATES.size() and points >= NEEDS[GATES[opened]]


## 0 to 1 on the way to the next level.
static func progress(points: float, opened: int) -> float:
	var now: int = level(points, opened)
	if now >= TOP:
		return 1.0
	return clampf((points - NEEDS[now]) / (NEEDS[now + 1] - NEEDS[now]), 0.0, 1.0)


## Points after practice. `easy` is less than 1 against weak enemies or without a teacher.
static func practise(points: float, opened: int, gain: float, easy: float = 1.0) -> float:
	var most: float = NEEDS[TOP]
	if opened < GATES.size():
		most = NEEDS[mini(GATES[opened] + 1, TOP)]
	return minf(points + gain * easy, maxf(most, points))
