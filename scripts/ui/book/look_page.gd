class_name LookPage
extends RefCounted
## Choosing how a hero looks, on a screen of its own: for a new hero with a name at the end, and later in the
## book. The hero stands beside the choices and changes at once.

signal wants_away
signal is_done  ## the look is chosen; `school` is only set for a new hero who skips the prologue

const STEPS: Dictionary[String, String] = {"body": "身 Body", "face": "容 Face", "clothes": "衣 Clothes", "name": "名 Name"}
const CHOICES: Dictionary[String, Array] = {"body": [["gender", "Gender"], ["skin", "Skin"]], "face": [["face", "Face"], ["eyes", "Eyes"], ["eye_colour", "Eye colour"], ["hair", "Hair"], ["hair_colour", "Hair colour"], ["beard", "Beard"]], "clothes": [["outfit", "Clothes"], ["dye", "Colour"]]}
const INKS: Dictionary[String, String] = {"skin": "ink", "hair_colour": "ink", "eye_colour": "ink", "dye": "cloth"}

var look: Dictionary = Appearance.usual(0)
var name: String = ""
var school: String = ""
var step: String = "body"
var _skips: bool = false  ## chooses a school at once, without the prologue
var fresh: bool = true  ## a new hero, who still needs a name
var shown: Dictionary = {}  ## the equipment of a hero who has some
var _screen: Screen
var _stand: HeroStand


func _init(screen: Screen) -> void:
	_screen = screen


func steps() -> Dictionary[String, String]:
	var all: Dictionary[String, String] = STEPS.duplicate()
	if not fresh:
		all.erase("name")
	return all


func open(which: String = step) -> void:
	step = which
	_screen.full = true
	_screen.clear()
	_screen.tab_bar(steps(), step, open, wants_away.emit)
	var both: HBoxContainer = _screen.columns()
	_stand = HeroStand.new()
	_stand.size_flags_stretch_ratio = 0.8
	both.add_child(_stand)
	_stand.near = step == "face"
	_stand._close = 1.0 if _stand.near else 0.0
	_dress()
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	both.add_child(right)
	var list: VBoxContainer = Screen.column(right, 1.0, 12)
	for one: Array in CHOICES.get(step, []):
		_choice(list, one[0], one[1])
	if step == "body":
		Screen.words(list, "Gender proposes a face, hair and clothes. You can still pick anything.", 17, 0.75)
	elif step == "clothes" and not fresh:
		_own_clothes(list)
	elif step == "name":
		_name_and_school(list)
	_foot(right)


func turn(by: int) -> void:
	open(steps().keys()[posmod(steps().keys().find(step) + by, steps().size())])


func _dress() -> void:
	_stand.dress(look, shown, Ally.TINTS[0])


func _choice(list: Node, what: String, title: String) -> void:
	Screen.words(list, title, 20)
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	list.add_child(flow)
	var all: Array = Appearance.choices(look, what)
	for i: int in all.size():
		var text: String = (str(all[i]["name"])) if all[i].has("name") else str(all[i]["english"])
		var one: Button = Screen.option(flow, text, func() -> void:
			look = Appearance.of_gender(look, i) if what == "gender" else look.merged({what: i}, true)
			open(), int(look[what]) == i)
		one.custom_minimum_size = Vector2(96, 52)
		if INKS.has(what):
			var dot: Swatch = Swatch.new()
			dot.ink = Color(str(all[i][INKS[what]]))
			dot.position = Vector2(12, 14)
			one.add_child(dot)
			one.text = "      " + Words.say(text)


func _own_clothes(list: Node) -> void:
	Screen.words(list, "Over a robe that you wear", 20)
	var both: HBoxContainer = Screen.row(list, 8)
	for own: bool in [false, true]:
		Screen.option(both, "Show my own clothes" if own else "Show the robe I wear", func() -> void:
			look = look.merged({"own": own}, true)
			open(), look["own"] == own).custom_minimum_size.y = 52
	Screen.words(list, "Only the look changes. The robe works either way.", 17, 0.75)


func _name_and_school(list: Node) -> void:
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "Name"
	field.text = name
	field.max_length = 14
	WebApp.lets_type(field, "Name")
	field.custom_minimum_size = Vector2(280, 48)
	field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	field.text_changed.connect(func(text: String) -> void: name = text)
	list.add_child(field)
	if not _skips:
		Screen.words(list, "You grew up in Creekside, a village by the water. Today is the Spring Trial, and the masters of five sects have come to look for pupils.", 21)
		Screen.words(list, "The prologue teaches everything that a hero needs. It takes about half an hour, and at its end you choose your sect.", 17, 0.8)
		Screen.main_button(list, "Begin the story", is_done.emit).custom_minimum_size = Vector2(280, 60)
		Screen.words(list, "For whoever has played it before:", 17, 0.7)
		Screen.button(list, "Skip the prologue: start with chapter 1", func() -> void:
			_skips = true
			open())
		return
	Screen.words(list, "拜师: choose your sect. It teaches you its 内功 and its weapon. There is only one in a life; other styles find you on the road.", 17, 0.85)
	sects(list, func(id: String) -> void:
		school = id
		is_done.emit())


## The five sects, each with a button to join it. `picked` hears which.
static func sects(list: Node, picked: Callable) -> void:
	for id: String in StyleData.schools():
		var about: Dictionary = StyleData.schools()[id]
		var line: HBoxContainer = Screen.row(Screen.slip(list))
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 1)
		line.add_child(text)
		Screen.words(text, str(about["name"]), 22, 1.0, Color(str(about["ink"])))
		Screen.words(text, about["about"], 17)
		Screen.words(text, "%s   ·   %s" % [Screen.art_name(about["inner"]), "   ·   ".join(PackedStringArray(about["styles"].map(Screen.art_name)))], 16, 0.75)
		Screen.main_button(line, "Join", picked.bind(id))


func _foot(right: Node) -> void:
	var foot: HBoxContainer = Screen.row(right, 10)
	Screen.button(foot, "Back", func() -> void:
		if step == "body":
			wants_away.emit()
		else:
			turn(-1))
	Screen.button(foot, "Surprise me", func() -> void:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		look = Appearance.by_chance(rng).merged({"own": look["own"]}, true)
		open())
	Screen.space(foot)
	if step != steps().keys()[-1]:
		var next: Button = Screen.main_button(foot, "Next", turn.bind(1)) if fresh else Screen.button(foot, "Next", turn.bind(1))
		next.custom_minimum_size.x = 120
	if not fresh:
		Screen.main_button(foot, "Keep this look", is_done.emit)
