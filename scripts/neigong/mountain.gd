extends InnerArt
## 磐岳功: small hits cannot interrupt a form, and heavy hits send a shockwave through the crowd.

var _last: FormClock


func steady() -> bool:
	return true


func hit_landed(hit: Dictionary) -> void:
	if not hit["heavy"] or who.form == _last and who.form != null:
		return
	_last = who.form
	who.show_art("wave", who.position + hit["direction"] * 0.8, hit["direction"], float(rule["size"]))
	burst("wave", who.position, hit["direction"], float(rule["share"]), hit["target"])
