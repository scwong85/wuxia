class_name Roaming
extends RefCounted
## What a Journey needs in a zone (see Zone) besides everything else: it makes the enemies near a hero and takes the far ones
## away, uncovers the map, and looks after the open spots, the places to wake up at and the clock.
## Everybody has their own map, chests and clock; what the enemies do is shared as everywhere.

const NEAR: float = 32.0  ## metres at which a band is made; nobody sees that far
const FAR: float = 46.0
const BEHIND_WALLS: float = 6.0  ## less, where walls stand between the bands ("inside" of an area)
const ANIMATED: float = 17.0  ## who is further away than this moves in coarse steps, unseen
const CELL: float = 4.0  ## metres to a dot of the uncovered map
const SEES: float = 13.0
const REACH: float = 2.3
const MARK: float = 4.5
const LAST: int = 12  ## so few enemies are shown on the map
const POINTS_AFTER: float = 10.0  ## seconds of a fight until the one who begins is marked, see _point_out()
const HEAL: float = 0.1  ## of all health, for a beaten band


var about: Dictionary  ## its entry in data/zones.json
var layout: Dictionary
var fog: Image
var veil: ImageTexture  ## the same, for the maps
var my: Dictionary  ## {spent, used: {spot: true}, said: {line: true}, marks: {mark: true}, at: the last of them, there: seconds it took to the far end, dots, seen}
var blessed: Dictionary[String, float] = {}  ## blessing -> seconds left
var wager: int = -1  ## the spot whose bet is on
var left: float = 0.0  ## seconds of it
var _game: Journey
var _due: int = 0  ## how many have to fall for it
var _since: Dictionary[String, float] = {}  ## seconds since a beat of the story was told, see _tell_beats()
var _open: Dictionary[int, bool] = {}  ## the spots whose way is open, see _open_ways()
var _people: Dictionary[int, Person] = {}
var _chests: Dictionary[int, Node3D] = {}
var ferry: FerryFight = null
var reeds: Reeds = null
var watch: Watch = null
var tides: Tides = null
var sluices: Sluices = null
var winds: Winds = null
var stalks: Stalks = null
var plays: Array[SetPiece] = []  ## the fights here that have rules of their own
var _drummed: Dictionary[Foe, bool] = {}
var _marks: Dictionary[Band, LeadMark] = {}
static var _pointed: bool = false  ## that has been explained since the game was started
var _look_in: float = 0.0
var _total: int = 0
var _stats: FrameStats = FrameStats.new(20000)


func _init(game: Journey, id: String) -> void:
	_game = game
	about = Zone.about(World.area(id)["zone"])
	layout = StyleData.place(World.area(id)["place"])
	var key: String = "%s:%s" % [World.area(id)["place"], game.record.name]
	if not World.zones_kept.has(key):
		World.zones_kept[key] = {"spent": 0.0, "used": {}, "said": {}, "marks": {}, "at": -1, "there": 0.0, "dots": 0, "seen": null}
	my = World.zones_kept[key]
	var size: Vector2i = Vector2i((Terrain.pair(layout["half"]) * 2.0 / CELL).ceil())
	if my["seen"] == null:
		my["seen"] = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		(my["seen"] as Image).fill(Color(PaperTheme.PAPER, 0.94))
	fog = my["seen"]
	veil = ImageTexture.create_from_image(fog)
	for band: Band in game.bands:
		_total += band.kinds.size() * int(not World.is_extra(band.about))
	for i: int in layout["spots"].size():
		if game.record.story.flags.has(layout["spots"][i]["act"].get("once", "-")):
			my["used"][i] = true
	Loot.region = World.area(game.area()).get("known", [])
	_furnish()
	if about.has("reeds"):
		reeds = Reeds.new(game)
	if about.has("watch"):
		watch = Watch.new(game)
	if about.has("tides"):
		tides = Tides.new(game, about["tides"])
	if about.has("sluices"):
		sluices = Sluices.new(game, about["sluices"])
	if about.has("winds"):
		winds = Winds.new(game, about["winds"])
	if about.has("canes"):
		stalks = Stalks.new(game, layout.get("crossings", []), my)
	_open_ways(false)


