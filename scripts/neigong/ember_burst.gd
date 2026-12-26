extends InnerArt
## 赤曜诀: every third hit bursts behind the target.

var _count: int = 0


func hit_landed(hit: Dictionary) -> void:
	_count += 1
	if _count < int(rule["every"]):
		return
	_count = 0
	var at: Vector3 = hit["target"].position + hit["direction"] * 0.7
	who.show_art("burst", at, hit["direction"], float(rule["size"]))
	burst("burst", at, hit["direction"], float(rule["share"]))


func stored() -> float:
	return float(_count) / float(rule["every"])
