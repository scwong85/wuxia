class_name StyleData
## Loads weapons and styles. Everybody shares one copy, so the tuning panel changes a move for the whole game.

const PATH: String = "res://data/styles/%s.json"

static var problems: PackedStringArray = []
static var _styles: Dictionary[String, Dictionary] = {}
static var _weapons: Dictionary = {}
static var _attributes: Dictionary = {}
static var _player_styles: PackedStringArray = []
static var _enemies: Dictionary = {}
static var _world: Dictionary = {}
static var _zones: Dictionary = {}
static var _breakables: Dictionary = {}
static var _epiphanies: Dictionary = {}
static var _craft: Dictionary = {}
static var _encounters: Dictionary = {}
static var _gear: Dictionary = {}
static var _looks: Dictionary = {}
static var _portraits: Dictionary = {}
static var _films: Dictionary = {}
static var _schools: Dictionary = {}
static var _dungeons: Dictionary = {}
static var _places: Dictionary[String, Dictionary] = {}
static var _inners: Dictionary = {}


static func load_style(id: String) -> Dictionary:
	if not _styles.has(id):
		var data: Dictionary = read(PATH % id)
		problems.append_array(DataCheck.style("data/styles/%s.json" % id, data, Person.clips() + Beast.clips()))
		Words.teach(data)
		_styles[id] = data
	return _styles[id]


static func families() -> Dictionary:
	if _weapons.is_empty():
		_weapons = told("res://data/weapons.json")
	return _weapons


static func family(id: String) -> Dictionary:
	return families()[id]


## All 内功 by id.
static func inners() -> Dictionary:
	if _inners.is_empty():
		_inners = read("res://data/neigong.json")
		problems.append_array(DataCheck.inners("data/neigong.json", _inners))
		Words.teach(_inners)
	return _inners


static func inner(id: String) -> Dictionary:
	return inners().get(id, {})


## A move of a style ("tingyu.1") or a hit of a 内功 ("chiyao.burst"); empty when there is none.
## Every style a player can learn, in the order of the files.
static func player_styles() -> PackedStringArray:
	if _player_styles.is_empty():
		for id: String in read("res://data/progress.json")["styles"]:
			_player_styles.append(id)
	return _player_styles


## data/enemies.json: who fights the player.
static func enemies() -> Dictionary:
	if _enemies.is_empty():
		_enemies = read("res://data/enemies.json")
		for id: String in _enemies:
			_enemies[id]["id"] = id
		problems.append_array(DataCheck.foes("data/enemies.json", _enemies))
		Words.teach(_enemies)
	return _enemies


## data/encounters.json: single fights, wave by wave.
static func encounters() -> Dictionary:
	if _encounters.is_empty():
		_encounters = told("res://data/encounters.json")
		for id: String in _encounters:
			for wave: Dictionary in _encounters[id]["waves"]:
				for kind: String in wave:
					if not enemies().has(kind):
						problems.append("data/encounters.json: %s names %s, which is not in enemies.json" % [id, kind])
	return _encounters


## data/gear.json: items, their grades and their traits.
static func gear() -> Dictionary:
	if _gear.is_empty():
		_gear = told("res://data/gear.json")
	return _gear


## data/films.json: painted scenes that play over the game, see FilmPanel.
static func films() -> Dictionary:
	if _films.is_empty():
		_films = told("res://data/films.json")
		problems.append_array(DataCheck.films("data/films.json", _films))
	return _films


## Who has a portrait, and what face goes with which words, see Portrait.
static func portraits() -> Dictionary:
	if _portraits.is_empty():
		_portraits = read("res://data/portraits.json")
	return _portraits


## data/looks.json: what a hero can look like, and how equipment shows on them.
static func looks() -> Dictionary:
	if _looks.is_empty():
		_looks = told("res://data/looks.json")
	return _looks


static func attributes() -> Dictionary:
	if _attributes.is_empty():
		_attributes = read("res://data/attributes.json")
		problems.append_array(DataCheck.attributes("data/attributes.json", _attributes))
		Words.teach(_attributes)
	return _attributes