func _furnish() -> void:
	for i: int in layout["spots"].size():
		if layout["spots"][i].has("ice"):
			ferry = FerryFight.new(_game, i, layout["spots"][i]["ice"])
		if layout["spots"][i].has("play"):
			plays.append(SetPiece.make(_game, i, layout["spots"][i]["play"]))
		var act: Dictionary = layout["spots"][i]["act"]
		match act.get("kind", ""):
			"chest":
				if not my["used"].has(i):
					_chests[i] = Place.single("Chest")
					_game.scenery.add_child(_chests[i])
					_chests[i].position = _place_of(i)
			"rescue", "wager", "shop", "plead":
				var who: Person = Person.new("Hero")
				_game.scenery.add_child(who)
				who.dress(Appearance.stranger(int(act["look"])), {}, Color("#8d8a80"))
				who.position = _spot(act["at"])
				who.live(act.get("clip", "idle"))
				_people[i] = who


## Where one goes to for this spot. "high" is on top of whatever stands there: only a leap gets up.
func _place_of(i: int) -> Vector3:
	var act: Dictionary = layout["spots"][i]["act"]
	return Fighter.land.footing(Terrain.pair(act["at"]), 9.0) if act.get("high", false) else _spot(act["at"])


static func _spot(at: Array) -> Vector3:
	return Fighter.land.footing(Terrain.pair(at), Fighter.land.low)


# --- Every frame

func tick(delta: float) -> void:
	_stats.add(delta * 1000.0)
	if my["dots"] > 0 and _game.hero.alive():
		my["spent"] += delta
	for one: SetPiece in plays:
		one.tick(delta)
		one.count_falls()
	if reeds != null:
		reeds.tick(delta)
	if watch != null:
		watch.tick(delta)
	if tides != null:
		tides.tick(delta)
	if sluices != null:
		sluices.tick(delta)
	if winds != null:
		winds.tick(delta)
	if stalks != null:
		stalks.tick(delta)
	_point_out()
	_hear_the_drum()
	_wake_and_rest()
	if ferry != null:
		ferry.tick(delta)
	for one: Person in _people.values():
		if one.position.distance_to(_game.hero.position) < ANIMATED:
			one.tick(delta)
	for id: String in blessed.keys():
		blessed[id] -= delta
		if blessed[id] <= 0.0:
			blessed.erase(id)
			_game.wear_record()
	if wager >= 0:
		_watch_the_wager(delta)
	for id: String in _since:
		_since[id] += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_uncover()
		_open_ways()
		_watch_the_marks()
		_listen()
		_tell_beats()


## What a fight or an event with rules of its own lets the hero do right here, or {}.
func at_hand() -> Dictionary:
	for one: SetPiece in plays:
		if not one.at_hand().is_empty():
			return one.at_hand()
	if sluices != null:
		return sluices.at_hand()
	if winds != null:
		return winds.at_hand()
	return watch.at_hand() if watch != null else {}


## Whether an event has the hero sitting or standing where they are, so that no button moves them.
func keeps_still() -> bool:
	return plays.any(func(one: SetPiece) -> bool: return one.keeps_still())


## What a fight with a trick keeps on the screen for a hero who has fallen there more than once.
func lesson() -> String:
	for one: SetPiece in plays:
		if one.lesson() != "":
			return one.lesson()
	return ""


## Where a voice has one who begins and no rules of its own, that one gets the golden mark when the fight has gone on for a while.
func _point_out() -> void:
	for band: Band in _marks.keys():
		if band.mood != Band.Mood.FIGHT or not is_instance_valid(_marks[band]) or not is_instance_valid(_marks[band].who) or not _marks[band].who.alive():
			if is_instance_valid(_marks[band]):
				_marks[band].away()
			_marks.erase(band)
	for band: Band in _game.bands:
		if band.mood != Band.Mood.FIGHT or band.since < POINTS_AFTER or _marks.has(band) or plays.any(func(one: SetPiece) -> bool: return one.has(band)):
			continue
		for foe: Foe in band.foes:
			if foe.alive() and foe.about.get("leads", false) and not foe.about.get("passes", false):
				_marks[band] = LeadMark.over(_game, foe)
				_game.impact.sound.play("parry")
				if not _pointed:
					_pointed = true
					_game.hud.toast("Under the gold stands the one who begins. Strike that one down, and the others wake.", SignGauge.GOLD, 9.0)
				break


