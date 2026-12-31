class_name Words
## The languages of the game. Every text in the code and the data is written once, and that text is the key;
## data/words.json says what it is in Mandarin and in English. Labels and buttons translate their text by themselves, also
## when the language changes while they are shown. A text that is put together or drawn by hand asks `say` for its pattern.
## No language may show a word of the other one: tests/integration/test_words.gd looks at every page.

const LANGUAGES: Dictionary[String, String] = {"zh": "中文", "en": "English"}
const FIELDS: PackedStringArray = ["about", "hint", "parryText", "passiveText", "says", "text", "character", "nature", "closed", "reply", "play", "good", "mind", "head", "fact", "doubt", "motto"]

static var language: String = "zh"
static var _ready: bool = false
static var _texts: Array[Array] = []  ## [dictionary or list, key, the text as it is written in the file]
static var _glossary: Dictionary = {}


static func say(key: String) -> String:
	if not _ready:
		use(language)
	return str(TranslationServer.translate(key))


static func use(which: String) -> void:
	if not _ready:
		_ready = true
		_load()
	language = which if LANGUAGES.has(which) else "zh"
	TranslationServer.set_locale(language)
	for one: Array in _texts:
		_put(one)


static func _load() -> void:
	var all: Dictionary = StyleData.read("res://data/words.json")
	_glossary = all.get("glossary", {})
	var made: Dictionary[String, Translation] = {}
	for which: String in LANGUAGES:
		made[which] = Translation.new()
		made[which].locale = which
	for key: String in all.get("zh", {}):
		made["zh"].add_message(key, all["zh"][key])
		made["en"].add_message(key, all["en"].get(key, plain(key)))
	for key: String in all.get("en", {}):
		made["en"].add_message(key, all["en"][key])
		if not all["zh"].has(key):
			made["zh"].add_message(key, key)
	for word: String in _glossary:
		if not all["en"].has(word):
			made["en"].add_message(word, plain(word))
		if not all["zh"].has(word):
			made["zh"].add_message(word, word)  # or the English one would be taken
	for which: String in made:
		TranslationServer.add_translation(made[which])


## An English text with the names of our arts in it, such as 真气, in English alone.
static func plain(text: String) -> String:
	var made: String = text
	for word: String in _glossary:
		made = made.replace(word, _glossary[word])
	return made if made == text or made == "" else made[0].to_upper() + made.substr(1)


## Everything in a data file that a player can read speaks the language from now on. A thing with a "name" and its "english"
## keeps both; its name is the one of the language.
static func teach(data: Variant) -> void:
	if data is Array:
		for one: Variant in data:
			teach(one)
	elif data is Dictionary:
		for key: String in data:
			var what: Variant = data[key]
			if what is String and (key == "name" or FIELDS.has(key) or key == "english" and not data.has("name")):
				_keep(data, key, what, str(data.get("english", "")) if key == "name" else "")
			elif key == "milestones" or key in ["text", "reply"] and what is Array:
				for i: int in what.size():
					_keep(what, i, what[i], "")
			else:
				teach(what)


## For writing a file: the texts as they were.
static func as_written(work: Callable) -> void:
	for one: Array in _texts:
		one[0][one[1]] = one[2]
	work.call()
	for one: Array in _texts:
		_put(one)


static func _keep(where: Variant, key: Variant, text: String, english: String) -> void:
	_texts.append([where, key, text, english])
	_put(_texts[-1])


static func _put(one: Array) -> void:
	one[0][one[1]] = one[3] if one[3] != "" and language == "en" else say(one[2]) if one[3] == "" else one[2]