## How the damage of a style is shared between 外功 (x) and 内劲 (y).
static func shares(style: String) -> Vector2:
	var about: Dictionary = load_style(style)
	var outer: float = float(about.get("outer", family(about["family"]).get("outer", 1.0)))
	return Vector2(outer, 1.0 - outer)


## "might" evens out what styles do in a fight, as tools/heroes.py styles measures it.
static func might(style: String) -> float:
	return float(load_style(style).get("might", 1.0)) if style != "" else 1.0


## The attribute that makes its 外功 stronger.
static func drives(style: String) -> String:
	return family(load_style(style)["family"])["grows"]


static func schools() -> Dictionary:
	if _schools.is_empty():
		_schools = told("res://data/schools.json")
	return _schools


## What can be cut or broken, see Breakables.
static func breakables() -> Dictionary:
	if _breakables.is_empty():
		_breakables = read("res://data/breakables.json")
		problems.append_array(DataCheck.breakables("data/breakables.json", _breakables))
	return _breakables


## Areas, people and tasks, see World.
static func world() -> Dictionary:
	if _world.is_empty():
		_world = read("res://data/world.json")
		problems.append_array(DataCheck.world("data/world.json", _world))
		Words.teach(_world)
	return _world


## The name of a style or a 内功.
static func told_name(art: String) -> String:
	return str((inner(art) if inners().has(art) else load_style(art))["name"])


## What can come to a hero on the road, see Epiphanies.
static func epiphanies() -> Dictionary:
	if _epiphanies.is_empty():
		_epiphanies = read("res://data/epiphanies.json")
		problems.append_array(DataCheck.epiphanies("data/epiphanies.json", _epiphanies))
		Words.teach(_epiphanies)
	return _epiphanies


## data/craft.json: what fills the pouch and what is made of it, see Craft.
static func craft() -> Dictionary:
	if _craft.is_empty():
		_craft = read("res://data/craft.json")
		problems.append_array(DataCheck.craft("data/craft.json", _craft))
		Words.teach(_craft)
	return _craft


static func dungeons() -> Dictionary:
	if _dungeons.is_empty():
		_dungeons = told("res://data/dungeons.json")
	return _dungeons


## data/zones.json: large stretches of land, see Zone. One that is "like" another has everything of it that it does not name itself.
static func zones() -> Dictionary:
	if _zones.is_empty():
		_zones = read("res://data/zones.json")
		for one: Dictionary in _zones["zones"].values():
			if one.has("like"):
				one.merge(_zones["zones"][one["like"]])
		problems.append_array(DataCheck.zones("data/zones.json", _zones))
		Words.teach(_zones)
	return _zones


## The layout of data/places/<id>.json, or {} for "". A name that begins with "zone/" is worked out, see Zone.
static func place(id: String) -> Dictionary:
	if id == "":
		return {}
	if id.begins_with(Zone.PREFIX):
		if not _places.has(id):
			for old: String in _places.keys():
				if old.begins_with(Zone.PREFIX) and _places.size() > 60:
					_places.erase(old)
			_places[id] = Zone.from_name(id)
		return _places[id]
	if not _places.has(id):
		_places[id] = read("res://data/places/%s.json" % id)
		problems.append_array(DataCheck.place("data/places/%s.json" % id, _places[id]))
		Words.teach(_places[id])
	return _places[id]


static func find_move(id: String) -> Dictionary:
	var owner: String = id.get_slice(".", 0)
	var from: Dictionary = inner(owner)
	if from.is_empty() and FileAccess.file_exists(PATH % owner):
		from = load_style(owner)
	return from.get("moves", {}).get(id, {})


static func hit_stop(move: Dictionary, family_id: String) -> float:
	var usual: Dictionary = family(family_id)["hitStopMs"]
	return float(move.get("hitStopMs", usual["heavy" if move.get("heavy", false) else "light"]))


## Reads a file whose texts a player sees, see Words.
static func told(path: String) -> Dictionary:
	var data: Dictionary = read(path)
	Words.teach(data)
	return data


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
	Words.as_written(func() -> void: file.store_string(JsonText.write(_styles[id])))
	return true