## The drum of a chorus is loud: it says when the next blow comes.
func _hear_the_drum() -> void:
	for foe: Foe in _game.foes:
		if foe.about.get("drums", false):
			var now: bool = foe.form != null and foe.form.id == "foe_drum.beat" and foe.form.ms >= 1000.0
			if now and not _drummed.get(foe, false) and foe.position.distance_to(_game.hero.position) < 24.0:
				_game.impact.sound.play("body_heavy", 2.0, 0.42)
				_game.camera.kick(Vector3.DOWN, 0.25)
				foe.show_art("quake", foe.position, foe.facing(), 1.1)
			_drummed[foe] = now


## Whom an enemy goes for in a fight with rules of its own, or null.
func wanted(foe: Foe) -> Fighter:
	for one: SetPiece in plays:
		var found: Fighter = one.wanted(foe)
		if found != null:
			return found
	return null


## How many metres the camera goes back.
func steps_back() -> float:
	if ferry != null and ferry.busy():
		return 5.0
	for one: SetPiece in plays:
		if one.busy():
			return one.back()
	return 0.0


func shade() -> Color:
	for one: SetPiece in plays:
		if one.shade() != Color.WHITE:
			return one.shade()
	return winds.shade() if winds != null else Color.WHITE


## The place is left behind.
func leave() -> void:
	Loot.region = []
	for band: Band in _marks:
		if is_instance_valid(_marks[band]):
			_marks[band].away()
	_marks.clear()
	for one: SetPiece in plays:
		one.leave()
	if watch != null:
		watch.leave()
	if tides != null:
		tides.leave()
	if sluices != null:
		sluices.leave()
	if winds != null:
		winds.leave()
	if stalks != null:
		stalks.leave()


## One enemy for each frame, so that nobody notices. The keeper makes them near everybody, the others near their own hero.
func _wake_and_rest() -> void:
	var heroes: Array[Vector3] = [_game.hero.position]
	if _game.shared.keeps():
		for ally: Ally in _game.shared.allies.values():
			heroes.append(ally.position)
	var next: Band = null
	var least: float = INF
	var behind_walls: float = BEHIND_WALLS if World.area(_game.area()).get("inside", false) else 0.0
	for band: Band in _game.bands:
		var far: float = INF
		for one: Vector3 in heroes:
			far = minf(far, one.distance_to(band.spot) if not band.about.has("wave") else 0.0)
		if band.here:
			if far > FAR + band.roam - behind_walls and band.mood in [Band.Mood.AWAY, Band.Mood.CALM]:
				_game.take_away(band.scatter())
			elif band.escaped and not band.gone and _game.shared.keeps():
				_let_go(band)
		elif band.about.has("hidden") and not band.sprung:
			band.sprung = far < float(band.about["hidden"]) and not band.gone
		elif far < NEAR + band.roam - behind_walls and far < least and not band.gone and not band.absent:
			next = band
			least = far
	if next != null:
		var foe: Foe = next.gather()
		if foe != null:
			foe.quiet = not next.about.has("hidden")
			_game.add_foe(foe)
	for foe: Foe in _game.foes:
		var coarse: bool = foe.position.distance_to(_game.hero.position) > ANIMATED
		foe.step = 0.15 if coarse else 0.03 if Settings.low_detail() else 0.0


## Whether this hero is near enough for the band to be made.
func wakes(band: Band) -> bool:
	return _game.hero.position.distance_to(band.spot) < NEAR + band.roam - (BEHIND_WALLS if World.area(_game.area()).get("inside", false) else 0.0)


