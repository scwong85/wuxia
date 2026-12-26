extends SceneTree
## Compiles every script, so mistakes show at once. Usage: godot --headless -s tools/check.gd


func _initialize() -> void:
	# One frame later, when Events, Settings and Party exist.
	(func() -> void:
		_folder("res://scripts")
		quit()).call_deferred()


func _folder(path: String) -> void:
	for file: String in DirAccess.get_files_at(path):
		if file.get_extension() == "gd":
			load(path.path_join(file))
	for inside: String in DirAccess.get_directories_at(path):
		_folder(path.path_join(inside))
