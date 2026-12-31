class_name ArtGuide
## Everything about one style or one 内功 on one page: how it is played, its rule, each move with what it does and how strong it is,
## the 变招 and what goes well with it. The page of the arts and the practice panel show the same.
## The advice is written by hand in data/usage.json, the numbers come from the data of the style.
##   "tier": 0 to 3   "ways": the picks, see Ways   "inner": the 内功 in use   "known": which 内功 the hero knows, null for all
##   "styles": the styles that a 内功 is compared with   "show": what performs a move, or an invalid Callable

const ADVICE: Array[Array] = [["play", "How to use it"], ["good", "Good for"], ["mind", "Watch out"]]
const WHENS: Dictionary[String, String] = {"plain": "强", "dash": "Dash → 强", "counter": "Perfect dash → 强"}

const GOLD: Color = Color("#8a5f12")  ## on paper

static var _usage: Dictionary = {}


static func usage(id: String) -> Dictionary:
	if _usage.is_empty():
		_usage = StyleData.told("res://data/usage.json")
	return _usage.get(id, {})


static func show_art(parent: Node, id: String, opts: Dictionary) -> void:
	if StyleData.inners().has(id):
		_inner(parent, id, opts)
	else:
		_style(parent, id, opts)


static func _advice(parent: Node, id: String) -> void:
	var card: VBoxContainer = Screen.slip(parent, 0.8)
	for one: Array in ADVICE:
		Screen.words(card, one[1], 16, 1.0, PaperTheme.SEAL)
		Screen.words(card, usage(id).get(one[0], ""), 18)


static func _heading(parent: Node, text: String) -> void:
	Screen.words(parent, text, 21, 1.0, PaperTheme.SEAL)


# --- A style

static func _style(parent: Node, id: String, opts: Dictionary) -> void:
	var style: Dictionary = StyleData.load_style(id)
	var tier: int = opts.get("tier", 0)
	Screen.words(parent, style["name"], 28)
	Screen.words(parent, style["about"], 18, 0.9)
	Screen.words(parent, "%s   ·   %s" % [StyleData.family(style["family"])["name"], ArtsPage.kinds_of(id)], 17, 0.8)
	_advice(parent, id)
	var rule: VBoxContainer = Screen.slip(parent, 0.8)
	Screen.words(rule, Words.say("Its own rule: %s") % style["sign"]["name"], 19, 1.0, PaperTheme.SEAL)
	Screen.words(rule, style["sign"]["about"], 18)
	_accord(rule, style, opts)
	_heading(parent, "Moves")
	Screen.words(parent, "The power tells how the moves compare: 100 is one ordinary blow.", 15, 0.65)
	var chain: Array = Kit.chain(style, tier)
	var basics: VBoxContainer = _button_card(parent, "攻", "Press again and again, or hold.")
	for move: String in chain:
		_move(basics, style, move, opts)
	_later(basics, style["arts"]["chain"], tier, func(one: Dictionary) -> bool: return one["moves"].size() > chain.size(), chain, style)
	for when: String in Kit.WHENS:
		var line: Array = Kit.strong(style, tier, when)
		var card: VBoxContainer = _button_card(parent, WHENS[when], Words.say("Ready every %d seconds. Hits shorten the wait.") % roundi(float(style["arts"]["strong"]["seconds"])) if when == "plain" else "Within a moment after a dash." if when == "dash" else "Dash just as the ring around an enemy closes, then press at once.")
		if line.size() > 1:
			Screen.words(card, "One press does all of these, one after the other:", 16, 0.7)
		for move: String in line:
			_move(card, style, move, opts)
		_later(card, style["arts"]["strong"]["moves"].filter(func(one: Dictionary) -> bool: return one["when"] == when), tier, func(one: Dictionary) -> bool: return true, line, style)
	var last: VBoxContainer = _button_card(parent, "绝", Words.say("The ultimate, ready every %d seconds. Hits shorten the wait.") % roundi(float(style["arts"]["ultimate"]["seconds"])))
	_move(last, style, Kit.ultimate(style, tier), opts)
	for one: Dictionary in style["arts"]["ultimate"]["moves"]:
		if int(one["tier"]) > tier:
			var name_of_it: String = style["moves"][one["move"]]["name"]
			Screen.words(last, "%s   %s" % [_from(one), name_of_it if name_of_it != style["moves"][Kit.ultimate(style, tier)]["name"] else Words.say("reaches further and hits harder")], 16, 0.55)
	if style.has("finisher"):
		_move(_button_card(parent, "When an enemy is 破: 攻", "Close by. It hits far harder than anything else."), style, style["finisher"], opts)
	_ways(parent, style, opts)