## A thief was faster. Nobody is paid for that one.
func _let_go(band: Band) -> void:
	for foe: Foe in band.foes:
		foe.show_art("gone", foe.position, foe.facing(), 1.2)
	band.gone = true
	World.beat(_game.area(), _game.bands.find(band), _game.record)
	_game.take_away(band.scatter())


## What people call out and what is worth a remark is written below the picture, once, and the game goes on.
func _listen() -> void:
	for i: int in layout["marks"].size():
		if layout["marks"][i].has("line") and my["at"] == i:
			_remark("mark%d" % i, "", layout["marks"][i]["line"])
	for i: int in layout["spots"].size():
		var spot: Dictionary = layout["spots"][i]
		for line: Dictionary in Zone.piece(spot["piece"]).get("lines", []):
			if my["said"].has("%d%s" % [i, line["when"]]):
				continue
			var bands: Array = spot["bands"].map(func(index: int) -> Band: return _game.bands[index])
			var now: bool = false
			match line["when"]:
				"near":
					now = not my["used"].has(i) and _spot(spot["at"]).distance_to(_game.hero.position) < float(line.get("reach", 12))
				"sprung":
					now = bands.any(func(band: Band) -> bool: return band.sprung)
				"fight":
					now = bands.any(func(band: Band) -> bool: return band.mood == Band.Mood.FIGHT)
				"used":
					now = my["used"].has(i)
				"beaten":
					now = my["said"].has("%dfight" % i) and bands.all(func(band: Band) -> bool: return band.gone and band.paid)
				"escaped":
					now = my["said"].has("%dfight" % i) and bands.any(func(band: Band) -> bool: return band.gone and not band.paid)
			if now:
				_remark("%d%s" % [i, line["when"]], line.get("who", ""), line["text"])


## The story of the land, from "beats" of its area in data/world.json: each comes once for a hero, while the game goes on.
##   "if": conditions, see Story.   "near": [x, z, metres].   "after": [another beat, seconds since it].
##   "beaten" and "fight": a kind of enemy, or "any"; "stands": one that has to be there still.   "down": the hero has been beaten.
##   "say": [[who, text], ...], or the same for each sect in "lines".   "then": effects, see Story.
## Unless it is about a fight, a beat waits for the end of it.
func _tell_beats() -> void:
	for one: Dictionary in World.area(_game.area()).get("beats", []):
		var flag: String = "told/%s/%s" % [_game.area(), one["id"]]
		var story: Story = _game.record.story
		if story.flags.has(flag) or not _is_time_for(one):
			continue
		story.flags.append(flag)
		_since[one["id"]] = 0.0
		for line: Array in one.get("say", []) + one.get("lines", {}).get(_game.record.school(), []):
			_game.hud.caption(World.person(line[0])["name"] if line[0] != "" else "", line[1])
		if one.has("then"):
			_game._after_talk(story.act(one["then"], _game.record))


func _is_time_for(one: Dictionary) -> bool:
	if not Story.all_hold(one.get("if", []), _game.record):
		return false
	if one.has("down") and not my.has("down") or not _game.hero.alive():
		return false
	if one.has("near") and Vector2(one["near"][0], one["near"][1]).distance_to(Fighter.flat(_game.hero.position)) > float(one["near"][2]):
		return false
	if one.has("after") and _since.get(one["after"][0], 0.0) < float(one["after"][1]):
		return false
	if one.has("stands") and not _game.bands.any(func(band: Band) -> bool: return not band.gone and band.up() and _has_kind(band, one["stands"])):
		return false
	if one.has("fight"):
		return _game.bands.any(func(band: Band) -> bool: return band.mood == Band.Mood.FIGHT and band.since > 2.0 and _has_kind(band, one["fight"]))
	if one.has("beaten") and not _game.bands.any(func(band: Band) -> bool: return band.gone and band.paid and _has_kind(band, one["beaten"])):
		return false
	return not _game.in_fight()


static func _has_kind(band: Band, kind: String) -> bool:
	return kind == "any" or band.kinds.has(kind)


func _remark(key: String, who: String, text: String) -> void:
	if not my["said"].has(key):
		my["said"][key] = true
		_game.hud.caption(who, text)


