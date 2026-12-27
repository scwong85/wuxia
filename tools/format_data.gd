extends SceneTree
## Rewrites every file in data/ the way the game writes it. Usage: godot --headless -s tools/format_data.gd


func _init() -> void:
	for folder: String in ["res://data", "res://data/styles", "res://data/places"]:
		for file: String in DirAccess.get_files_at(folder):
			var path: String = folder.path_join(file)
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if file.get_extension() == "json" and data != null:
				FileAccess.open(path, FileAccess.WRITE).store_string(JsonText.write(data))
	quit()
