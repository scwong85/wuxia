extends GutTest
## Every file in data/styles must be sound, and mistakes in one must be named.


func test_styles_have_no_mistakes() -> void:
	for file: String in DirAccess.get_files_at("res://data/styles"):
		var id: String = file.get_basename()
		var style: Dictionary = StyleData.load_style(id)
		assert_eq(style.get("id"), id)
		assert_eq(DataCheck.style(id, style, Person.clips() + Beast.clips()), PackedStringArray())
		assert_true(StyleData.family(style["family"]).has("hitStopMs"))
		assert_has(Person.clips() + Beast.clips(), StyleData.family(style["family"])["parryClip"])


func test_player_styles_are_complete() -> void:
	for id: String in StyleData.player_styles():
		var style: Dictionary = StyleData.load_style(id)
		assert_true(style.has("arts"))
		assert_eq(style["chain"].size(), 3)
		assert_true(style["moves"][style["finisher"]]["finisher"])
		for light: String in style["chain"]:
			assert_lte(style["moves"][light]["hitWindowsMs"][0][0], 130.0 if style["family"] == "sabre" else 100.0, "%s starts at once" % light)


func test_mistakes_name_file_and_field() -> void:
	var broken: Dictionary = StyleData.load_style("tingyu").duplicate(true)
	broken["moves"]["tingyu.3"].erase("cancelFromMs")
	broken["moves"]["tingyu.1"]["shape"] = {"type": "blob"}
	broken["moves"]["tingyu.2"]["clip"] = "nothing"
	broken["moves"]["tingyu.4"]["strokes"][0]["from"] = "nose"
	broken["moves"]["tingyu.5"]["hitWindowsMs"] = [[300.0, 200.0]]
	broken["chain"].append("tingyu.9")
	broken["moves"]["tingyu.4"]["stedy"] = true
	broken["moves"]["tingyu.4"]["hold"] = {"by": "rope", "ms": 500.0, "for": 1.0}
	var found: String = "\n".join(DataCheck.style("x.json", broken, Person.clips() + Beast.clips()))
	for wanted: String in ["x.json: moves.tingyu.3.cancelFromMs is missing", "moves.tingyu.1.shape.type", "moves.tingyu.2.clip names nothing",
			"moves.tingyu.4.strokes[0].from", "moves.tingyu.5.hitWindowsMs[0]", "moves.tingyu.4.stedy", "moves.tingyu.4.hold.by", "moves.tingyu.4.hold.for", "chain names tingyu.9"]:
		assert_string_contains(found, wanted)
	assert_gt(DataCheck.style("x.json", {}).size(), 3, "an empty file is no crash")


func test_data_files_are_written_the_way_the_game_saves_them() -> void:
	for folder: String in ["res://data", "res://data/styles"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				var text: String = FileAccess.get_file_as_string(folder.path_join(file))
				assert_eq(JsonText.write(JSON.parse_string(text)), text, file + ": run tools/format_data.gd")


func test_inner_arts_have_no_mistakes() -> void:
	assert_eq(DataCheck.inners("neigong.json", StyleData.inners()), PackedStringArray())
	assert_eq(DataCheck.usage("usage.json", StyleData.read("res://data/usage.json")), PackedStringArray())
	assert_eq(StyleData.inners().size(), 10)
	assert_gt(DataCheck.inners("x.json", {"a": {}}).size(), 5)