func _uncover() -> void:
	var here: Vector2 = (Fighter.flat(_game.hero.position) + Terrain.pair(layout["half"])) / CELL
	var reach: int = ceili(SEES / CELL)
	var anew: bool = false
	for x: int in range(maxi(int(here.x) - reach, 0), mini(int(here.x) + reach + 1, fog.get_width())):
		for y: int in range(maxi(int(here.y) - reach, 0), mini(int(here.y) + reach + 1, fog.get_height())):
			if Vector2(x + 0.5, y + 0.5).distance_to(here) * CELL < SEES and fog.get_pixel(x, y).a > 0.0:
				fog.set_pixel(x, y, Color(PaperTheme.PAPER, 0.0))
				my["dots"] += 1
				anew = true
	if anew:
		veil.update(fog)


func seen_share() -> float:
	return float(my["dots"]) / (fog.get_width() * fog.get_height())


func has_seen(at: Vector3) -> bool:
	var dot: Vector2i = Vector2i((Fighter.flat(at) + Terrain.pair(layout["half"])) / CELL).clamp(Vector2i.ZERO, fog.get_size() - Vector2i.ONE)
	return fog.get_pixelv(dot).a == 0.0


func _watch_the_marks() -> void:
	for i: int in layout["marks"].size():
		if not _game.hero.alive() or _mark(i).distance_to(_game.hero.position) > MARK:
			continue
		if my["at"] != i:
			my["at"] = i
		_game._feel_safe()
		if not my["marks"].has(i):
			my["marks"][i] = true
			if my["marks"].size() > 1:
				_game.hud.announce(layout["marks"][i]["name"], "Whoever falls gets up here. The map brings you back at any time.")
			if i == int(about["goal"]):
				my["there"] = my["spent"]


func _mark(i: int) -> Vector3:
	return _spot(layout["marks"][i]["at"])


# --- The enemies

func felled(who: Foe) -> void:
	if who.number >= 0 and wager >= 0:
		_due -= 1


## How many of those that are counted have fallen, whoever did it.
func felled_count() -> int:
	var count: int = 0
	for band: Band in _game.bands:
		if not World.is_extra(band.about):
			count += band.kinds.size() if band.gone else band.fallen.size()
	return count


## The last few, wherever they hide.
func _last_ones() -> Array[Band]:
	var made: Array[Band] = []
	if _total - felled_count() <= LAST:
		for band: Band in _game.bands:
			if not band.gone and not World.is_extra(band.about):
				made.append(band)
	return made


## What a band kept shut opens once it is beaten: the robbers have pulled up the planks of the bridge. It stays open for this hero.
func _open_ways(now: bool = true) -> void:
	for i: int in layout["spots"].size():
		var spot: Dictionary = layout["spots"][i]
		if not spot.has("opens") or _open.has(i):
			continue
		var flag: String = "open_" + str(spot["piece"])
		if not _game.record.opening() and not Story.all_hold(spot["opens"].get("if", []), _game.record):
			continue  # the story is not so far; whoever visits from the prologue knows nothing of it
		if not _game.record.story.flags.has(flag):
			if _bands_left(i):
				continue
			_game.record.story.flags.append(flag)
		_open[i] = true
		(_game.scenery as Place).add_solid(spot["opens"])
		if now:
			_game.hud.small_map.look_again()
			var news: String = spot["opens"].get("text", "The planks are down again. The bridge is open.")
			if news != "":
				_game.hud.toast(news, PaperTheme.SEAL, 6.0)
				_game.impact.sound.play("land")


func beaten(band: Band) -> void:
	var hero: Fighter = _game.hero
	if hero.alive():
		hero.health = minf(hero.health + hero.most_health * HEAL, hero.most_health)
	_find_gear(int(band.about.get("gear", 0)), band.tier)
	if not my["said"].has("last") and _total - felled_count() in range(1, LAST + 1):
		my["said"]["last"] = true
		_game.hud.toast("The last few enemies are marked on your map.", PaperTheme.SEAL, 8.0)


