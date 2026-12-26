class_name StyleData
## Loads weapons and styles. Everybody shares one copy, so the tuning panel changes a move for the whole game.

const PATH: String = "res://data/styles/%s.json"

static var problems: PackedStringArray = []
static var _styles: Dictionary[String, Dictionary] = {}
static var _weapons: Dictionary = {}


static func load_style(id: String) -> Dictionary:
	if not _styles.has(id):
		var data: Dictionary = read(PATH % id)
		problems.append_array(DataCheck.style("data/styles/%s.json" % id, data, Person.clips()))
		_styles[id] = data
	return _styles[id]


static func family(id: String) -> Dictionary:
	if _weapons.is_empty():
		_weapons = read("res://data/weapons.json")
	return _weapons[id]


static func hit_stop(move: Dictionary, family_id: String) -> float:
	var usual: Dictionary = family(family_id)["hitStopMs"]
	return float(move.get("hitStopMs", usual["heavy" if move.get("heavy", false) else "light"]))


static func read(path: String) -> Dictionary:
	var json: JSON = JSON.new()
	var text: String = FileAccess.get_file_as_string(path)
	if json.parse(text) == OK and json.data is Dictionary:
		return json.data
	problems.append("%s: line %d: %s" % [path.trim_prefix("res://"), json.get_error_line(), json.get_error_message() if text != "" else "not found"])
	return {}


## Only a game run from the project folder can write its data files.
static func can_save() -> bool:
	return OS.has_feature("editor") and not OS.has_feature("web")


static func save(id: String) -> bool:
	var file: FileAccess = FileAccess.open(PATH % id, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JsonText.write(_styles[id]))
	return true
