extends InnerArt
## 养息诀: while a fight goes on, a breath every few seconds returns health and 真气. Standing idle returns nothing.

const APART: float = 2.5  ## seconds between two breaths, however well one dashes

var _since: float = 0.0
var _calm: bool = true  ## not struck since the last breath


func hit_taken(_damage: float) -> void:
	_calm = false


func turned_away(what: String) -> void:
	if what == "parry" and rule.has("draw") and _since >= APART:
		_breathe()


func tick(delta: float) -> void:
	if who.passives.fighting <= 0.0 or not who.alive():
		return
	_since += delta
	if _since >= float(rule["every"]):
		_breathe()


func _breathe() -> void:
	var deep: float = (float(rule.get("calm", 1.0)) if _calm else 1.0) * might()
	who.show_art("breathe", who.position, Vector3.UP, 0.8 + 0.3 * deep)
	if rule.has("guard") and who.health >= who.most_health:
		who.shield = maxf(who.shield, float(rule["guard"]))
		who.show_art("firm", who.position, who.facing(), 1.0)
	who.heal(who.most_health * float(rule["health"]) * deep)
	who.gain_qi(float(rule["qi"]) * deep)
	who.kit.sooner(who.style(), float(rule.get("cool", 0.0)) * might())
	_since = 0.0
	_calm = true
	did()


func stored() -> float:
	return clampf(_since / float(rule["every"]), 0.0, 1.0)


## Breathes out against everybody near.
func release(at: Vector3, _way: Vector3, share: float) -> void:
	_breathe()
	around(at, 3.5, 0.45 * share)