func _find_gear(count: int, tier: int) -> void:
	for i: int in count:
		var item: Dictionary = Loot.roll(_game._rng, tier, 0.35, "", _game.record.families(), Chapters.finest(_game.record))
		_game.record.take(item)
		_game.hud.gain(Words.say("Found: %s") % Loot.title(item), Screen.grade_ink(item))


# --- The open spots

func _bands_left(i: int) -> bool:
	return layout["spots"][i]["bands"].any(func(index: int) -> bool: return not _game.bands[index].gone)


func nearby() -> Dictionary:
	for i: int in layout["spots"].size():
		var act: Dictionary = layout["spots"][i]["act"]
		if act.is_empty() or my["used"].has(i) or wager == i or not Story.all_hold(act.get("if", []), _game.record) or _place_of(i).distance_to(_game.hero.position) > REACH or _bands_left(i):
			continue
		match act["kind"]:
			"chest":
				return {"text": Words.say("Open the chest"), "call": _open_chest.bind(i)}
			"rescue":
				return {"text": Words.say("Speak to %s") % Zone.piece(layout["spots"][i]["piece"])["act"]["who"], "call": _hear_thanks.bind(i)}
			"blessing":
				return {"text": Words.say("Lay your hand on the stone: %s") % Zone.blessing(act["blessing"])["name"], "call": _bow.bind(i)}
			"read":
				if not _game.in_fight():
					return {"text": Words.say("Read: %s") % Zone.piece(layout["spots"][i]["piece"])["name"], "call": _read.bind(i)}
			"plead":
				return {"text": Words.say("Speak to %s") % _said(i)["who"], "call": _hear_plea.bind(i)}
			"shop":
				if not _game.in_fight():
					return {"text": Words.say("Speak to %s") % _said(i)["who"], "call": func() -> void: _game.shop.open(act["shop"])}
			"wager":
				return {"text": Words.say("Speak to %s") % Zone.piece(layout["spots"][i]["piece"])["act"]["who"], "call": _hear_wager.bind(i)}
	return {}


## Whoever is alone has the time to read; the others go on around it.
func _read(i: int) -> void:
	_game.talk.say("", _said(i)["text"], {}, func() -> void: _use(i))


func _use(i: int) -> void:
	my["used"][i] = true
	var act: Dictionary = layout["spots"][i]["act"]
	_game._after_talk(_game.record.story.act(act.get("gives", []), _game.record))
	_find_gear(int(act.get("gear", 0)), 2)


func _open_chest(i: int) -> void:
	_use(i)
	_game.impact.sound.play("burst")
	_chests[i].queue_free()
	_chests.erase(i)


func _said(i: int) -> Dictionary:
	return Zone.piece(layout["spots"][i]["piece"])["act"]


func _hear_thanks(i: int) -> void:
	_game.talk.say(_said(i)["who"], _said(i)["text"], {}, func() -> void: _use(i))


func _bow(i: int) -> void:
	_use(i)
	var id: String = layout["spots"][i]["act"]["blessing"]
	blessed[id] = float(Zone.blessing(id)["seconds"])
	_game.wear_record()
	_game.hero.show_art("perfect", _game.hero.position, _game.hero.facing(), 2.0)
	_game.hud.announce(Zone.blessing(id)["name"], Zone.blessing(id)["about"])


## What the blessings add, for Build.extra.
func extra() -> Dictionary[String, float]:
	var sum: Dictionary[String, float] = {}
	for id: String in blessed:
		var gives: Dictionary = Zone.blessing(id)["extra"]
		for key: String in gives:
			sum[key] = sum.get(key, 0.0) + float(gives[key])
	return sum


