extends InnerArt
## 寒潭心法: hits slow and stack frost. Enough layers freeze, and the next heavy hit shatters.

var _cold: float = 0.0


func hit_landing(target: Fighter, move: Dictionary, power: Power) -> void:
	if target.state == Fighter.Kind.HELD and target.hold == Power.Hold.FROST:
		if move.get("heavy", false):
			power.damage *= float(rule["shatter"]) * might()
		return
	power.chill = 1.0
	if target.chill + 1.0 >= float(rule["layers"]):
		power.hold = Power.Hold.FROST
		power.hold_ms = float(rule["freezeMs"])


func hit_landed(hit: Dictionary) -> void:
	who.show_art("frost", hit["target"].position, hit["direction"], 0.8)
	if hit.get("shattered", false):
		who.show_art("shatter", hit["target"].position, hit["direction"], 1.6)
		if rule.has("shatterArea"):
			burst("shards", hit["target"].position, hit["direction"], float(rule["shatterArea"]), hit["target"])


## The shards chill whom they cut.
func _season(_move: String, _target: Fighter, power: Power) -> void:
	power.chill = maxf(float(rule.get("shardChill", 0.0)), _cold)


func release(at: Vector3, way: Vector3, share: float) -> void:
	who.show_art("shatter", at, way, 1.4)
	_cold = 2.0
	burst("shards", at, way, 0.5 * share)
	_cold = 0.0
