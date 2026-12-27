extends InnerArt
## 赤曜诀: every third hit bursts behind the target. Later the burst sets on fire, and what burns bursts as well.

const AFTER: float = 0.14
const MOST: int = 3  ## bursts that one burst can set off

var _count: int = 0
var _coming: Array[Dictionary] = []
var _spreads: bool = false


func hit_landed(hit: Dictionary) -> void:
	_count += 1
	if _count < int(rule["every"]):
		return
	_count = 0
	_burst(hit["target"].position + hit["direction"] * 0.7, hit["direction"], float(rule["share"]), rule.get("chain", false))


func _burst(at: Vector3, way: Vector3, share: float, spreads: bool) -> void:
	who.show_art("burst", at, way, float(rule["size"]) * (1.0 if share == float(rule["share"]) else 0.7))
	_spreads = spreads
	burst("burst", at, way, share)
	_spreads = false


func _season(_move: String, target: Fighter, power: Power) -> void:
	if _spreads and target.bleed > 0.0 and _coming.size() < MOST:
		_coming.append({"in": AFTER * (_coming.size() + 1), "target": target})
	power.bleed = float(rule.get("burn", 0.0)) * Damage.BASE


func tick(delta: float) -> void:
	for one: Dictionary in _coming.duplicate():
		one["in"] -= delta
		if one["in"] > 0.0:
			continue
		_coming.erase(one)
		if is_instance_valid(one["target"]):
			_burst(one["target"].position, who.facing(), float(rule["share"]) * 0.5, false)


func stored() -> float:
	return float(_count) / float(rule["every"])


func release(at: Vector3, way: Vector3, share: float) -> void:
	_burst(at, way, float(rule["share"]) * share, rule.get("chain", false))