## Somebody needs a medicine, and pays with what they have.
func _hear_plea(i: int) -> void:
	var needs: String = _said(i)["needs"]
	var pouch: Dictionary = _game.record.pouch
	var answers: Dictionary[String, Callable] = {}
	if pouch.get(needs, 0) > 0:
		answers[Words.say("Give away: %s") % Craft.about(needs)["name"]] = func() -> void:
			_game.talk.hush()
			pouch[needs] -= 1
			if pouch[needs] < 1:
				pouch.erase(needs)
			_game.hud.caption(_said(i)["who"], _said(i)["thanks"])
			_use(i)
		answers["\"Another day.\""] = _game.talk.hush
	else:
		answers["\"I've got nothing on me. I'll be back.\""] = _game.talk.hush
	_game.talk.say(_said(i)["who"], _said(i)["text"], answers)


func _hear_wager(i: int) -> void:
	_game.talk.say(_said(i)["who"], _said(i)["text"], {
		"\"You're on.\"": func() -> void:
			_game.talk.hush()
			wager = i
			left = float(_said(i)["seconds"])
			_due = int(_said(i)["count"]),
		"\"Another day.\"": _game.talk.hush} as Dictionary[String, Callable])


func _watch_the_wager(delta: float) -> void:
	left -= delta
	if _due <= 0:
		var won: int = wager
		wager = -1
		_use(won)
		_game.hud.announce("You won the bet", "\"Well, I'll be damned. Fair is fair.\"")
	elif left <= 0.0:
		wager = -1
		_game.hud.toast("The tea is cold. You can try again.", PaperTheme.SEAL, 6.0)


# --- What the screen shows

func status() -> String:
	if ferry != null and ferry.status() != "":
		return ferry.status()
	for one: SetPiece in plays:
		if one.busy() and one.status() != "":
			return one.status()
	if watch != null and watch.status() != "":
		return watch.status()
	if tides != null and tides.status() != "":
		return tides.status()
	if wager >= 0:
		return Words.say("The bet: %d more in %d seconds") % [maxi(_due, 0), ceili(left)]
	if not blessed.is_empty():
		return "   ".join(blessed.keys().map(func(id: String) -> String: return "%s %d" % [Zone.blessing(id)["name"], ceili(blessed[id])]))
	var leads: String = _game.record.story.leading()
	if _game.lesson() != "":
		return World.area(_game.area())["name"]
	if leads != "" and not QuestList.shows(_game) and _game.record.story.place_of(leads) == _game.area():
		return "%s   ·   %s" % [World.area(_game.area())["name"], _game.record.story.step_text(leads)]
	if _total == 0 or World.area(_game.area()).get("inside", false):
		return World.area(_game.area())["name"]
	return Words.say("%s   ·   %d of %d beaten") % [World.area(_game.area())["name"], felled_count(), _total]


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var hero: Vector3 = _game.hero.position
	for i: int in layout["spots"].size():
		var act: Dictionary = layout["spots"][i]["act"]
		if act.is_empty() or my["used"].has(i) or wager == i or _place_of(i).distance_to(hero) > 14.0:
			continue
		var it: Dictionary = {"at": _place_of(i) + Vector3(0, 2.5 if act["kind"] != "chest" else 1.4, 0), "ink": PaperTheme.SEAL, "text": Zone.piece(layout["spots"][i]["piece"])["name"]}
		it["seal"] = {"chest": "箱", "rescue": "救", "blessing": "神", "wager": "赌", "shop": "商", "plead": "伤", "read": "碑"}[act["kind"]]
		if act["kind"] == "blessing":
			it["seal"] = Zone.blessing(act["blessing"])["seal"]
			it["text"] = Zone.blessing(act["blessing"])["name"]
		made.append(it)
	for band: Band in _game.bands:
		if band.about.has("trait") and band.here and not band.foes.is_empty():
			var leader: Foe = band.foes[0]
			if not leader.trait_of.is_empty() and leader.alive() and leader.position.distance_to(hero) < 15.0:
				made.append({"at": leader.position + Vector3(0, leader.crown * leader.scale.y + 0.7, 0), "seal": leader.trait_of["seal"], "ink": PaperTheme.SEAL, "text": leader.title()})
	for band: Band in _marks:
		if is_instance_valid(_marks[band]) and is_instance_valid(_marks[band].who) and _marks[band].who.alive():
			made.append(LeadMark.sign_over(_marks[band].who.position + Vector3(0, 2.7, 0)))
	for one: SetPiece in plays:
		made.append_array(one.signs())
	if watch != null:
		made.append_array(watch.signs())
	if sluices != null:
		made.append_array(sluices.signs())
	if winds != null:
		made.append_array(winds.signs())
	if stalks != null:
		made.append_array(stalks.signs())
	return made


