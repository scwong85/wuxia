extends InnerArt
## 磐岳功: small hits cannot interrupt a form, and heavy hits send a shockwave through the crowd.

var _last: FormClock


func steady() -> bool:
	return true


func form_started(form: FormClock) -> void:
	if rule.has("shield") and who.part_of(form.id) == "strong":
		who.shield = float(rule["shield"])
		who.show_art("charge", who.position, who.facing(), 1.2)


func unshaken() -> bool:
	return rule.get("unshaken", false) and who.form != null and who.part_of(who.form.id) == "ultimate"


func hit_landed(hit: Dictionary) -> void:
	if not hit["heavy"] or who.form == _last and who.form != null:
		return
	_last = who.form
	who.show_art("wave", who.position + hit["direction"] * 0.8, hit["direction"], float(rule["size"]))
	burst("wave", who.position, hit["direction"], float(rule["share"]), hit["target"])


func release(at: Vector3, way: Vector3, share: float) -> void:
	who.show_art("wave", at + way * 0.8, way, float(rule["size"]))
	burst("wave", at, way, float(rule["share"]) * share)
