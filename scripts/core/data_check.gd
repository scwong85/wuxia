class_name DataCheck
## Finds mistakes in data files and names the file and the field, such as
## "data/styles/tingyu.json: moves.tingyu.3.cancelFromMs is missing".

const NUMBERS: PackedStringArray = ["clipFromMs", "clipSpeed", "lengthMs", "dodgeFromMs", "cancelFromMs", "damage", "posture", "qi", "knockback"]
const SHAPES: Dictionary[String, PackedStringArray] = {
	"arc": ["radius", "degrees"], "capsule": ["length", "radius"], "circle": ["radius"], "line": ["length", "width"],
	"throw": ["count", "spread", "range", "speed", "radius"],
	"spirits": ["count", "range", "speed", "radius"],
}
const POINTS: PackedStringArray = ["weapon", "hand.R", "hand.L", "foot.R", "foot.L"]


## `clips` are the animations that exist; leave it empty to skip that check.
static func style(file: String, data: Dictionary, clips: PackedStringArray = []) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for field: String in ["id", "name", "family", "stance"]:
		if not data.get(field) is String:
			say.call(field, "must be a text")
	if not data.get("might", 1.0) is float or data.get("might", 1.0) < 0.6 or data.get("might", 1.0) > 1.6:
		say.call("might", "must be from 0.6 to 1.6: beyond that the style itself needs work")
	if not data.get("moves") is Dictionary:
		say.call("moves", "is missing")
		return found
	var moves: Dictionary = data["moves"]
	for field: String in ["chain"]:
		if not data.get(field) is Array:
			say.call(field, "must be a list")
			continue
		for id: Variant in data[field]:
			if not moves.has(id):
				say.call(field, "names %s, which is not in moves" % id)
	for field: String in ["counter", "finisher"]:
		if data.has(field) and not moves.has(data[field]):
			say.call(field, "names %s, which is not in moves" % data[field])
	_arts(_object(data.get("arts")), moves, say)
	_ways(data.get("ways", []), str(data.get("id")), moves, say)
	if data.has("arts"):
		_sign(data, say)
		_paint(_object(data.get("paint")), _object(data.get("brush")), say)
	for id: String in moves:
		if moves[id] is Dictionary:
			_move("moves.%s." % id, moves[id], clips, say)
		else:
			say.call("moves.%s" % id, "must be an object")
	return found


