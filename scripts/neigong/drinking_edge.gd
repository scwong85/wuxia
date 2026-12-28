extends InnerArt
## 饮锋诀: every enemy that falls leaves a layer of edge: more damage and more 会心 for a while. Later the edge also drinks.

const FOR_BREAK: int = 2  ## a broken posture counts as this many, or a duel would never begin

var _edge: int = 0
var _left: float = 0.0


func keen() -> float:
	return float(rule["keen"]) * _edge * might()


func hit_landing(_target: Fighter, _move: Dictionary, power: Power) -> void:
	power.damage *= 1.0 + float(rule["gain"]) * _edge * might()


func hit_landed(hit: Dictionary) -> void:
	if _edge > 0 and rule.has("drain"):
		who.heal(who.most_health * float(rule["drain"]) * _edge * minf(float(hit["move"]["damage"]), 3.0) * might())
	if hit["result"] == "break":
		broke(hit["target"])


func broke(_target: Fighter) -> void:
	_whet(FOR_BREAK)


func killed(_target: Fighter) -> void:
	if _edge >= int(rule["most"]):
		did()
		if rule.has("rush"):
			who.kit.ready(who.style())
	_whet(1)


func _whet(layers: int) -> void:
	_edge = mini(_edge + layers, int(rule["most"]))
	_left = float(rule["lasts"])
	who.show_art("whet", who.position, who.facing(), 0.7 + 0.15 * _edge)


func tick(delta: float) -> void:
	if _edge <= 0:
		return
	_left -= delta
	if _left <= 0.0:
		_edge = _edge - 1 if rule.has("fades") else 0
		_left = float(rule.get("fades", 0.0))


func stored() -> float:
	return clampf(_left / float(rule["lasts"]), 0.0, 1.0) if _edge > 0 else 0.0


func marks() -> int:
	return _edge


func release(at: Vector3, _way: Vector3, share: float) -> void:
	_whet(1)
	around(at, 3.0, 0.5 * share)
