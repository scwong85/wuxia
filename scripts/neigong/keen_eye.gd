extends InnerArt
## 见隙诀: blows find the gap in a guard, 会心. Blows without being struck sharpen the eye, and a perfect dash makes sure of the next.

const FULL: int = 10  ## blows until the eye is as sharp as it gets

var _focus: int = 0


func keen() -> float:
	return (float(rule["keen"]) + float(rule.get("focus", 0.0)) * _focus) * might()


func keen_blow() -> float:
	return maxf(float(rule["blow"]), 1.1)


func hit_landed(hit: Dictionary) -> void:
	if rule.has("focus"):
		_focus = mini(_focus + 1, FULL)
	if (hit["power"] as Power).keen:
		who.kit.sooner(who.style(), float(rule.get("hurry", 0.0)))
		did()


func hit_taken(_damage: float) -> void:
	_focus = 0


func turned_away(what: String) -> void:
	if what == "parry" and rule.has("sure"):
		who.passives.sure = int(rule["sure"])


func stored() -> float:
	return float(_focus) / FULL


## One stroke through the nearest guard.
func release(at: Vector3, way: Vector3, share: float) -> void:
	var there: Array[Fighter] = who.way_art.near(at, 3.5)
	there.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.position.distance_to(at) < b.position.distance_to(at))
	if not there.is_empty():
		who.show_art("keen", there[0].position, way, 1.4)
		around(there[0].position, 0.1, 0.6 * keen_blow() * share)
