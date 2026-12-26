extends GutTest
## Browsers have no spare font, so every character in the game must be in the cut-down one.


func test_font_has_every_character() -> void:
	var font: Font = load("res://assets/fonts/wuxia_kai.ttf")
	var missing: String = ""
	for file: String in _files("res://data") + _files("res://scripts"):
		for c: String in FileAccess.get_file_as_string(file):
			if c.unicode_at(0) > 0x7f and not font.has_char(c.unicode_at(0)) and not missing.contains(c):
				missing += c
	assert_eq(missing, "", "run tools/make_font.py")


func _files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["json", "gd"]:
			found.append(folder.path_join(file))
	for inside: String in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(inside)))
	return found
