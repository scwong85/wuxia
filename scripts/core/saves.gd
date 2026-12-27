class_name Saves
## Heroes on this device. Each has a file and the copy before it, so a broken write never costs a hero. A hero can leave
## as a file or as a line of text, and come in the same way on another device.

const SLOTS: int = 3
const MARK: String = "WX1."

static var folder: String = "user://"
static var _web_callback: JavaScriptObject = null


static func path(slot: int) -> String:
	return folder.path_join("hero_%d.json" % slot)


static func load_slot(slot: int) -> HeroRecord:
	for file: String in [path(slot), path(slot) + ".bak"]:
		if FileAccess.file_exists(file):
			var hero: HeroRecord = read(FileAccess.get_file_as_string(file))
			if hero != null:
				return hero
	return null


## False when a file is there that this game cannot read, such as one from a newer version. It must not be written over.
static func is_free(slot: int) -> bool:
	return not FileAccess.file_exists(path(slot)) and not FileAccess.file_exists(path(slot) + ".bak")


static func store(slot: int, hero: HeroRecord) -> bool:
	if FileAccess.file_exists(path(slot)) and read(FileAccess.get_file_as_string(path(slot))) != null:
		DirAccess.copy_absolute(path(slot), path(slot) + ".bak")
	var file: FileAccess = FileAccess.open(path(slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(write(hero))
	return true


## A hero taken off the list stays as a file, in case it was a mistake.
static func remove(slot: int) -> void:
	if FileAccess.file_exists(path(slot)):
		DirAccess.rename_absolute(path(slot), path(slot) + ".removed")
	if FileAccess.file_exists(path(slot) + ".bak"):
		DirAccess.remove_absolute(path(slot) + ".bak")


# --- As text

static func write(hero: HeroRecord) -> String:
	return JSON.stringify({"game": "wuxia", "hero": hero.to_data()})


## Understands both the file and the line of text. Null when it is neither.
static func read(text: String) -> HeroRecord:
	text = text.strip_edges()
	if text.begins_with(MARK):
		if RegEx.create_from_string("^[A-Za-z0-9+/]+=*$").search(text.trim_prefix(MARK)) == null or text.trim_prefix(MARK).length() % 4 != 0:
			return null
		var packed: PackedByteArray = Marshalls.base64_to_raw(text.trim_prefix(MARK))
		if packed.size() < 20 or packed.size() > 200000 or packed[0] != 0x1f or packed[1] != 0x8b:
			return null
		text = packed.decompress_dynamic(2000000, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or json.data.get("game") != "wuxia" or not json.data.get("hero") is Dictionary:
		return null
	return HeroRecord.from_data(json.data["hero"])


static func code(hero: HeroRecord) -> String:
	return MARK + Marshalls.raw_to_base64(write(hero).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))


# --- As a file

static func give_file(parent: Node, hero: HeroRecord) -> void:
	var name: String = "wuxia_hero.json"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(write(hero).to_utf8_buffer(), name, "application/json")
		return
	var dialog: FileDialog = _dialog(parent, FileDialog.FILE_MODE_SAVE_FILE)
	dialog.current_file = name
	dialog.file_selected.connect(func(to: String) -> void:
		var file: FileAccess = FileAccess.open(to, FileAccess.WRITE)
		if file != null:
			file.store_string(write(hero)))


## `done` gets the HeroRecord, or null when the file holds none.
static func take_file(parent: Node, done: Callable) -> void:
	if OS.has_feature("web"):
		_web_callback = JavaScriptBridge.create_callback(func(args: Array) -> void: done.call(read(str(args[0]))))
		JavaScriptBridge.get_interface("window").wuxiaImport = _web_callback
		JavaScriptBridge.eval("""(() => {
			const input = document.createElement('input');
			input.type = 'file'; input.accept = '.json,application/json';
			input.onchange = () => { if (input.files[0]) input.files[0].text().then((t) => window.wuxiaImport(t)); };
			input.click();
		})();""", true)
		return
	_dialog(parent, FileDialog.FILE_MODE_OPEN_FILE).file_selected.connect(func(from: String) -> void: done.call(read(FileAccess.get_file_as_string(from))))


static func _dialog(parent: Node, mode: FileDialog.FileMode) -> FileDialog:
	var made: FileDialog = FileDialog.new()
	made.access = FileDialog.ACCESS_FILESYSTEM
	made.file_mode = mode
	made.use_native_dialog = true
	made.filters = ["*.json;Wuxia hero;application/json,text/plain,application/octet-stream"]
	parent.add_child(made)
	made.popup_centered(Vector2i(800, 520))
	return made