static func _button_card(parent: Node, button: String, how: String) -> VBoxContainer:
	var card: VBoxContainer = Screen.slip(parent, 0.75)
	var top: HBoxContainer = Screen.row(card, 10)
	Screen.plain(top, Words.say(button), 20, 1.0, PaperTheme.SEAL)
	Screen.words(top, how, 16, 0.75)
	return card


static func _from(one: Dictionary) -> String:
	return Words.say("From level %d:") % Mastery.GATES[int(one["tier"]) - 1]


## What later levels add to a button.
static func _later(card: Node, entries: Array, tier: int, more: Callable, now: Array, style: Dictionary) -> void:
	var known: Array = now.duplicate()
	for one: Dictionary in entries:
		if int(one["tier"]) <= tier or not more.call(one):
			continue
		var fresh: Array = one["moves"].filter(func(id: String) -> bool: return not known.has(id))
		var names: PackedStringArray = PackedStringArray((fresh if not fresh.is_empty() else one["moves"]).map(func(id: String) -> String: return style["moves"][id]["name"]))
		known.append_array(fresh)
		Screen.words(card, "%s   %s" % [_from(one), Words.say("adds %s") % Words.say(", ").join(names) if not now.is_empty() and not _same_names(fresh, now, style) else Words.say(", ").join(names) if now.is_empty() else Words.say("%s grows stronger") % Words.say(", ").join(names)], 16, 0.55)


static func _same_names(fresh: Array, now: Array, style: Dictionary) -> bool:
	return fresh.all(func(id: String) -> bool: return now.any(func(old: String) -> bool: return style["moves"][old]["name"] == style["moves"][id]["name"]))


static func _move(parent: Node, style: Dictionary, id: String, opts: Dictionary) -> void:
	var move: Dictionary = style["moves"][id]
	var line: HBoxContainer = Screen.row(parent, 10)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	var top: HBoxContainer = Screen.row(texts, 14)
	Screen.words(top, move["name"], 19)
	Screen.plain(top, power_of(style, move), 17, 0.85)
	if move.get("hint", "") != "":
		Screen.words(texts, move["hint"], 17, 0.9)
	Screen.words(texts, facts(move), 16, 0.7)
	var way: Dictionary = Ways.for_move(style, opts.get("ways", []), opts.get("tier", 0), id)
	if not way.is_empty():
		Screen.words(texts, "变招 %s: %s" % [way["name"], way["about"]] if Words.language == "zh" else "%s: %s" % [way["name"], way["about"]], 16, 1.0, GOLD)
	var show_it: Callable = opts.get("show", Callable())
	if show_it.is_valid():
		Screen.button(line, "Show", show_it.bind(id))


## "power 60 × 3"
static func power_of(style: Dictionary, move: Dictionary) -> String:
	var each: int = roundi(float(move["damage"]) * StyleData.might(style["id"]) * 100.0)
	var times: int = maxi((move["hitWindowsMs"] as Array).size(), 1)
	return Words.say("power %s") % (str(each) if times == 1 else "%d × %d" % [each, times])


## Where a move reaches and what else it does, in words.
static func facts(move: Dictionary) -> String:
	var found: PackedStringArray = [_reach(move["shape"])]
	var dash: float = float(move["dash"]["metres"])
	if dash >= 1.5:
		found.append(Words.say("carries you %s m forward") % _metres(dash))
	elif dash <= -0.4:
		found.append(Words.say("takes you %s m back") % _metres(-dash))
	for what: Array in [["through", "goes through them"], ["pull", "draws them in"], ["bleed", "leaves a bleeding wound"], ["steady", "small hits cannot stop you"], ["answer", "waits for a blow and answers it"]]:
		if move.has(what[0]) and not (move[what[0]] is bool and not move[what[0]]):
			found.append(Words.say(what[1]))
	if move.has("hold"):
		found.append(Words.say("holds them for %s s") % _metres(float(move["hold"]["ms"]) / 1000.0))
	if move.get("heavy", false) or (move.get("final", {}) as Dictionary).get("heavy", false):
		found.append(Words.say("heavy: breaks posture"))
	return Words.say(", ").join(found)


static func _reach(shape: Dictionary) -> String:
	var far: String = _metres(float(shape.get("length", shape.get("range", shape.get("radius", 0.0)))))
	match str(shape["type"]):
		"arc":
			var wide: float = float(shape["degrees"])
			return Words.say("in front, %s m" if wide <= 130.0 else "wide in front, %s m" if wide <= 200.0 else "almost all around, %s m") % far
		"capsule":
			return Words.say("straight ahead, %s m") % far
		"line":
			return Words.say("through a whole row, %s m") % far
		"circle":
			var ahead: float = float(shape.get("ahead", 0.0))
			return Words.say("all around you, %s m") % far if ahead < 0.5 else Words.say("a circle of %s m in front of you") % far
		"throw":
			var many: int = int(shape.get("count", 1))
			var said: String = Words.say("flies %s m") % far if many == 1 else Words.say("%d at once, fly %s m") % [many, far]
			return said + Words.say(", ") + Words.say("and comes back") if shape.get("returns", false) else said
	return Words.say("rushes %s m through everybody") % far