## data/films.json, see FilmPanel: every picture is there, and every moment lies inside the film.
static func films(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for id: String in data:
		var film: Dictionary = _object(data[id])
		var long: float = float(film.get("seconds", 0.0))
		if long <= 0.0 or not ResourceLoader.exists("res://assets/music/%s.ogg" % film.get("track")):
			say.call(id, "needs seconds and a track")
		var last: float = 0.0
		for shot: Dictionary in film.get("shots", []):
			if float(shot["from"]) > last + 0.001 or float(shot["to"]) <= float(shot["from"]):
				say.call(id, "shows nothing before second %s" % shot["from"])
			last = float(shot["to"])
			for layer: Dictionary in shot["layers"]:
				if not ResourceLoader.exists("res://assets/film/%s.webp" % layer.get("art")):
					say.call(id, "names a picture that does not exist: %s" % layer.get("art"))
				if layer.has("reveal") and not FilmPanel.WAYS.has(layer["reveal"][2]):
					say.call(id, "does not know how %s appears" % layer["art"])
				for one: Array in layer.get("at", []):
					if one.size() != 4:
						say.call(id, "%s needs time, x, y and scale" % layer["art"])
		if last < long:
			say.call(id, "ends too early")
		for language: String in Words.LANGUAGES:
			var said: float = 0.0
			for line: Dictionary in _object(film.get("lines")).get(language, [{}]):
				_texts("%s.lines.%s" % [id, language], line, ["text"], say)
				if float(line.get("from", -1.0)) < said or float(line.get("to", 0.0)) <= float(line.get("from", 0.0)) or float(line["to"]) > long:
					say.call("%s.lines.%s" % [id, language], "is said at the wrong time")
				said = float(line.get("to", 0.0))
	return found


## "sign" is the small rule of the style, "accord" the 内功 that it goes with best, see scripts/signatures.
static func _sign(data: Dictionary, say: Callable) -> void:
	var own: Dictionary = _object(data.get("sign"))
	if not Signatures.FILES.has(str(own.get("rule"))):
		say.call("sign.rule", "must be one of %s" % ", ".join(Signatures.FILES.keys()))
	var deed: Dictionary = _object(own.get("deed"))
	if not str(deed.get("text")).contains("%d") or not deed.get("needs") is Array or deed["needs"].size() != 3:
		say.call("sign.deed", "needs a text with %d and three numbers")
	var pair: Dictionary = _object(data.get("accord"))
	if not pair.get("inner") is String:
		say.call("accord.inner", "must name a 内功")
	for part: Dictionary in [own, pair]:
		for field: String in ["name", "english", "about"]:
			if not part.get(field) is String:
				say.call("sign and accord." + field, "must be a text")


## "paint": what falls when the style strikes, the trace it leaves on the ground, and perhaps one colour of its own.
static func _paint(paint: Dictionary, brush: Dictionary, say: Callable) -> void:
	_known("paint.", paint, ["falls", "trace", "touch", "hit", "quiet", "cloud", "second", "full", "creature"], say)
	if paint.has("creature") and not Creatures.KINDS.has(str(paint["creature"])):
		say.call("paint.creature", "must be one of %s" % ", ".join(Creatures.KINDS.keys()))
	for step: String in ["second", "full"]:
		if paint.has(step):
			_picture("paint.%s." % step, _object(paint[step]), say)
	_known("brush.", brush, ["split", "wash", "bump", "form", "edge", "late", "echo"], say)
	if str(paint.get("falls", "")) != "" and not InkRain.KINDS.has(str(paint["falls"])):
		say.call("paint.falls", "must be one of %s" % ", ".join(InkRain.KINDS.keys()))
	if str(paint.get("trace", "")) != "" and not InkMarks.Mark.has(str(paint["trace"]).to_upper()):
		say.call("paint.trace", "must be one of %s" % ", ".join(InkMarks.Mark.keys()))
	if not str(paint.get("hit", "")) in ["", "cut", "thread", "mark"]:
		say.call("paint.hit", "must be cut, thread or mark")
	if not RibbonPath.FORMS.has(str(brush.get("form", ""))):
		say.call("brush.form", "must be one of %s" % ", ".join(RibbonPath.FORMS))


## A recipe for StylePicture.
static func _picture(here: String, recipe: Dictionary, say: Callable) -> void:
	_known(here, recipe, StylePicture.FIELDS, say)
	if not StylePicture.PLACES.has(str(recipe.get("as"))):
		say.call(here + "as", "must be one of %s" % ", ".join(StylePicture.PLACES))
	if recipe.has("stand") and not (InkStands.PICTURES.has(str(recipe["stand"])) and InkStands.WAYS.has(str(recipe.get("how")))):
		say.call(here + "stand", "must be one of %s, and how one of %s" % [", ".join(InkStands.PICTURES), ", ".join(InkStands.WAYS)])
	if recipe.has("mark") and not InkMarks.Mark.has(str(recipe["mark"]).to_upper()):
		say.call(here + "mark", "must be one of %s" % ", ".join(InkMarks.Mark.keys()))
	if recipe.has("falls") and not InkRain.KINDS.has(str(recipe["falls"])):
		say.call(here + "falls", "must be one of %s" % ", ".join(InkRain.KINDS.keys()))
	if recipe.has("line") and not InkLines.KINDS.has(str(recipe["line"])):
		say.call(here + "line", "must be one of %s" % ", ".join(InkLines.KINDS.keys()))
	for field: String in ["size", "count", "wide", "few", "high", "life", "far"]:
		if recipe.has(field) and not (recipe[field] is float or recipe[field] is int):
			say.call(here + field, "must be a number")


## "ways": three pairs of 变招, see scripts/rules/ways.gd.
static func _ways(all: Variant, id: String, moves: Dictionary, say: Callable) -> void:
	if not all is Array or not all.size() in [0, 3]:
		say.call("ways", "must be three pairs")
		return
	for place: int in all.size():
		if not all[place] is Array or all[place].size() != 2:
			say.call("ways[%d]" % place, "must be a pair")
			continue
		for way: Dictionary in all[place]:
			var here: String = "ways[%d].%s." % [place, way.get("name", "?")]
			for field: String in ["name", "english", "about"]:
				if not way.get(field) is String:
					say.call(here + field, "must be a text")
			if not Ways.PARTS.has(str(way.get("part"))):
				say.call(here + "part", "must be one of %s" % ", ".join(Ways.PARTS))
			for key: String in way:
				if not key in ["name", "english", "about", "part", "show"] and not Ways.EFFECTS.has(key):
					say.call(here + key, "is not something that a way can do")
			for move: Variant in way.get("moves", []):
				if not moves.has("%s.%s" % [id, move]):
					say.call(here + "moves", "names %s, which is not in moves" % move)
			_change(here, way, say)
			if way.has("show"):
				_picture(here + "show.", _object(way["show"]), say)


## The numbers of a change to a style, in a 变招 or an epiphany.
static func _change(here: String, way: Dictionary, say: Callable) -> void:
	if way.has("again"):
		_numbers(here + "again.", _object(way["again"]), ["count", "share"], say)
	if way.has("splash"):
		_numbers(here + "splash.", _object(way["splash"]), ["radius", "share"], say)
	if way.has("linger"):
		_numbers(here + "linger.", _object(way["linger"]), ["seconds", "every", "radius", "share"], say)


static func epiphanies(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for id: String in data:
		var one: Dictionary = _object(data[id])
		for field: String in ["name", "english", "about"]:
			if not one.get(field) is String:
				say.call("%s.%s" % [id, field], "must be a text")
		var part: String = str(one.get("part"))
		if not part in Ways.PARTS and not part in Epiphanies.MOMENTS and part != Epiphanies.ANY:
			say.call(id + ".part", "must be a part of a style, a moment or any")
		for key: String in one:
			if not Epiphanies.OWN.has(key) and not Ways.EFFECTS.has(key):
				say.call("%s.%s" % [id, key], "is not something that an epiphany can do")
		if one.has("needs") and not data.has(one["needs"]):
			say.call(id + ".needs", "names %s, which does not exist" % one["needs"])
		if Epiphanies.MOMENTS.has(part):
			_numbers(id + ".strike.", _object(one.get("strike")), ["radius", "share"], say)
		_change(id + ".", one, say)
	return found


## "arts": what the six buttons do, see scripts/rules/kit.gd.
static func _arts(arts: Dictionary, moves: Dictionary, say: Callable) -> void:
	if arts.is_empty():
		return
	var all: Array = []
	for one: Variant in arts.get("chain", []):
		_numbers("arts.chain.", _object(one), ["tier"], say)
		all.append_array(_object(one).get("moves", []))
	for button: String in _object(arts.get("more")):
		all.append_array(arts["more"][button])
	for button: String in ["strong", "ultimate"]:
		var art: Dictionary = _object(arts.get(button))
		_numbers("arts.%s." % button, art, ["seconds"], say)
		for one: Variant in art.get("moves", []):
			_numbers("arts.%s.moves." % button, _object(one), ["tier"], say)
			if button == "strong" and not Kit.WHENS.has(str(_object(one).get("when"))):
				say.call("arts.strong.moves.when", "must be one of %s" % ", ".join(Kit.WHENS))
			all.append_array(_object(one).get("moves", []) if button == "strong" else [_object(one).get("move", "")])
		if not art.get("moves", []).any(func(one: Variant) -> bool: return _object(one).get("tier") == 0.0):
			say.call("arts.%s.moves" % button, "needs one from tier 0 on")
	for id: Variant in all:
		if not moves.has(id):
			say.call("arts", "names %s, which is not in moves" % id)


const RANKS: PackedStringArray = ["fodder", "elite", "boss"]


static func foes(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for id: String in data:
		var one: Dictionary = _object(data[id])
		for field: String in ["name", "english", "body", "style"]:
			if not one.get(field) is String:
				say.call("%s.%s" % [id, field], "must be a text")
		_numbers(id + ".", one, ["health", "posture", "speed", "xp"], say)
		if not RANKS.has(str(one.get("rank"))):
			say.call(id + ".rank", "must be one of %s" % ", ".join(RANKS))
		for part: Dictionary in [one] + one.get("phases", []):
			if part.has("ward") and not part["ward"] in ["", "armour", "breath"]:
				say.call(id + ".ward", "must be armour or breath")
		if not _is_span(one.get("keep")):
			say.call(id + ".keep", "must be [near, far]")
		if not one.get("attacks") is Array or one["attacks"].is_empty():
			say.call(id + ".attacks", "needs at least one")
			continue
		for i: int in one["attacks"].size():
			var attack: Dictionary = _object(one["attacks"][i])
			var here: String = "%s.attacks[%d]." % [id, i]
			_numbers(here, attack, ["weight"], say)
			for span: String in ["reach", "rest"]:
				if not _is_span(attack.get(span)):
					say.call(here + span, "must be [from, to]")
			for move: Variant in attack.get("moves", []):
				if StyleData.find_move(str(move)).is_empty():
					say.call(here + "moves", "names %s, which does not exist" % move)
		for part: String in ["rally", "mends", "venom"]:
			for move: Variant in _object(one.get(part)).get("moves", [_object(one[part]).get("move")] if one.has(part) else []):
				if StyleData.find_move(str(move)).is_empty():
					say.call("%s.%s" % [id, part], "names %s, which does not exist" % move)
		if one.has("crashes") and StyleData.find_move(str(one["crashes"])).is_empty():
			say.call(id + ".crashes", "names %s, which does not exist" % one["crashes"])
		for supply: Variant in _object(one.get("drops")):
			if not _is_supply(supply):
				say.call(id + ".drops", "names %s, which does not exist" % supply)
	return found


const SOLIDS: PackedStringArray = ["house", "wall", "deck", "bridge", "tower", "rock", "pine", "boat", "stump", "well", "willow", "terrace", "arch", "stele", "shelf", "table", "rack", "tent", "mound", "panel", "column", "canopy", "ice", "tallies", "hill", "hedge", "bricks", "kiln", "knoll", "level", "stakes", "sacks", "cage"]


static func read_zones() -> Dictionary:
	return StyleData.read("res://data/zones.json")


## The parts of a zone, see Zone. What it makes of them is looked at in tests/unit/test_zone.gd.
static func zones(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	var pieces: Dictionary = _object(data.get("pieces"))
	for id: String in _object(data.get("traits")):
		_texts("traits." + id, _object(data["traits"][id]), ["name", "english", "seal"], say)
	for id: String in pieces:
		var one: Dictionary = _object(pieces[id])
		_texts("pieces." + id, one, ["name", "english"], say)
		_numbers("pieces.%s." % id, one, ["reach"], say)
		found.append_array(place("%s: pieces.%s" % [file, id], one))
		_roaming("pieces.%s.bands" % id, one.get("bands", []), true, say)
		if one.has("act") and (not ACTS.has(_object(one["act"]).get("kind")) or not _is_spot(_object(one["act"]).get("at"))):
			say.call("pieces.%s.act" % id, "needs a place and one of %s" % ", ".join(ACTS))
		for blessing: Variant in [_object(one.get("act")).get("blessing")] + _object(one.get("act")).get("any", []):
			if blessing != null and not _object(data.get("blessings")).has(blessing):
				say.call("pieces.%s.act" % id, "does not know the blessing %s" % blessing)
		for line: Variant in one.get("lines", []):
			if not _object(line).get("text") is String or not _object(line).get("when") in ["near", "fight", "beaten", "escaped", "used", "sprung"]:
				say.call("pieces.%s.lines" % id, "need a text and one of near, fight, beaten, escaped")
	for id: String in _object(data.get("zones")):
		var one: Dictionary = _object(data["zones"][id])
		for field: String in ["half", "start"]:
			if not _is_spot(one.get(field)):
				say.call("zones.%s.%s" % [id, field], "must be two numbers")
		for kind: Variant in one.get("pool", []) + one.get("always", []) + (one.get("fixed", []) + one.get("scatter", [])).map(func(there: Variant) -> Variant: return _object(there).get("piece")):
			if not pieces.has(kind):
				say.call("zones.%s" % id, "does not know the piece %s" % kind)
		if one.has("stone") and not _is_supply(one["stone"]):
			say.call("zones.%s.stone" % id, "names a stone that does not exist")
		if int(one.get("filled", 0)) > mini(one.get("pool", []).size() + one.get("always", []).size(), one.get("open", []).size()):
			say.call("zones.%s.filled" % id, "is more than there are spots or pieces")
		for list: String in ["usual", "strong"]:
			_roaming("zones.%s.groups.%s" % [id, list], _object(one.get("groups")).get(list, []), false, say)
	return found


static func _roaming(where: String, bands: Array, stands: bool, say: Callable) -> void:
	for band: Variant in bands:
		if _object(_object(band).get("foes")).is_empty() or stands and not _is_spot(band.get("at")):
			say.call(where, "need foes and a place")
		for kind: String in _object(_object(band).get("foes")):
			if not StyleData.enemies().has(kind):
				say.call(where, "do not know the enemy %s" % kind)


static func place(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for kind: String in ["solids", "water", "floors", "props", "plants"]:
		var list: Array = data.get(kind, [])
		for i: int in list.size():
			var one: Dictionary = _object(list[i])
			var here: String = "%s[%d]." % [kind, i]
			if one.has("spots"):
				continue
			for pair: String in (["at"] if kind == "props" else ["at", "size"]):
				if not one.get(pair) is Array or one[pair].size() != 2 or not one[pair].all(func(part: Variant) -> bool: return part is float):
					say.call(here + pair, "must be two numbers")
			if kind == "solids":
				_numbers(here, one, ["top"], say)
				if not SOLIDS.has(str(one.get("kind"))):
					say.call(here + "kind", "must be one of %s" % ", ".join(SOLIDS))
				if one.get("kind") in ["house", "canopy"]:
					_numbers(here, one, ["ridge"], say)
			elif kind in ["props", "plants"] and not Place.PROPS.has(str(one.get("kind"))):
				say.call(here + "kind", "must be one of %s" % ", ".join(Place.PROPS))
	return found


const ACTS: PackedStringArray = ["chest", "rescue", "blessing", "wager", "shop", "plead", "read"]
const SPREADS: PackedStringArray = ["flame", "frost", "earth", "wind", "void", "plain"]  ## the last is for the wandering 内功: ink as it is


static func inners(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for id: String in data:
		var one: Dictionary = _object(data[id])
		for field: String in ["name", "about", "ink", "school", "passiveText"]:
			if not one.get(field) is String:
				say.call("%s.%s" % [id, field], "must be a text")
		if not SPREADS.has(str(one.get("spread"))):
			say.call(id + ".spread", "must be one of %s" % ", ".join(SPREADS))
		if not InnerArt.RULES.has(str(one.get("rule"))):
			say.call(id + ".rule", "must be one of %s" % ", ".join(InnerArt.RULES.keys()))
		if not one.get("tiers") is Array or one["tiers"].size() != 4:
			say.call(id + ".tiers", "needs four entries")
		if not one.get("milestones") is Array or one["milestones"].size() != 4:
			say.call(id + ".milestones", "needs four lines")
		if not one.get("ways") is Array or one["ways"].size() != 2:
			say.call(id + ".ways", "needs two entries")
		else:
			for way: Variant in one["ways"]:
				for field: String in ["name", "english", "about"]:
					if not _object(way).get(field) is String:
						say.call("%s.ways.%s" % [id, field], "must be a text")
				_numbers(id + ".ways.factors.", _object(_object(way).get("factors")), PackedStringArray(_object(_object(way).get("factors")).keys()), say)
		if one.get("school") == "":  # nobody teaches it, so it has to say how its 突破 is reached
			var deed: Dictionary = _object(one.get("deed"))
			if not str(deed.get("text")).contains("%d") or not deed.get("needs") is Array or deed["needs"].size() != 3:
				say.call(id + ".deed", "needs a text with %d and three numbers")
		for move: String in _object(one.get("moves")):
			var here: String = "%s.moves.%s." % [id, move]
			_numbers(here, one["moves"][move], ["damage", "posture", "knockback"], say)
			var shape: Dictionary = _object(one["moves"][move].get("shape"))
			if not SHAPES.has(str(shape.get("type"))):
				say.call(here + "shape.type", "must be one of %s" % ", ".join(SHAPES.keys()))
	return found


static func attributes(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for id: String in data:
		var one: Dictionary = _object(data[id])
		for field: String in ["name", "english", "about"]:
			if not one.get(field) is String:
				say.call("%s.%s" % [id, field], "must be a text")
		var gives: Dictionary = _object(one.get("gives"))
		if gives.is_empty():
			say.call(id + ".gives", "is missing")
		_numbers(id + ".gives.", gives, PackedStringArray(gives.keys()), say)
		var feats: Array = one.get("feats", [])
		if feats.size() != Attributes.FEATS_AT.size():
			say.call(id + ".feats", "needs three entries")
		for feat: Dictionary in feats:
			if not FeatArt.ALL.has(str(feat.get("id"))):
				say.call(id + ".feats", "names %s, which nothing does" % feat.get("id"))
	return found


## All that a move may say, so that a misspelt word does not go unnoticed; what stands inside some of them; and who holds.
const MOVE: PackedStringArray = ["name", "clip", "shape", "hitWindowsMs", "strokes", "dash", "hint", "heavy", "unparryable", "finisher", "steady", "through", "tall", "final", "rain", "glyph",
	"safeMs", "answer", "wait", "trackMs", "turnMs", "hitStopMs", "shock", "pull", "bleed", "hold", "heldBonus", "airBonus"]
const HOLDS: PackedStringArray = ["frost", "thread", "point", "air"]  ## as in Power.Hold
const INSIDE: Dictionary[String, PackedStringArray] = {
	"final": ["damage", "posture", "knockback", "heavy", "pull", "heldBonus"],
	"rain": ["tier", "radius", "count", "each"],
	"answer": ["ms", "move"],
	"hold": ["by", "ms"],
	"dash": ["metres", "fromMs", "toMs"],
}


static func _move(at: String, move: Dictionary, clips: PackedStringArray, say: Callable) -> void:
	var before: int = 0
	for field: String in NUMBERS:
		if not move.has(field):
			say.call(at + field, "is missing")
			before += 1
		elif not move[field] is float or move[field] < 0.0:
			say.call(at + field, "must be a number of 0 or more")
			before += 1
	for field: String in move:
		if not MOVE.has(field) and not NUMBERS.has(field):
			say.call(at + field, "is not something that a move can say")
	for field: String in INSIDE:
		_known(at + field + ".", _object(move.get(field)), INSIDE[field], say)
	if move.has("hold"):
		_numbers(at + "hold.", _object(move["hold"]), ["ms"], say)
		if not HOLDS.has(str(_object(move["hold"]).get("by"))):
			say.call(at + "hold.by", "must be one of %s" % ", ".join(HOLDS))
	if not move.get("name") is String:
		say.call(at + "name", "must be a text")
	if not clips.is_empty() and not clips.has(str(move.get("clip"))):
		say.call(at + "clip", "names %s, which is not an animation" % move.get("clip"))
	var shape: Dictionary = _object(move.get("shape"))
	var kind: String = str(shape.get("type"))
	if not SHAPES.has(kind):
		say.call(at + "shape.type", "must be one of %s" % ", ".join(SHAPES.keys()))
	else:
		_numbers(at + "shape.", shape, SHAPES[kind], say)
	_numbers(at + "dash.", _object(move.get("dash")), ["metres", "fromMs", "toMs"], say)
	var last: float = 0.0
	if not move.get("hitWindowsMs") is Array or move["hitWindowsMs"].is_empty():
		say.call(at + "hitWindowsMs", "needs at least one [from, to]")
	else:
		for i: int in move["hitWindowsMs"].size():
			var window: Variant = move["hitWindowsMs"][i]
			if not _is_span(window) or window[0] < last:
				say.call(at + "hitWindowsMs[%d]" % i, "must be [from, to], after the one before it")
				before += 1
				break
			last = window[1]
	if not move.get("strokes") is Array:
		say.call(at + "strokes", "must be a list")
	else:
		for i: int in move["strokes"].size():
			var stroke: Dictionary = _object(move["strokes"][i])
			var here: String = at + "strokes[%d]." % i
			_numbers(here, stroke, ["width", "life"], say)
			if not _is_span(stroke.get("ms")):
				say.call(here + "ms", "must be [from, to]")
			if not ["cut", "thrust"].has(stroke.get("kind")):
				say.call(here + "kind", "must be cut or thrust")
			if not POINTS.has(str(stroke.get("from"))):
				say.call(here + "from", "must be one of %s" % ", ".join(POINTS))
			_known(here, stroke, ["ms", "kind", "from", "width", "life", "reach", "path", "size", "out", "high", "turn", "form"], say)
			if stroke.has("path"):
				_numbers(here, stroke, ["size"], say)
				if not BrushPath.known(str(stroke["path"])):
					say.call(here + "path", "must be one of %s" % ", ".join(BrushPath.NAMES))
			if not RibbonPath.FORMS.has(str(stroke.get("form", ""))):
				say.call(here + "form", "must be one of %s" % ", ".join(RibbonPath.FORMS))
	if before == 0:
		if move["dodgeFromMs"] > move["cancelFromMs"] or move["cancelFromMs"] > move["lengthMs"]:
			say.call(at + "cancelFromMs", "must lie between dodgeFromMs and lengthMs")
		if last > move["cancelFromMs"] and not move.has("answer"):  # waiting may end early
			say.call(at + "cancelFromMs", "comes before the last hit window ends")


static func _known(at: String, data: Dictionary, fields: PackedStringArray, say: Callable) -> void:
	for field: Variant in data:
		if not fields.has(str(field)):
			say.call(at + str(field), "is not known here")


static func _is_span(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value[0] is float and value[1] is float and value[0] < value[1] and value[0] >= 0.0


static func _object(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _numbers(at: String, data: Dictionary, fields: PackedStringArray, say: Callable) -> void:
	for field: String in fields:
		if not data.get(field) is float:
			say.call(at + field, "must be a number")


## Areas with ways back, people who can be spoken to, and tasks that can come to an end.
static func world(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	var areas: Dictionary = _object(data.get("areas"))
	var people: Dictionary = _object(data.get("people"))
	var tasks: Dictionary = _object(data.get("tasks"))
	var things: Dictionary = _object(data.get("things"))
	var opening: Dictionary = _object(data.get("opening"))
	if not opening.get("edition") is float:
		say.call("opening.edition", "must be a number, another one whenever the steps of the prologue change")
	if not areas.has(opening.get("area")) or not tasks.has(opening.get("task")) or not StyleData.player_styles().has(str(opening.get("style"))):
		say.call("opening", "needs an area, a task and a style")
	for one: Variant in data.get("chapters", []):
		var chapter: Dictionary = _object(one)
		_texts("chapters.%s" % chapter.get("id"), chapter, ["id", "seal", "name", "english", "about", "motto"], say)
		for art: Variant in chapter.get("painting", []):
			if not ResourceLoader.exists("res://assets/film/%s.webp" % str(art).get_slice(":", 0)):
				say.call("chapters.%s.painting" % chapter.get("id"), "there is no picture %s" % art)
		if not areas.has(chapter.get("area")) or chapter.get("tasks", []).is_empty() or not tasks.has_all(chapter["tasks"]) or not things.has_all(chapter.get("things", [])):
			say.call("chapters.%s" % chapter.get("id"), "needs an area and tasks and things that exist")
	for one: Variant in data.get("notes", []):
		var note: Dictionary = _object(one)
		_texts("notes.%s" % note.get("id"), note, ["id", "head", "fact", "doubt"], say)
		_story_words("notes.%s.if" % note.get("id"), note.get("if", []), Story.CONDITIONS, tasks, say, things)
		if note.get("if", []).is_empty() or not data.get("chapters", []).any(func(chapter: Variant) -> bool: return _object(chapter).get("id") == note.get("chapter")):
			say.call("notes.%s" % note.get("id"), "needs a chapter and what has to happen first")
	for id: String in _object(data.get("scenes")):
		var one: Dictionary = _object(data["scenes"][id])
		if one.get("lines", []).is_empty():
			say.call("scenes." + id, "has no lines")
		_story_words("scenes.%s.then" % id, one.get("then", []), Story.EFFECTS, tasks, say, things, data)
		for line: Variant in one.get("lines", []):
			_texts("scenes.%s.lines" % id, _object(line), ["text", "who"], say)
			_story_words("scenes.%s.lines.if" % id, _object(line).get("if", []), Story.CONDITIONS, tasks, say, things)
			for act: Variant in _object(line).get("acts", []):
				var does: Dictionary = _object(act)
				if not people.has(does.get("who")) and does.get("who") != Story.ME or does.has("clip") and not Person.clips().has(does["clip"]):
					say.call("scenes.%s.acts" % id, "nobody can do %s" % does)
			if not _object(line).get("who") in ["", Story.ME] and not people.has(_object(line).get("who")):
				say.call("scenes.%s.lines" % id, "nobody is called %s" % _object(line).get("who"))
			for answer: Variant in _object(line).get("answers", []):
				_texts("scenes.%s.answers" % id, _object(answer), ["text"], say)
				_story_words("scenes.%s.answers.then" % id, _object(answer).get("then", []), Story.EFFECTS, tasks, say, things, data)
	for id: String in things:
		_texts("things." + id, _object(things[id]), ["name", "english", "about"], say)
	if not areas.has(data.get("home")):
		say.call("home", "must be one of the areas")
	for id: String in areas:
		var one: Dictionary = _object(areas[id])
		_texts("areas." + id, one, ["name", "english"], say)
		if one.has("zone"):
			if not _object(read_zones()["zones"]).has(one["zone"]):
				say.call("areas.%s.zone" % id, "names a zone that does not exist")
		elif not FileAccess.file_exists("res://data/places/%s.json" % one.get("place")):
			say.call("areas.%s.place" % id, "names a place that does not exist")
		if not _is_spot(one.get("map")):
			say.call("areas.%s.map" % id, "must be two numbers")
		if one.has("on_map") and not areas.has(one["on_map"]):
			say.call("areas.%s.on_map" % id, "must be one of the areas")
		_story_words("areas.%s.battle_while" % id, one.get("battle_while", []), Story.CONDITIONS, tasks, say)
		for exit: Variant in one.get("exits", []):
			var here: String = "areas.%s.exits.%s" % [id, _object(exit).get("to")]
			if not _is_spot(_object(exit).get("at")):
				say.call(here + ".at", "must be two numbers")
			_story_words(here + ".needs", _object(exit).get("needs", []), Story.CONDITIONS, tasks, say)
			if _object(exit).has("needs") and not exit.get("closed") is String:
				say.call(here + ".closed", "must say why the way is closed")
			if not _object(areas.get(_object(exit).get("to"))).get("exits", []).any(func(back: Variant) -> bool: return _object(back).get("to") == id):
				say.call(here, "has no way back")
		for find: Variant in one.get("finds", []):
			if not _is_spot(_object(find).get("at")) or not (things.has(_object(find).get("thing")) or _is_supply(_object(find).get("stuff")) or _is_art(_object(find).get("art"))) or not Place.PROPS.has(_object(find).get("prop")):
				say.call("areas.%s.finds" % id, "need a thing, stuff or an art, a prop and a place")
			_story_words("areas.%s.finds.if" % id, _object(find).get("if", []), Story.CONDITIONS, tasks, say, things)
		for band: Variant in one.get("bands", []):
			var they: Dictionary = _object(band)
			var where: String = "areas.%s.bands" % id
			if not _is_spot(they.get("at")) or _object(they.get("foes")).is_empty():
				say.call(where, "need foes and a place")
			for kind: String in _object(they.get("foes")):
				if not StyleData.enemies().has(kind):
					say.call(where, "do not know the enemy %s" % kind)
			_story_words(where + ".if", they.get("if", []), Story.CONDITIONS, tasks, say)
			_story_words(where + ".until", they.get("until", []), Story.CONDITIONS, tasks, say, things)
			_story_words(where + ".gives", they.get("gives", []), Story.EFFECTS, tasks, say, things, data)
		_beats(id, one, data, say)
		_crowd("areas.%s.crowd" % id, one.get("crowd", []), tasks, say, things)
		if one.has("board") and not _is_spot(_object(one["board"]).get("at")):
			say.call("areas.%s.board" % id, "needs a place")
		_sounds("areas." + id, one, say)
		for gate: Variant in one.get("gates", []):
			_story_words("areas.%s.gates.needs" % id, _object(gate).get("needs", []), Story.CONDITIONS, tasks, say, things)
			if not _is_spot(_object(gate).get("at")) or not _object(gate).get("dungeon") is String:
				say.call("areas.%s.gates" % id, "need a dungeon and a place")
	for id: String in people:
		var one: Dictionary = _object(people[id])
		var here: String = "people." + id
		_texts(here, one, ["name", "english", "body"], say)
		if not areas.has(one.get("area")) or not _is_spot(one.get("at")):
			say.call(here, "must stand somewhere: area and at")
		_story_words(here + ".here", one.get("here", []), Story.CONDITIONS, tasks, say)
		for move: Variant in one.get("moves", []):
			if not areas.has(_object(move).get("area")) or not _is_spot(_object(move).get("at")) or not _object(move).has("if"):
				say.call(here + ".moves", "need conditions, an area and a place")
			_story_words(here + ".moves.if", _object(move).get("if", []), Story.CONDITIONS, tasks, say, things)
		for good: String in _object(_object(one.get("shop")).get("goods")):
			if not things.has(good):
				say.call(here + ".shop.goods", "do not exist: %s" % good)
		for supply: Variant in _object(one.get("shop")).get("supplies", []):
			if not _is_supply(supply):
				say.call(here + ".shop.supplies", "do not exist: %s" % supply)
		for made: Variant in _object(one.get("shop")).get("crafts", []):
			if not _read_craft()["recipes"].has(made):
				say.call(here + ".shop.crafts", "do not exist: %s" % made)
		for slot: Variant in _object(one.get("shop")).get("slots", []):
			if not Loot.SLOTS.has(slot):
				say.call(here + ".shop.slots", "do not exist: %s" % slot)
		var talk: Array = one.get("talk", [])
		if talk.is_empty() or _object(talk[-1]).has("if"):
			say.call(here + ".talk", "must end with words that always fit")
		for part: Variant in talk:
			_texts(here + ".talk", _object(part), ["text"], say)
			_story_words(here + ".talk.if", _object(part).get("if", []), Story.CONDITIONS, tasks, say, things)
			for source: Variant in [part] + _object(part).get("answers", []):
				_texts(here + ".talk.answers", _object(source), ["text"], say)
				_story_words(here + ".talk.then", _object(source).get("then", []), Story.EFFECTS, tasks, say, things, data)
	for id: String in _object(data.get("bounties")):
		var one: Dictionary = _object(data["bounties"][id])
		_texts("bounties." + id, one, ["name", "english", "about", "text"], say)
		_story_words("bounties.%s.if" % id, one.get("if", []), Story.CONDITIONS, tasks, say, things)
		for field: String in ["count", "silver"]:
			if not one.get(field) is Array or one[field].size() != 3:
				say.call("bounties.%s.%s" % [id, field], "must be three numbers")
		var goal: PackedStringArray = str(one.get("goal")).split(":")
		if goal.size() != 2 or not Bounties.GOALS.has(goal[0]) or goal[0] == "pay" and not _is_supply(goal[1]) or goal[0] == "band" and goal[1] != "any" and not areas.has(goal[1]):
			say.call("bounties.%s.goal" % id, "cannot be reached: %s" % ":".join(goal))
	for id: String in tasks:
		var one: Dictionary = _object(tasks[id])
		_texts("tasks." + id, one, ["name", "english", "about"], say)
		_story_words("tasks.%s.gives" % id, one.get("gives", []), Story.EFFECTS, tasks, say, things, data)
		for ending: Variant in one.get("endings", []):
			_texts("tasks.%s.endings" % id, _object(ending), ["text"], say)
			_story_words("tasks.%s.endings.if" % id, _object(ending).get("if", []), Story.CONDITIONS, tasks, say, things)
			_story_words("tasks.%s.endings.gives" % id, _object(ending).get("gives", []), Story.EFFECTS, tasks, say, things, data)
		if one.get("steps", []).is_empty():
			say.call("tasks.%s.steps" % id, "needs at least one")
		for step: Variant in one.get("steps", []):
			_texts("tasks.%s.steps" % id, _object(step), ["text"], say)
			_story_words("tasks.%s.steps.then" % id, _object(step).get("then", []), Story.EFFECTS, tasks, say, things, data)
			if _object(step).has("area") and not areas.has(step["area"]):
				say.call("tasks.%s.steps.area" % id, "does not exist: %s" % step["area"])
			var goal: PackedStringArray = str(_object(step).get("goal")).split(":")
			if goal.size() < 2 or not Story.GOALS.has(goal[0]) or goal[0] == "flags" and goal.size() != 3 or goal[0] == "visit" and not areas.has(goal[1]) or goal[0] == "talk" and not people.has(goal[1]) or goal[0] == "broke" and goal[1] != "any" and not StyleData.breakables().has(goal[1]) \
					or goal[0] == "have" and not things.has(goal[1]) or goal[0] == "bring" and (goal.size() < 3 or not people.has(goal[1]) or not things.has(goal[2])) \
					or goal[0] == "lead" and (goal.size() < 3 or not people.has(goal[1]) or not areas.has(goal[2])):
				say.call("tasks.%s.steps.goal" % id, "cannot be reached: %s" % ":".join(goal))
	return found


## What is told and done on the way through a zone, see Roaming._tell_beats().
static func _beats(id: String, area: Dictionary, data: Dictionary, say: Callable) -> void:
	var people: Dictionary = _object(data.get("people"))
	var tasks: Dictionary = _object(data.get("tasks"))
	var things: Dictionary = _object(data.get("things"))
	for one: Variant in area.get("company", []):
		var where: String = "areas.%s.company" % id
		if not _object(people.get(_object(one).get("who"))).has("fights"):
			say.call(where, "%s cannot look after themselves" % _object(one).get("who"))
		_story_words(where + ".if", _object(one).get("if", []), Story.CONDITIONS, tasks, say, things)
	var known: PackedStringArray = []
	for one: Variant in area.get("beats", []):
		var beat: Dictionary = _object(one)
		var here: String = "areas.%s.beats.%s" % [id, beat.get("id")]
		_known(here + ".", beat, ["id", "if", "near", "after", "beaten", "fight", "stands", "down", "say", "lines", "then"], say)
		if beat.has("near") and beat["near"].size() != 3 or beat.has("after") and not known.has(str(beat["after"][0])):
			say.call(here, "cannot say when it comes")
		known.append(str(beat.get("id")))
		_story_words(here + ".if", beat.get("if", []), Story.CONDITIONS, tasks, say, things)
		_story_words(here + ".then", beat.get("then", []), Story.EFFECTS, tasks, say, things, data)
		var lines: Array = beat.get("say", []).duplicate()
		for sect: String in _object(beat.get("lines")):
			if not StyleData.schools().has(sect):
				say.call(here, "names a sect that does not exist: %s" % sect)
			lines.append_array(beat["lines"][sect])
		if beat.has("lines") and beat["lines"].size() != StyleData.schools().size():
			say.call(here, "needs words for every sect")
		for line: Variant in lines:
			if not line is Array or line.size() != 2 or line[0] != "" and not people.has(line[0]):
				say.call(here, "does not know who says %s" % [line])


## Those who only go about their day, see Crowd.
static func _crowd(here: String, all: Array, tasks: Dictionary, say: Callable, things: Dictionary) -> void:
	for one: Variant in all:
		var they: Dictionary = _object(one)
		_known(here + ".", they, ["at", "turn", "clip", "look", "folk", "weapon", "carries", "dye", "sash", "size", "block", "drill", "walk", "body", "high", "if"], say)
		if not _is_spot(they.get("at")):
			say.call(here, "need a place")
		_story_words(here + ".if", they.get("if", []), Story.CONDITIONS, tasks, say, things)
		var clips: Array = they.get("drill", []).map(func(move: Array) -> Variant: return move[0])
		for clip: Variant in clips + ([they["clip"]] if they.has("clip") else []):
			if not Person.clips().has(clip):
				say.call(here, "do not know how to do %s" % clip)


## data/usage.json: advice for every art that a player can learn, see ArtGuide.
static func usage(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, what: String) -> void: found.append("%s: %s: %s" % [file, field, what])
	for id: String in Array(StyleData.player_styles()) + StyleData.inners().keys():
		if not data.has(id):
			say.call(id, "is missing")
	for id: String in data:
		_texts(id, _object(data[id]), ["play", "good", "mind"], say)
		if not _is_art(id):
			say.call(id, "is no art")
	return found


static func _texts(here: String, one: Dictionary, fields: Array, say: Callable) -> void:
	for field: String in fields:
		var pages: Variant = one.get(field)
		if not (pages is String or field == "text" and pages is Array and not pages.is_empty() and pages.all(func(page: Variant) -> bool: return page is String)):
			say.call("%s.%s" % [here, field], "must be a text")


static func _is_spot(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value.all(func(part: Variant) -> bool: return part is float)


## Conditions or effects, see Story.
static func _story_words(here: String, all: Variant, known: PackedStringArray, tasks: Dictionary, say: Callable, things: Dictionary = {}, all_of_it: Dictionary = {}) -> void:
	for one: Variant in (all if all is Array else [all]):
		var kind: String = str(one).trim_prefix("!").get_slice(":", 0)
		if not one is String or not known.has(kind) or one.get_slice_count(":") < 2:
			say.call(here, "does not understand %s" % one)
		elif kind in ["has", "item", "lose"] and not things.has(one.get_slice(":", 1)):
			say.call(here, "names a thing that does not exist: %s" % one)
		elif kind in ["learn", "knows"] and one not in ["learn:own", "learn:second"] and not _is_art(one.get_slice(":", 1)):
			say.call(here, "names an art that does not exist: %s" % one)
		elif kind == "gift" and not _object(all_of_it.get("gifts")).has(one.get_slice(":", 1)):
			say.call(here, "names a gift that does not exist: %s" % one)
		elif kind == "scene" and not _object(all_of_it.get("scenes")).has(one.get_slice(":", 1)):
			say.call(here, "names a scene that does not exist: %s" % one)
		elif kind == "film" and not StyleData.films().has(one.get_slice(":", 1)):
			say.call(here, "names a film that does not exist: %s" % one)
		elif kind == "card" and not _object(all_of_it).get("chapters", []).any(func(one_of_them: Dictionary) -> bool: return one_of_them.get("id") == one.get_slice(":", 1)):
			say.call(here, "names a chapter that does not exist: %s" % one)
		elif kind == "go" and not _object(all_of_it.get("areas")).has(one.get_slice(":", 1)):
			say.call(here, "names an area that does not exist: %s" % one)
		elif kind == "join" and not StyleData.schools().has(one.get_slice(":", 1)):
			say.call(here, "names a sect that does not exist: %s" % one)
		elif kind == "lend" and one != "lend:" and not StyleData.player_styles().has(one.get_slice(":", 1)):
			say.call(here, "names a style that does not exist: %s" % one)
		elif kind == "eat" and not _is_supply(one.get_slice(":", 1)):
			say.call(here, "names a supply that does not exist: %s" % one)
		elif kind == "lean" and not Story.LEANS.has(one.get_slice(":", 1)):
			say.call(here, "knows only ask and decide: %s" % one)
		elif kind in ["stuff", "stone"] and not _is_supply(one.get_slice(":", 1)):
			say.call(here, "names a supply that does not exist: %s" % one)
		elif kind in ["task", "done", "start", "step", "end"] and not tasks.has(one.get_slice(":", 1).get_slice("=", 0)):
			say.call(here, "names a task that does not exist: %s" % one)


## As it is written, because the checks run while other data is still being read.
static func _read_craft() -> Dictionary:
	return StyleData.craft()


static func _is_art(id: Variant) -> bool:
	return id is String and (StyleData.inners().has(id) or StyleData.player_styles().has(id))


static func _is_supply(id: Variant) -> bool:
	return id is String and _read_craft()["supplies"].has(id)


static func _sounds(here: String, one: Dictionary, say: Callable) -> void:
	for field: String in ["music", "air"]:
		if one.has(field) and not Music.has(field, str(one[field])):
			say.call("%s.%s" % [here, field], "names a sound that does not exist: %s" % one[field])


static func craft(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	var all: Dictionary = _object(data.get("supplies"))
	_numbers("remedies.", _object(data.get("remedies")), ["each_journey", "wait"], say)
	for id: String in all:
		var one: Dictionary = _object(all[id])
		_texts("supplies." + id, one, ["name", "english", "about"], say)
		_numbers("supplies.%s." % id, one, ["price"], say)
		if not Craft.KINDS.has(str(one.get("kind"))):
			say.call("supplies.%s.kind" % id, "must be one of %s" % ", ".join(Craft.KINDS))
		if one.get("kind") == "stone":
			found.append_array(epiphanies("%s: supplies" % file, {id: one}))
			for slot: String in Craft.SETTINGS:
				var here: Dictionary = _object(one.get(slot))
				if not here.get("about") is String or here.size() < 2:
					say.call("supplies.%s.%s" % [id, slot], "must say what it does there")
				_numbers("supplies.%s.%s." % [id, slot], here, here.keys().filter(func(key: String) -> bool: return key != "about"), say)
		elif one.get("kind") == "meal" and _object(one.get("extra")).is_empty():
			say.call("supplies.%s.extra" % id, "must say what it adds")
		elif one.get("kind") == "remedy" and not ["heal", "qi", "posture", "ready"].any(func(key: String) -> bool: return one.has(key)):
			say.call("supplies." + id, "does nothing")
	for id: String in _object(data.get("recipes")):
		var one: Dictionary = _object(data["recipes"][id])
		var makes: String = str(one.get("makes"))
		if not all.has(makes) and not Loot.SLOTS.has(makes.trim_prefix("gear:")):
			say.call("recipes.%s.makes" % id, "names %s, which does not exist" % makes)
		_numbers("recipes.%s." % id, one, ["silver"], say)
		for need: String in _object(one.get("needs")):
			if not all.has(need):
				say.call("recipes.%s.needs" % id, "names %s, which does not exist" % need)
	for rank: String in _object(data.get("drops")):
		for id: String in data["drops"][rank]:
			if not all.has(id) and id != "stone":
				say.call("drops." + rank, "names %s, which does not exist" % id)
	for slot: String in Loot.SLOTS:
		if not all.has(_object(data.get("broken_up")).get(slot)):
			say.call("broken_up." + slot, "must name a supply")
	return found


static func breakables(file: String, data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	var say: Callable = func(field: String, problem: String) -> void: found.append("%s: %s %s" % [file, field, problem])
	for kind: String in data:
		var one: Dictionary = _object(data[kind])
		if not Place.PROPS.has(kind):
			say.call(kind, "is not a prop of a place")
		if not one.get("how") in ["cut", "shatter"]:
			say.call(kind + ".how", "must be cut or shatter")
		_numbers(kind + ".", one, ["reach", "at"] if one.get("how") == "cut" else ["reach"], say)
		if not Color.html_is_valid(str(one.get("leaf" if one.get("how") == "cut" else "dust"))):
			say.call(kind, "needs a colour")
		if not FightSound.NAMES.has(str(one.get("sound"))):
			say.call(kind + ".sound", "is not one of the sounds")
		_story_words(kind + ".gives", one.get("gives", []), Story.EFFECTS, {}, say)
		for id: String in _object(one.get("yields")):
			if not _is_supply(id):
				say.call(kind + ".yields", "names %s, which does not exist" % id)
	return found
