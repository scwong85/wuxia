class_name StyleData
## Loads the styles in data/styles.


static func load_style(id: String) -> Dictionary:
	var path: String = "res://data/styles/%s.json" % id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("%s is missing or is not valid JSON" % path)
	return {}
