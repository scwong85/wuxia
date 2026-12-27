extends GutTest
## Every asset needs an entry in data/credits.json, and every licence that the entry names must be there to read.

var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/credits.json"))["entries"]


func _files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for name_of_it: String in DirAccess.get_files_at("res://" + folder):
		if name_of_it.get_extension() not in ["import", "uid"]:
			found.append(folder.path_join(name_of_it))
	for inner: String in DirAccess.get_directories_at("res://" + folder):
		found.append_array(_files(folder.path_join(inner)))
	return found


func test_every_asset_has_a_licence() -> void:
	var all: PackedStringArray = _files("assets") + _files("addons")
	assert_gt(all.size(), 30)
	for file: String in all:
		assert_true(entries.any(func(one: Dictionary) -> bool: return one["files"].any(func(pattern: String) -> bool: return file.match(pattern))), file)


func test_every_entry_is_whole_and_its_text_is_there() -> void:
	var filter: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	for one: Dictionary in entries:
		assert_ne(one["what"] + one["by"], "")
		assert_ne(one["licence"], "")
		if one.has("kept"):
			assert_true(FileAccess.file_exists("res://" + str(one["kept"])), str(one["kept"]))
		for text: String in one.get("texts", []):
			assert_gt(FileAccess.get_file_as_string(text).length(), 400, text)
	for part: String in ["assets/fonts/OFL.txt", "addons/webrtc_native/LICENSE*"]:
		assert_eq(filter.count(part), 3, part + " must be in every download")