## What a piece of this land says about the present step of a quest, see SetPiece.quest_step().
func quest_step(id: String) -> Array:
	for one: SetPiece in plays:
		var found: Array = one.quest_step(id)
		if not found.is_empty():
			return found
	return []


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for i: int in layout["marks"].size():
		if my["marks"].has(i) or i == int(about["goal"]):
			made.append({"at": _mark(i), "kind": "goal"})
	for i: int in layout["spots"].size():
		var act: Dictionary = layout["spots"][i]["act"]
		if not act.is_empty() and not my["used"].has(i) and has_seen(_spot(act["at"])):
			made.append({"at": _place_of(i), "kind": "find"})
	for one: SetPiece in plays:
		made.append_array(one.map_points())
	if sluices != null:
		made.append_array(sluices.map_points())
	if winds != null:
		made.append_array(winds.map_points())
	if stalks != null:
		made.append_array(stalks.map_points())
	for band: Band in _last_ones():
		made.append({"at": band.foes[0].position if band.up() else band.spot, "kind": "last"})
	return made


## To one of the marks that the hero has been to, on foot in thought only.
func may_go() -> bool:
	return _game.hero.alive() and not _game.in_fight() and wager < 0


func go_to(i: int) -> void:
	if may_go() and my["marks"].has(i):
		_put_down(i)


func _put_down(i: int) -> void:
	_game.hero.position = _spot([layout["marks"][i]["at"][0], float(layout["marks"][i]["at"][1]) + 1.5])
	_game.hero.push = Vector3.ZERO
	_game.camera.jump_to(_game.hero.position)


## Where the hero wakes up after a defeat.
func wake_up() -> void:
	wager = -1
	my["down"] = true
	if my["at"] >= 0:
		_put_down(my["at"])
	else:
		_game.hero.position = _game.start_place()
	_game.hero.rise(1.0)
	_game.hud.toast("Somebody dragged you out of there.", PaperTheme.SEAL, 5.0)


## The numbers of the test, line by line.
func report() -> Array[PackedStringArray]:
	var spots: Vector2i = Vector2i.ZERO  # found and all
	var chests: Vector2i = Vector2i.ZERO
	var stones: Vector2i = Vector2i.ZERO
	for i: int in layout["spots"].size():
		var spot: Dictionary = layout["spots"][i]
		var kind: String = spot["act"].get("kind", "")
		if kind == "chest":
			chests += Vector2i(int(my["used"].has(i)), 1)
		elif kind == "blessing":
			stones += Vector2i(int(my["used"].has(i)), 1)
		if not spot.has("small") and not about["fixed"].any(func(one: Dictionary) -> bool: return one["piece"] == spot["piece"]):
			spots += Vector2i(int(has_seen(_spot(spot["at"]))), 1)
	var made: Array[PackedStringArray] = [
		["Time in here", clock(my["spent"])],
		[Words.say("To %s") % layout["marks"][int(about["goal"])]["name"], clock(my["there"]) if my["there"] > 0.0 else "–"],
		["Enemies", "%d / %d" % [felled_count(), _total]],
		["Open spots", "%d / %d" % [spots.x, spots.y]],
		["Chests opened", "%d / %d" % [chests.x, chests.y]],
		["Stones and shrines", "%d / %d" % [stones.x, stones.y]],
		["Ground seen", "%d%%" % roundi(seen_share() * 100.0)],
		["Pictures a second", "%d · %d ms" % [roundi(_stats.fps()), roundi(_stats.percentile(0.99))]]]
	if _total == 0:  # nobody to fight and nothing that a seed laid out
		made = made.filter(func(line: PackedStringArray) -> bool: return line[0] in ["Time in here", "Ground seen", "Pictures a second"])
	return made


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