static func _metres(much: float) -> String:
	return str(snappedf(much, 0.1)).trim_suffix(".0")


static func _accord(parent: Node, style: Dictionary, opts: Dictionary) -> void:
	var pair: Dictionary = style["accord"]
	if opts.get("known") != null and not opts["known"].has(pair["inner"]):
		Screen.words(parent, Words.say("相合 with %s") % "?", 17, 0.6)
		Screen.words(parent, "One 内功 suits this style best. You have not met it yet.", 16, 0.6)
		return
	var on: bool = opts.get("inner", "") == pair["inner"]
	Screen.words(parent, "%s   %s" % [Words.say("相合 with %s") % StyleData.inner(pair["inner"])["name"], pair["name"]], 18, 1.0, GOLD if on else PaperTheme.INK)
	Screen.words(parent, pair["about"], 17, 0.9)
	Screen.words(parent, "It works while both are in use and both have reached 登堂入室 (level 4).", 15, 0.65)


static func _ways(parent: Node, style: Dictionary, opts: Dictionary) -> void:
	var tier: int = opts.get("tier", 0)
	var picks: Array = opts.get("ways", [])
	if Ways.pair(style, 0).is_empty():
		return
	_heading(parent, "变招: one of two at each 突破")
	for place: int in 3:
		var both: Array = Ways.pair(style, place)
		if both.is_empty():
			continue
		var card: VBoxContainer = Screen.slip(parent, 0.75)
		Screen.words(card, Words.say("At level %d") % Mastery.GATES[place], 16, 0.7)
		for i: int in both.size():
			_way(card, both[i], tier > place and place < picks.size() and int(picks[place]) == i, tier > place)


static func _way(card: Node, way: Dictionary, mine: bool, open: bool) -> void:
	Screen.words(card, "%s%s: %s" % ["✓ " if mine else "", way["name"], way["about"]], 17, 1.0 if mine else 0.8 if open else 0.6, GOLD if mine else PaperTheme.INK)


# --- A 内功

static func _inner(parent: Node, id: String, opts: Dictionary) -> void:
	var inner: Dictionary = StyleData.inner(id)
	var tier: int = opts.get("tier", 0)
	Screen.words(parent, inner["name"], 28, 1.0, ArtsPage.ink_of(id))
	Screen.words(parent, inner["about"], 18, 0.9)
	_advice(parent, id)
	_heading(parent, "What it does")
	var steps: VBoxContainer = Screen.slip(parent, 0.75)
	for i: int in inner["milestones"].size():
		var there: bool = i <= tier
		Screen.words(steps, "%s   %s" % [Words.say(Build.TIERS[i]) if i == 0 else Words.say("At level %d") % Mastery.GATES[i - 1], inner["milestones"][i]], 18, 1.0 if there else 0.55)
	Screen.words(parent, "Every level in between makes the effect 2% stronger.", 15, 0.65)
	var stays: VBoxContainer = Screen.slip(parent, 0.75)
	Screen.words(stays, "What stays when you use another 内功", 16, 1.0, PaperTheme.SEAL)
	Screen.words(stays, "%s   %s" % [inner["passiveText"], Words.say("(a third for each 突破)")], 18)
	_heading(parent, Words.say("变招 at level %d") % Mastery.GATES[Ways.INNER_TIER - 1])
	var both: VBoxContainer = Screen.slip(parent, 0.75)
	for i: int in inner["ways"].size():
		_way(both, inner["ways"][i], tier >= Ways.INNER_TIER and int(opts.get("way", Ways.NONE)) == i, tier >= Ways.INNER_TIER)
	var with: Array = opts.get("styles", []).filter(func(one: String) -> bool: return StyleData.load_style(one)["accord"]["inner"] == id)
	_heading(parent, "Suits these styles best (相合)")
	if with.is_empty():
		Screen.words(parent, "None of the styles here. It works with all of them all the same.", 17, 0.7)
	for one: String in with:
		var card: VBoxContainer = Screen.slip(parent, 0.75)
		var pair: Dictionary = StyleData.load_style(one)["accord"]
		Screen.words(card, "%s   %s" % [StyleData.load_style(one)["name"], pair["name"]], 18)
		Screen.words(card, pair["about"], 17, 0.85)
