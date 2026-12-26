extends GutTest
## Every move in data/styles must fit its clip and its own times.


func test_styles() -> void:
	var clips: Array = Array(Person.new("Hero").player.get_animation_list())
	for file: String in DirAccess.get_files_at("res://data/styles"):
		var style: Dictionary = StyleData.load_style(file.get_basename())
		assert_eq(str(style.get("id")), file.get_basename())
		assert_has(clips, style["stance"])
		for id: String in style["chain"] + style["forms"]:
			assert_has(style["moves"], id)
		for id: String in style["moves"]:
			var move: Dictionary = style["moves"][id]
			var hit: Array = move["hitWindowMs"]
			var stroke: Array = move["strokeMs"]
			assert_has(clips, move["clip"], id)
			assert_true(0 < hit[0] and hit[0] < hit[1], "%s: the hit window opens before it closes" % id)
			assert_true(hit[1] <= move["cancelFromMs"] and move["cancelFromMs"] <= move["lengthMs"], "%s: hit, cancel, end" % id)
			assert_true(stroke[0] < stroke[1] and stroke[1] <= move["lengthMs"], "%s: stroke" % id)
			assert_has(["arc", "capsule"], move["shape"]["type"], id)
			assert_has(["cut", "thrust"], move["stroke"]["kind"], id)


func test_light_attacks_start_fast() -> void:
	var style: Dictionary = StyleData.load_style("tingyu")
	for id: String in style["chain"]:
		assert_lte(float(style["moves"][id]["hitWindowMs"][0]), 100.0, id)
