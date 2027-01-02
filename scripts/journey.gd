class_name Journey
extends Stage
## The game itself: a world of areas to walk through (see World), and runs through chains of rooms. Its plan is {} at home,
## {area, from} elsewhere in the world, and on a run
## {dungeon, seed, tier, players, past: [room, room, ...]}. Everybody keeps their own hero and finds their own things.
##
## For tests: auto=1 plays a new hero of school=qingyan (with xp=0) through dungeon=bamboo with seed=7 and tier=1, and prints RUN_RESULT.
## tell=1 prints where every button is, then BUTTONS, LESSON while one is under way, and FOES once there are some on a run; tools/first_steps.mjs plays by it.
## ground=7 lays out every zone from this seed. runs=4 goes on with the same hero, home=1 stays in the village, area=valley begins there and fights whoever roams it.

const SCENE_OPENS: float = 2.6
const ABOVE_THE_BOX: float = 1.5  ## metres that the camera looks below whoever speaks, so that the words do not cover them
const AFTER_TALK: float = 0.3  ## seconds in which one more press of A does not begin the talk again
const CLEARED: int = 90  ## the tide once a room is done
const DOOR_REACH: float = 1.5
## What an epiphany changes, on its card.
const PARTS: Dictionary[String, String] = {"basic": "攻", "strong": "强", "answer": "Perfect dash", "ultimate": "绝", "any": "Every attack", "dash": "闪", "swap": "换", "land": "轻功"}

var _was_in_fight: bool = false
var record: HeroRecord
var slot: int = 0  ## of the save; 0 is not saved
var fight: Encounter
var ledger: Ledger
var title: TitlePanel
var choice: ChoicePanel
var learned: LearnedPanel
var acting: Acting = Acting.new(self)
var talk: TalkPanel
var film: FilmPanel
var card: ChapterCard
var _noted: PackedStringArray = []  ## notes that the player has been told of
var _noted_for: HeroRecord
var _story_size: int = -1
var shop: ShopPanel
var board: BoardPanel  ## the notices with the bounties
var followers: Array[Follower] = []  ## who walks with this hero
var doors: Array[Dictionary] = []  ## what lies behind them, once the room is done
var epiphanies: PackedStringArray = []  ## what has come to this hero on the present journey
var bands: Array[Band] = []  ## the enemies that roam this area
const NEAR_THE_SCENE: float = 12.0  ## metres from what the camera looks at
const SEEN: float = 34.0  ## metres at which people are drawn

var zone: Roaming  ## only in a zone, see Zone
var bundle_at: Dictionary = {}  ## what was carried at the last safe place: {silver, pouch}, see _lose_the_bundle()
var _fell_to: int = -1  ## the number of the enemy who struck the hero last
var _level: int = 0  ## the last level that was seen, so that a new one is noticed wherever it comes from
var chances: int = 1  ## times that a lone hero gets up again
var spent: float = 0.0
var _banner: BannerPanel
var _at_door: float = 0.0
var _offers: Array[Callable] = []  ## finds still to be shown
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _log: Array[String] = []
var _teachers: Dictionary[String, Person] = {}  ## school -> its master, at home
var _quiet: float = 0.0  ## seconds without an open panel
var crowd: Crowd = null  ## those who live here and have nothing to say, or null
var _people: Dictionary[String, Person] = {}  ## who stands in this area, see World
var _finds: Dictionary[int, Node3D] = {}  ## what lies here to be picked up, see World
var _standing: String = ""  ## who and what is here, to notice when the story changes it
var _shelter: String = World.home()  ## the last peaceful area, where somebody brings a hero who was struck down
var _joins_next: bool = false  ## the hero is being changed on the way to a room of friends
var _may_leave: bool = false  ## everybody has stepped away from the exits since the party came here
var _board: Node3D
var _remedy_in: float = 0.0  ## until the next medicine
var _closed_in: float = 0.0  ## until a closed way may say again that it is closed
var _show_in: float = 0.9  ## seconds until the master shows a move, see _show_how()
var _set_out: Button  ## at home, so that nobody looks for enemies in the village
var _answered: float = -10.0  ## when a master last said that this is no place to fight
var _untouched: bool = true  ## in this room
var _praised: FormClock  ## the answer that was already counted as good practice
var _leapt: bool = false  ## has used 轻功 since the game was opened
var _hint_in: float = 0.0
var _tells: bool = false
var _tell_in: float = 0.0
var _scene: Array = []  ## the lines still to come, see "scenes" in data/world.json
var _eased: bool = false  ## see _stand_easy()
var _waited: int = 0  ## frames, see _still_come()
var _playing: String = ""  ## the scene whose lines these are
var _glance_back: float = 0.0  ## metres that it goes back for that, see "back" of a line
var _glance: Vector3 = Vector3.INF  ## what the camera looks at while they speak; whoever is near it is seen, too
var _opens: float = 1.0  ## how wide roofs and trees open for it
var _cloth: Node3D  ## of a shadow play, see "cloth" of an area
var _glance_on: String = ""  ## the person who speaks, as long as the camera goes with them
const AFTER_A_MOVE: float = 0.5  ## seconds between the end of a move and the scene that it leads to
const WAITS_FOR_MOVES: float = 6.0  ## whoever never stops striking gets the scene then
var _in_moves: float = 0.0  ## for how long the hero has been in the middle of moves
var _breath: float = 0.0  ## before the next scene, so that the last blow can be seen
var _stirred: bool = false  ## the story has moved, and the place has to follow
var _later: Array[Dictionary] = []  ## {left, call}
var _awake: float = 0.0  ## seconds in which the hero remembers everything
var _woke: bool = false  ## in this area
var _again: int = 0  ## runs that the bot still has to do


func _furnish() -> void:
	set_place(StyleData.place(World.area(World.home())["place"]))
	_place_people()
	hero.position = start_place()
	hero.rises = false
	hero.visible = false
	Events.hit_landed.connect(_on_hit)
	Events.felled.connect(_on_felled)
	Events.deed_done.connect(_on_deed)
	Events.thing_struck.connect(_on_thing)
	hero.acted.connect(_on_acted)
	Events.swapped.connect(_on_swapped)
	Events.parried.connect(func(hit: Dictionary) -> void:
		if hit["target"] == hero:
			did("perfect"))
	Story.names = _what_to_press


func _begin_play(options: Dictionary[String, String]) -> void:
	bot.skill = float(options.get("skill", "0.8"))
	_again = int(options.get("runs", "1")) - 1
	_tells = options.get("tell", "") == "1"
	if options.has("ground"):
		for id: String in StyleData.world()["areas"]:
			if World.is_zone(id):
				World.grounds[id] = int(options["ground"])
	for panel: Control in [BannerPanel.new(), ChoicePanel.new(), TalkPanel.new(), ShopPanel.new(self), BoardPanel.new(self), Ledger.new(self), LearnedPanel.new(self), TitlePanel.new(), FilmPanel.new(), ChapterCard.new()]:
		hud.add_child(panel)
		if panel is BannerPanel:
			_banner = panel
		elif panel is ChoicePanel:
			choice = panel
		elif panel is LearnedPanel:
			learned = panel
		elif panel is FilmPanel:
			film = panel
		elif panel is ChapterCard:
			card = panel
		elif panel is TalkPanel:
			talk = panel
			talk.hero = func() -> String: return Portrait.of_hero(record)
		elif panel is ShopPanel:
			shop = panel
		elif panel is BoardPanel:
			board = panel
		elif panel is Ledger:
			ledger = panel
		else:
			title = panel
	title.chosen.connect(_on_chosen)
	title.chosen.connect(func(_slot: int, _hero: HeroRecord) -> void:
		hud.party.visible = hud.party.visible or _joins_next
		_joins_next = false)
	hud.party.hero_now = func() -> String: return Words.say("%s, level %d") % [record.name, record.level()] if record != null and slot > 0 and not in_run() else ""
	Party.ended.connect(func(_why: String) -> void: _on_party_over.call_deferred())
	hud.party.wants_hero.connect(func() -> void:
		_joins_next = true
		leave_hero())
	title.chosen.connect(func(_slot: int, _hero: HeroRecord) -> void: _show_the_way())
	_set_out = Button.new()
	_set_out.theme = PaperTheme.make(24)
	_set_out.focus_mode = Control.FOCUS_NONE
	_set_out.pressed.connect(func() -> void:
		if not _turn_to():
			ledger.open("way"))
	hud.add_child(_set_out)
	hud.move_child(_set_out, 2)  # over the signs, under every screen
	PaperTheme.main(_set_out)
	title.wants_film.connect(film.start)
	film.ended.connect(func() -> void:
		if record != null and not title.visible and not record.story.ahead.is_empty() and record.story.ahead[0].begins_with("film:"):
			record.story.ahead.remove_at(0))
	card.covered.connect(_on_covered)
	title.wants_settings.connect(func(tab: String) -> void: hud.settings.open(tab))
	camera.jump_to(start_at)
	if auto_play:
		var made: HeroRecord = HeroRecord.begin("Bot", 0, options.get("school", "qingyan"))
		made.xp = float(options.get("xp", "0"))
		if World.has_area(options.get("area")):
			made.area = options["area"]
		_on_chosen(0, made)
		if options.get("home", "0") == "0" and not options.has("area") and options.get("room", "") == "":
			set_out(options.get("dungeon", "bamboo"), int(options.get("tier", "1")), int(options.get("seed", "7")))
	else:
		title.show_heroes()
	# To see that a hero travels: give=1 hands over the bot's hero as a file, load=<file> reads one and says who it is.
	if options.get("give", "") == "1" and record != null:
		record.take(Loot.roll(_rng, 3, 0.4, "", record.families()))
		print("HERO_GIVEN ", hash(Saves.write(record)))
		Saves.give_file(self, record)
	if options.has("load") and not OS.has_feature("web"):
		var read: HeroRecord = Saves.read(FileAccess.get_file_as_string(options["load"]))
		print("HERO_READ ", hash(Saves.write(read)) if read != null else 0, " %s, level %d" % [read.name, read.level()] if read != null else "")
	# For pictures: page=new, view, controls, touch, credits, self, points, arts, gear, schools or way.
	if options.get("page", "") == "new":
		title._make(1)
		title.visible = true
	elif SettingsPanel.TABS.has(options.get("page", "")):
		hud.settings.open(options["page"])
	elif options.has("page"):
		for i: int in 5:
			record.take(Loot.roll(_rng, 3, 0.4, "", record.families()))
		record.pages["gudeng"] = 2
		ledger.open(options["page"])


func _on_chosen(place_of_save: int, chosen: HeroRecord) -> void:
	learned.close()
	slot = place_of_save
	record = chosen
	_level = record.level()
	_bring_the_bundle_back()
	_feel_safe()
	World.take_up_lessons(record.area, record)
	Party.look = record.look
	if slot > 0:
		Settings.keep("name", record.name)
	hero.visible = true
	wear_record()
	hero.rise()
	hero.qi = hero.most_qi
	if record.points_left() > 0:
		hud.toast(Words.say("属性: %d points to spend, in your book.") % record.points_left(), PaperTheme.SEAL, 6.0)
	for id: String in record.in_use():
		if not record.ways_unpicked(id).is_empty():
			hud.toast(Words.say("%s: a 变招 to choose, in your book.") % Screen.art_name(id), PaperTheme.SEAL, 6.0)
	if shared.keeps() and (place == 0 or not in_run() and area() != record.area and Party.friends().is_empty()):
		walk_to(record.area)
	else:
		if World.is_zone(area()) and zone == null:
			zone = Roaming.new(self, area())
		_arrived()


## The village is peaceful. Who has never been on the road is shown it at once.
func _show_the_way() -> void:
	if record.count == 0 and not record.opening() and record.area == World.home() and not in_run() and shared.keeps():
		ledger.open("way")


## The hero in the fight becomes what the record says.
func wear_record() -> void:
	hero.lay_down(record.unarmed())
	if not record.in_hands().is_empty() and Array(record.in_hands()) != hero.styles.map(func(style: Dictionary) -> String: return style["id"]):
		hero.slot = 0 if not record.lent.is_empty() else hero.slot
		hero.take_up(record.in_hands())
	hero.appearance = record.appearance
	hero.shown = Appearance.shown(record.worn, record.weapon_for(record.place_of(hero.slot)))
	hero.learn(_build(), record.life(record.place_of(hero.slot)))
	present()


## The weapon of the other hand comes into use, with its own numbers, stones and colour. Friends hear of it with the next change.
func _on_swapped(who: Fighter) -> void:
	if who == hero:
		did("swap")
	if who != hero or record == null or not record.lent.is_empty() or record.weapon_for(0) == record.weapon_for(1):
		return
	var place_now: int = record.place_of(hero.slot)
	hero.change_numbers(_build(), record.life(place_now))
	hero.dress_up(record.appearance, Appearance.shown(record.worn, record.weapon_for(place_now)))


func _build() -> Build:
	var made: Build = record.build(record.place_of(hero.slot))
	made.epiphanies = epiphanies + made.epiphanies
	if zone != null:
		var blessings: Dictionary[String, float] = zone.extra()
		for key: String in blessings:
			made.extra[key] = made.extra.get(key, 0.0) + blessings[key]
	if _awake > 0.0:
		for id: String in record.in_hands():
			made.style_tiers[id] = Build.TOP
		made.extra["damage"] = made.extra.get("damage", 0.0) + 0.6
	return made


func save() -> void:
	if slot > 0:
		Saves.store(slot, record)


## The masters stand in the village and wait for pupils.
func _place_people() -> void:
	_teachers.clear()
	_people.clear()
	_finds.clear()
	_board = null
	crowd = null
	if record != null and not in_run() and World.area(area()).has("crowd"):
		crowd = Crowd.new(World.area(area())["crowd"], record)
		scenery.add_child(crowd)
	var hangs: Dictionary = World.area(area()).get("cloth", {}) if record != null and not in_run() else {}
	_cloth = Place.shadow_cloth() if not hangs.is_empty() and Story.all_hold(hangs["if"], record) else null
	if _cloth != null:
		scenery.add_child(_cloth)
		_cloth.position = Fighter.land.footing(Terrain.pair(hangs["at"]), Fighter.land.low)
	_standing = _cast()
	for id: String in (World.people_in(area(), record) if record != null else [] as Array[String]):
		var who: Dictionary = World.person(id)
		var there: Dictionary = World.place_of(id, record)
		var body: Person = Person.new(who["body"], who.get("weapon", ""))
		scenery.add_child(body)
		body.scale = Vector3.ONE * float(who.get("size", 1.0))
		if who.has("look") or who.has("figure"):
			body.dress(Appearance.of_person(who), Appearance.worn_by(who), Color("#4f8a72" if who.has("dye") else "#8d8a80"))
		var clip: String = there.get("clip", who.get("ease", who.get("clip", "idle")) if there.get("stays", false) else who.get("clip", "idle"))
		body.position = Person.place_for(clip, Terrain.pair(there["at"]), there.get("high", false))
		body.rotation.y = deg_to_rad(float(there.get("turn", 0.0)))
		body.live(clip, 0.0, 1.0, there.get("seat", "stool"))
		if there.has("carries"):
			body.carry(there["carries"])
		if who.has("wears"):
			body.put_on(who["wears"])
		_people[id] = body
	if not in_run() and World.area(area()).has("board"):
		var about: Dictionary = World.area(area())["board"]
		_board = Place.notices()
		scenery.add_child(_board)
		_board.position = Fighter.land.footing(Terrain.pair(about["at"]), Fighter.land.low)
		_board.rotation.y = deg_to_rad(float(about.get("turn", 0.0)))
	var finds: Dictionary[int, Dictionary] = {}
	if record != null and not in_run():
		finds = World.finds_in(area(), record)
	for i: int in finds:
		var lies: Node3D = Place.single(finds[i]["prop"])
		scenery.add_child(lies)
		lies.position = Fighter.land.footing(Terrain.pair(finds[i]["at"]), Fighter.land.low)
		_finds[i] = lies
	var spots: Dictionary = StyleData.place(World.area(area())["place"]).get("teachers", {})
	for id: String in spots:
		var about: Dictionary = StyleData.enemies()["master_" + id]
		var one: Person = Person.new(about["body"])
		scenery.add_child(one)
		if about.has("person"):
			one.dress(Appearance.of_person(World.person(about["person"])), Appearance.worn_by(World.person(about["person"])), Color("#8d8a80"))
		one.wield(StyleData.load_style(about["style"]).get("weapon", {}).get("model", ""))
		one.position = Vector3(spots[id][0], 0, spots[id][1])
		one.rotation.y = deg_to_rad(spots[id][2])
		one.play(StyleData.load_style(about["style"])["stance"])
		_teachers[id] = one


## Who and what is here for this hero now, in one text.
func _cast() -> String:
	if record == null or in_run():
		return ""
	return str(World.people_in(area(), record).map(func(id: String) -> Array: return [id, World.place_of(id, record)["at"]]), World.finds_in(area(), record).keys(), record.story.led(), World.company(area(), record))


## The master that the hero stands before, or "".
func teacher_near() -> String:
	for id: String in _teachers:
		if _teachers[id].position.distance_to(hero.position) < 2.4:
			return id
	return ""


func start_means() -> String:
	return "the hero's book"


func leaving() -> String:
	if record == null:
		return ""
	return "Your hero is saved. This run ends, but what you found and practised stays yours." if in_run() else "Your hero is saved."


func put_away() -> void:
	if record != null:
		save()
	super()


func leave_hero() -> void:
	save()
	_playing = ""
	_scene.clear()
	talk.hush()
	learned.close()
	_awake = 0.0
	_send_followers_away()
	record = null
	hero.visible = false
	title.show_heroes()


# --- Where the party is

## The area of the world that the party is in, or set out from.
func area() -> String:
	return plan.get("area", World.home())


func walk_to(id: String, from: String = "") -> void:
	shared.travel(World.plan_to(id, from, clampi(Party.members.size(), 1, Party.PLAYERS)))


func in_run() -> bool:
	return plan.has("dungeon")


func may_change() -> bool:
	return not in_fight() if not in_run() else tide >= CLEARED or tide < 0


## A band of this area has noticed somebody.
func in_fight() -> bool:
	return bands.any(func(band: Band) -> bool: return band.mood == Band.Mood.FIGHT)


func band_of(foe: Fighter) -> Band:
	for band: Band in bands:
		if band.foes.has(foe):
			return band
	return null


## How hard it is where this enemy is.
func _tier_of(foe: Fighter) -> int:
	if in_run():
		return plan["tier"]
	var band: Band = band_of(foe)
	return band.tier if band != null else 1


func set_out(dungeon: String, tier: int, run_seed: int = randi() % 1000000) -> void:
	shared.travel({"dungeon": dungeon, "seed": run_seed, "tier": tier, "players": maxi(Party.members.size(), 1), "past": [RunPlan.first(run_seed, StyleData.dungeons()[dungeon])]})


## Back to where the hero was before the run.
func go_home() -> void:
	walk_to(record.area if record != null else World.home())


## A plan from another game must make sense before anything is built from it.
static func makes_sense(about: Dictionary) -> bool:
	if about.is_empty():
		return true
	if about.has("area"):
		return World.makes_sense(about)
	if not about.get("dungeon") is String or not StyleData.dungeons().has(about["dungeon"]) or not about.get("seed") is int or not about.get("tier") is int \
			or not about.get("players") is int or not about.get("past") is Array or about["past"].is_empty() or about["past"].size() > 20:
		return false
	return about["past"].all(func(room: Variant) -> bool:
		return _is_room(room))


static func _is_room(one: Variant) -> bool:
	if not one is Dictionary or not one.get("room") is String:
		return false
	return RunPlan.KINDS.has(one.get("kind")) and RunPlan.REWARDS.has(one.get("reward")) and one["room"].is_valid_identifier() and FileAccess.file_exists("res://data/places/%s.json" % one["room"])


func room() -> Dictionary:
	return plan["past"][-1]


func dungeon() -> Dictionary:
	return StyleData.dungeons()[plan["dungeon"]]


func go(new_place: int, new_plan: Dictionary) -> void:
	if not makes_sense(new_plan):
		return
	if choice != null:
		_finish_offers()
	if _playing != "":
		_end_scene()
	_later.clear()
	_woke = false
	var was_out: bool = in_run()
	super(new_place, new_plan)
	clear_foes()
	if zone != null:
		zone.leave()
	bands.clear()
	zone = null
	_send_followers_away()
	tide = 0
	fight = null
	_untouched = true
	doors.clear()
	_teachers.clear()  # they go with the scenery
	_people.clear()
	crowd = null
	_finds.clear()
	_may_leave = false
	if shop != null:
		shop.close()
		board.close()
	if talk != null:
		talk.cancel()
	_at_door = 0.0
	if _banner != null:
		_banner.hide()
	if ledger != null:
		ledger.close()
	if not in_run() or plan["past"].size() == 1:
		_forget()
	if not in_run():
		if record != null and was_out:
			record.meal = ""
			wear_record()
		if record != null and World.peaceful(area()):
			record.used = 0
			_feel_safe()
		if plan.has("ground"):
			World.grounds[area()] = plan["ground"]
		set_place(StyleData.place(World.area(area())["place"]))
		start_at = Fighter.land.footing(World.arrival(plan), Fighter.land.low)
		camera.jump_to(start_at)
		_place_bands()
		if record != null and hero.visible and not hero.alive():
			hud.toast("Somebody found you on the road and brought you here.", PaperTheme.SEAL, 7.0)
		_arrive(1.0)
		_arrived()
		return
	if not was_out or plan["past"].size() == 1:
		chances = 1
		spent = 0.0
		if record != null:
			record.set_off()
			if was_out and record.meal != "":
				record.meals_over += 1
				if record.meals_over >= int(Craft.about(record.meal).get("lasts", 1)):
					record.meal = ""
				wear_record()
	var step: int = plan["past"].size() - 1
	var tier: int = clampi(plan["tier"], 1, 5)
	set_place(StyleData.place(room()["room"]))
	var spots: PackedVector3Array = []
	for one: Array in StyleData.place(room()["room"]).get("spots", []):
		spots.append(Vector3(one[0], one[2] if one.size() > 2 else 0.0, one[1]))
	fight = Encounter.plan(RunPlan.waves(plan["seed"], step, dungeon(), room()["kind"], tier), hash([plan["seed"], step]), clampi(plan["players"], 1, Party.PLAYERS),
			Encounter.LEVELS[tier - 1], start_at, spots)
	fight.tier = tier
	put_foes(fight.foes)
	_arrive(1.0 if step == 0 else 0.0)
	var about: Dictionary = StyleData.place(room()["room"])
	hud.announce(about["name"])
	if record != null and record.count == 1 and step == 0:
		for line: String in first_lesson():
			hud.toast(line, PaperTheme.INK, 14.0)
		_hint_in = 14.0  # one thing at a time


## Everybody builds all bands; the keeper knows which of them are here now.
func _place_bands() -> void:
	if World.peaceful(area()):
		_shelter = area()
	if record != null:
		World.take_up_lessons(area(), record)
	var all: Array[Foe] = []
	var sleeps: bool = World.is_zone(area())
	var count: int = 0
	for i: int in World.area(area()).get("bands", []).size():
		var about: Dictionary = World.area(area())["bands"][i]
		var band: Band = Band.make(about, clampi(int(plan.get("players", 1)), 1, Party.PLAYERS), sleeps, count)
		count += band.kinds.size()
		band.gone = record == null or not World.roams(area(), i, record)
		bands.append(band)
		all.append_array(band.foes)
	put_foes(all)
	if sleeps and record != null:
		zone = Roaming.new(self, area())


## One more enemy of a band that is making itself up.
func add_foe(foe: Foe) -> void:
	_put_foe(foe)
	for one: Follower in followers:
		if not one.fights:
			foe.foes.append(one)
	shared.meet(foe)


func missing(number: int) -> void:
	for band: Band in bands:
		if zone != null and band.about.has("hidden") and number >= band.first and number < band.first + band.kinds.size():
			band.sprung = true


func on_death(number: int) -> void:
	if zone == null:
		return
	if number == int(record.bundle.get("number", -1)) and _has_the_bundle(number):
		_win_the_bundle()
	for band: Band in bands:
		if band.lose(number) and band.foes.is_empty():  # friends did it, out of sight
			band.gone = true
			World.beat(area(), bands.find(band), record)
		elif band.gone and band.about.has("flees") and not shared.keeps() and band.up():  # it got away
			take_away(band.scatter())


func all_fallen() -> PackedInt32Array:
	var made: PackedInt32Array = []
	if zone != null:
		for band: Band in bands:
			for i: int in band.kinds.size():
				if band.gone or band.fallen.has(i):
					made.append(band.first + i)
	return made


func _move_bands(delta: float) -> void:
	var heroes: Array[Fighter] = everyone.filter(func(who: Fighter) -> bool: return not who is Foe)
	if zone != null:
		zone.tick(delta)
	if in_fight() != _was_in_fight:
		_was_in_fight = not _was_in_fight
		hero.given_leap = _was_in_fight
	for band: Band in bands:
		if not band.here:
			continue
		band.holds = _in_lesson() or band.about.has("waits") and Story.all_hold(band.about["waits"], record)
		band.tick(delta, heroes, shared.keeps(), nearest)
	if auto_play and not bands.is_empty():
		bot.errand = _errands()[int(now / 12.0) % _errands().size()]
	_watch_the_hero()
	if not Party.together() and not hero.alive() and hero.state_ms > 1500.0:
		all_down()


## Where a hero who plays by itself goes: in a zone to the groups near the way in, so that all games of a party go to the same.
func _errands() -> Array:
	if zone == null:
		return bands.map(func(band: Band) -> Vector3: return band.spot)
	if bands.all(func(band: Band) -> bool: return World.is_extra(band.about)):
		return [hero.position]
	var made: Array = bands.filter(func(band: Band) -> bool: return not World.is_extra(band.about)).map(func(band: Band) -> Vector3: return band.spot)
	var start: Vector3 = Roaming._spot(zone.layout["start"])
	made.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(start) < b.distance_squared_to(start))
	return made


## The last of a band has fallen: each player gets something of their own.
func _on_band_beaten(band: Band) -> void:
	if band.paid or band.up():
		return
	band.paid = true
	World.beat(area(), bands.find(band), record)
	if zone != null:
		zone.beaten(band)
	var pays: Callable = func() -> void: _after_talk(record.story.act(band.about.get("gives", []), record))
	if band.foes.any(func(foe: Foe) -> bool: return foe.about.get("yields", false)):
		_later.append({"left": Foe.YIELDS_MS / 1000.0, "call": pays})
	else:
		pays.call()
	_tell_news(Bounties.happened("band", area(), record))
	save()


## The story may bring enemies to where the hero is already, or keep them away.
func _call_bands() -> void:
	for i: int in bands.size():
		if bands[i].mood == Band.Mood.AWAY and not bands[i].up():
			bands[i].gone = not World.roams(area(), i, record)


## The road is over, and with it what it taught.
func _forget() -> void:
	if epiphanies.is_empty():
		return
	epiphanies = []
	if record != null:
		wear_record()


## The hero of this game is somewhere in the world, and their own story knows it.
func _arrived() -> void:
	if in_run() or record == null:
		return
	if World.in_opening(area()) == record.opening() and shared.keeps():  # guests keep their own place, which may be chapters away
		record.area = area()
	_tell_news(record.story.happened("visit", area(), record))
	_place_people_anew()
	if area() != World.home():
		hud.announce(World.area(area())["name"])
	save()


## Who is here may change with the story.
func _place_people_anew() -> void:
	var before: Dictionary[String, Vector3] = {}
	for id: String in _people:
		before[id] = _people[id].position
	for one: Node in _people.values() + _teachers.values() + _finds.values() + ([_board] if _board != null else []) + ([crowd] if crowd != null else []) + ([_cloth] if _cloth != null else []):
		one.queue_free()
	_place_people()
	_call_followers(before)


## Those who walk along stand beside the hero, or set out from where they stood just now.
func _call_followers(before: Dictionary[String, Vector3]) -> void:
	var led: PackedStringArray = record.story.led() + World.company(area(), record)
	for one: Follower in followers.duplicate():
		if not led.has(one.id):
			_send_away(one)
	for id: String in led:
		if followers.any(func(one: Follower) -> bool: return one.id == id):
			continue
		var one: Follower = Follower.new(id, 120.0 + 6.0 * record.level(), 0.2 if id == "shu" and record.story.flags.has("shoes_given") else 0.0)
		add_child(one)
		one.position = before.get(id, Fighter.land.footing(Fighter.flat(hero.position) + Vector2(1.2, 0.8), hero.position.y))
		followers.append(one)
		everyone.append(one)
		if one.fights:
			one.foes = hero.foes
			one.struck.connect(_on_struck)
			continue
		for foe: Foe in foes:
			foe.foes.append(one)


func _send_followers_away() -> void:
	for one: Follower in followers.duplicate():
		_send_away(one)


func _send_away(one: Follower) -> void:
	followers.erase(one)
	everyone.erase(one)
	for foe: Foe in foes:
		foe.foes.erase(one)
	one.queue_free()


func _in_the_way() -> Array[Fighter]:
	var made: Array[Fighter] = [hero]
	made.append_array(followers.filter(func(one: Follower) -> bool: return not one.fights))
	if zone != null:
		for one: SetPiece in zone.plays:
			made.append_array(one.in_the_way())
	return made


## Friends do not see who walks with this hero, so in a party enemies go for heroes only.
func nearest(foe: Foe) -> Fighter:
	var wanted: Fighter = zone.wanted(foe) if zone != null else null
	if wanted != null:
		return wanted
	if followers.is_empty() or not Party.together():
		for one: Follower in followers:
			if one.guards > 0.0 and foe.position.distance_to(one.position) < 7.0:
				return one
		return super(foe)
	var kept: Array[Fighter] = foe.foes
	foe.foes = kept.filter(func(who: Fighter) -> bool: return not who is Follower)
	var found: Fighter = super(foe)
	foe.foes = kept
	return found


func _lead_followers(delta: float) -> void:
	for one: Follower in followers.duplicate():
		if one.fights:
			var near: Foe = _enemy_near(one) if not Party.together() else null
			if one.steps_in(hero, _enemy_near(hero) if near != null else null, delta):
				hud.toast(Words.say("%s steps in front of you.") % World.person(one.id)["name"], PaperTheme.GOOD, 4.0)
			one.stand_by(hero, near, 1.0 if followers.find(one) % 2 == 0 else -1.0, delta)
			one.advance(delta, now, camera.basis.z)
			continue
		var danger: Vector3 = Vector3.INF
		for band: Band in bands:
			for foe: Foe in band.foes:
				if band.mood == Band.Mood.FIGHT and foe.alive() and foe.position.distance_to(one.position) < minf(9.0, danger.distance_to(one.position)):
					danger = foe.position
		one.follow(hero, danger, delta)
		one.advance(delta, now, camera.basis.z)
		if not one.alive() and one.state_ms > 1800.0:
			record.story.leave_behind(one.id)
			hud.toast(Words.say("%s was hurt and went back. Fetch them where you met.") % World.person(one.id)["name"], PaperTheme.SEAL, 7.0)
			_place_people_anew()
			save()


## Whom a companion goes for: the nearest of a group that is fighting.
func _enemy_near(who: Fighter) -> Foe:
	var found: Foe = null
	for band: Band in bands:
		if band.mood == Band.Mood.FIGHT:
			for foe: Foe in band.foes:
				if foe.alive() and (found == null or foe.position.distance_to(who.position) < found.position.distance_to(who.position)):
					found = foe
	return found


func _tell_news(news: PackedStringArray) -> void:
	var now_to_do: String = lesson()
	for line: String in news:
		if hud.is_gain(line):
			hud.gain(line)
		elif line != now_to_do:
			hud.toast(line, PaperTheme.SEAL, 6.0)


# --- Scenes and lessons

## The hero has done what a button does. Lessons wait for it, see the goal "do" in Story.
func did(what: String) -> void:
	if zone != null:
		for one: SetPiece in zone.plays:
			one.did(what)
	if record != null:
		_moved(record.story.happened("do", what, record))


func _moved(news: PackedStringArray) -> void:
	_tell_news(news)
	_stirred = _stirred or not news.is_empty()


func _on_acted(what: String, id: String, _dash: float) -> void:
	if what != "move":
		did(what)
		return
	match Ways.part(hero.style(), id):
		"basic":
			did("strike")
			if id == Kit.chain(hero.style(), hero.tier())[-1]:
				did("chain")
		"":
			pass
		var part:
			did(part)


## For the text of a lesson, such as "{strong}: the strong blow".
static func _what_to_press(what: String) -> String:
	match what:
		"move":
			return Words.say("the left thumb") if Settings.on_touch else Words.say("left stick") if Settings.on_pad else "WASD"
		"talk":
			return Words.say("the dark button above") if Settings.on_touch else "A" if Settings.on_pad else "C"
	return Settings.label(what)


func lesson() -> String:
	if record == null or in_run() or record.opening() != World.in_opening(area()):
		return ""
	if record.opening():
		return record.story.step_text(World.opening()["task"])
	if _lesson_now() != "":
		return record.story.step_text(_lesson_now())
	return zone.lesson() if zone != null else ""


## A task that teaches ("lesson") tells its steps like the prologue, and no enemy comes near before it is over.
func _lesson_now() -> String:
	for id: String in (record.story.tasks if record != null else {} as Dictionary[String, Dictionary]):
		if World.task(id).get("lesson", false) and World.task(id).get("area", "") == area():
			return id
	return ""


func _in_lesson() -> bool:
	return not auto_play and not Party.together() and _lesson_now() != ""


## The master does it once before the pupil has to, see "shows" in a step.
func _show_how(delta: float) -> void:
	var id: String = _lesson_now()
	var step: Dictionary = World.task(id)["steps"][int(record.story.tasks[id]["step"])] if id != "" else {}
	if not step.has("shows") or followers.is_empty():
		_show_in = 0.9
		return
	_show_in -= delta
	if _show_in <= 0.0 and followers[0].show_strong(hero):
		_show_in = 9.0


## A move counts for the story as soon as it begins, but nothing may cover it before it is over and what it threw has landed.
func _let_the_move_end(delta: float) -> void:
	if not hero.state in [FightState.Kind.ATTACK, FightState.Kind.DODGE, FightState.Kind.LEAP] and not missiles.busy():
		_in_moves = 0.0
		return
	_in_moves += delta
	if _in_moves < WAITS_FOR_MOVES and not auto_play:
		_breath = maxf(_breath, AFTER_A_MOVE)


## What the story still wants to show comes when nothing else is open.
func _go_ahead() -> void:
	_look_at_notes()
	if record == null or in_run() or record.story.ahead.is_empty() or _playing != "" or _breath > 0.0 or not _later.is_empty() or title.visible or choice.open() or hud.busy() or not hero.alive():
		return
	if record.opening() and not World.in_opening(area()):
		return  # in somebody else's world; the own prologue waits
	var next: String = record.story.ahead[0]
	if next.begins_with("film:"):
		film.start(next.get_slice(":", 1))
		return
	if next.begins_with("card:"):
		if auto_play:
			record.story.ahead.remove_at(0)
		else:
			card.show_chapter(next.get_slice(":", 1))
		return
	if next == "choose:gear":
		_offer_gear(_good_pieces(), next)
		return
	if auto_play:  # nobody is there to read
		_playing = next.get_slice(":", 1)
		_end_scene()
		return
	if next.begins_with("scene:"):
		if _still_come(next.get_slice(":", 1)):
			return
		_playing = next.get_slice(":", 1)
		_scene = World.scene(_playing)["lines"].duplicate()
		_next_line()
		return
	record.story.ahead.remove_at(0)
	_story_leads_to(next.get_slice(":", 1))


## The keeper takes everybody along. A guest's own story only remembers the place for later.
func _story_leads_to(id: String) -> void:
	if shared.keeps():
		walk_to(id)
	elif record.opening() == World.in_opening(id):
		record.area = id


## Alone again, whoever was a guest goes back to where their own story is.
func _on_party_over() -> void:
	if record != null and not in_run() and area() != record.area and not Party.together():
		walk_to(record.area)


## Something new that does not add up is written down, see Notes.
func _look_at_notes() -> void:
	if record == null or _story_size == record.story.flags.size() + record.story.done.size():
		return
	_story_size = record.story.flags.size() + record.story.done.size()
	var now_known: PackedStringArray = Notes.ids(record)
	for note: Dictionary in Notes.of(record):
		if not _noted.has(note["id"]) and _noted_for == record:
			hud.toast(Words.say("Noted: %s") % note["head"], PaperTheme.INK, 5.0)
	_noted = now_known
	_noted_for = record


## A new art gets a page of its own as soon as nothing else is open and no fight goes on. In the book it comes at once.
func _tell_of_arts() -> void:
	if record.untold.is_empty() or title == null:
		return
	if auto_play:
		record.untold.clear()
		return
	if learned.visible or title.visible or talk.open() or choice.open() or film.visible or card.visible or hud.settings.visible or in_run() or in_fight() or not hero.alive():
		return
	var id: String = record.untold[0]
	record.untold.remove_at(0)
	if not record.art(id).is_empty():
		learned.show_art(id)


## Behind the page of a new chapter the hero is brought to where it begins.
func _on_covered() -> void:
	if record == null or record.story.ahead.is_empty() or not record.story.ahead[0].begins_with("card:"):
		return
	record.story.ahead.remove_at(0)
	if not record.story.ahead.is_empty() and record.story.ahead[0].begins_with("go:"):
		_story_leads_to(record.story.ahead[0].get_slice(":", 1))
		record.story.ahead.remove_at(0)


## A scene that looks at a place waits until those who belong there have come, but not for long.
func _still_come(id: String) -> bool:
	var spots: Array = World.scene(id)["lines"].filter(func(line: Dictionary) -> bool: return line.has("at")).map(func(line: Dictionary) -> Vector2: return Terrain.pair(line["at"]))
	var late: bool = zone != null and bands.any(func(band: Band) -> bool: return not band.gone and not band.about.has("hidden") and (not band.here or not band.up()) and zone.wakes(band) and spots.any(func(at: Vector2) -> bool: return at.distance_to(Fighter.flat(band.spot)) < NEAR_THE_SCENE))
	_waited = _waited + 1 if late else 0
	if late and _waited < 90:
		return true
	_waited = 0
	return false


## While a scene has stopped the game, heroes and companions lower their weapons, and everybody goes on breathing.
func _stand_easy(delta: float) -> void:
	var now_on: bool = _playing != "" and talk.open() and rests()
	if now_on != _eased:
		_eased = now_on
		for who: Fighter in everyone:
			if not who is Foe and who.alive() and who.state == FightState.Kind.FREE and who.leap == null:
				who.play(who.easy() if now_on else who.stance(), 0.25)
	if now_on:
		for who: Fighter in everyone:
			if who.leap == null:
				who.tick(delta)
		for one: SetPiece in (zone.plays if zone != null else [] as Array[SetPiece]):
			one.breathe(delta)


## The last line of a scene is being told.
func scene_ends() -> bool:
	return _playing != "" and _scene.is_empty()


func _next_line() -> void:
	if _scene.is_empty():
		_end_scene()
		return
	var line: Dictionary = _scene.pop_front()
	if not Story.all_hold(line.get("if", []), record):
		_next_line()
		return
	_glance_back = float(line.get("back", 0.0))
	_glance_on = line["who"] if not line.has("at") and _people.has(line["who"]) else ""
	if line.has("at"):
		_glance = Fighter.land.footing(Terrain.pair(line["at"]), Fighter.land.low)
	elif _people.has(line["who"]):
		_glance = _between(_people[line["who"]])
	elif line["who"] != Story.ME or Fighter.flat(_glance).distance_to(Fighter.flat(hero.position)) > Acting.HEARS:  # an answer of the hero does not turn the camera away
		_glance = Vector3.INF
		for one: SetPiece in (zone.plays if zone != null else [] as Array[SetPiece]):
			if one.looks_at(_playing) != Vector3.INF:
				_glance = one.looks_at(_playing)
	var who: String = line["who"] if line["who"] in ["", Story.ME] else World.person(line["who"])["name"]
	var answers: Dictionary[String, Callable] = {}
	for one: Dictionary in line.get("answers", []):
		if not Story.all_hold(one.get("if", []), record):
			continue
		answers[one["text"]] = func() -> void:
			_tell_news(record.story.act(one.get("then", []), record))
			talk.hush()
			if one.has("reply"):
				_say_all(who, _pages_of(one["reply"]), {}, _next_line)
			else:
				_next_line()
	_page(who, line["text"], answers, _next_line)
	acting.line(line["who"], line.get("acts", []))


## Both who speak, when they stand together; else whoever speaks.
func _between(who: Person) -> Vector3:
	return (who.position + hero.position) * 0.5 if who.position.distance_to(hero.position) < Acting.HEARS else who.position


func _end_scene() -> void:
	var ended: String = _playing
	_playing = ""
	_scene.clear()
	_glance = Vector3.INF
	acting.end()
	var i: int = record.story.ahead.find("scene:" + ended)
	if i >= 0:
		record.story.ahead.remove_at(i)
	_after_talk(record.story.act(World.scene(ended).get("then", []), record))


func steps_back() -> float:
	if in_run() or record == null:
		return 0.0
	if zone != null and zone.steps_back() > 0.0:
		return zone.steps_back()
	return float(World.area(area()).get("back", 0.0))


func light() -> Color:
	var shade: Color = zone.shade() if zone != null else Color.WHITE
	return Color(str(World.area(area())["light"])) * shade if not in_run() and World.area(area()).has("light") else Color.WHITE


## For a short while the hands know everything they ever knew.
func _remember(seconds_of_it: float) -> void:
	_woke = true
	_awake = seconds_of_it
	if not hero.alive():
		hero.rise()
	wear_record()
	hero.health = hero.most_health
	hero.qi = hero.most_qi
	hero.posture.value = 0.0
	for style: Dictionary in hero.styles:
		for button: String in ["strong", "ultimate"]:
			hero.kit.ready(style, button)
	hero.show_art("perfect", hero.position, hero.facing(), 2.4)
	impact.sound.play("burst")
	hud.announce("Your hands remember", "You never learned this. You only do it.")


## Where a band asks for it, a hero who would lose remembers.
func _watch_the_hero() -> void:
	if not World.in_opening(area()) or record == null:
		return
	for band: Band in bands:
		if band.about.has("wakes") and band.mood == Band.Mood.FIGHT and not _woke and (hero.health < hero.most_health * 0.35 or band.foes.any(func(foe: Foe) -> bool: return foe.phase > 1)):
			_remember(float(band.about["wakes"]))
	for band: Band in bands:
		if band.about.has("until"):
			var over: bool = Story.all_hold(band.about["until"], record)
			for foe: Foe in band.foes:
				foe.spared = not over


## In the prologue nobody is sent back: whoever falls gets up where they lie.
func start_again() -> void:
	if zone != null:
		if not hero.alive():
			_lose_the_bundle()
			zone.wake_up()
	elif not in_run() and World.in_opening(area()) and not hero.alive():
		hero.rise(0.8)
		hud.toast("You get up again. Nobody laughs.", PaperTheme.SEAL, 5.0)


# --- People, exits and gates

func person_near() -> String:
	for id: String in _people:
		var there: Dictionary = World.place_of(id, record)
		var gap: Vector3 = _people[id].position - hero.position
		if (gap.length() < 2.4 or there.has("high") and Fighter.flat(gap).length() < 2.6) and not there.get("mute", false):
			return id
	return ""


func gate_near() -> String:
	for one: Dictionary in ([] if in_run() else World.area(area()).get("gates", [])):
		if Fighter.land.footing(Terrain.pair(one["at"]), Fighter.land.low).distance_to(hero.position) < 2.4 and Story.all_hold(one.get("needs", []), record):
			return _dungeon_of(one)
	return ""


## "trial_own" is the duel with the own master.
func _dungeon_of(gate: Dictionary) -> String:
	return str(gate["dungeon"]).replace("trial_own", "trial_" + record.school())


## Turns to whoever or whatever is near. False when there is nothing.
func _turn_to() -> bool:
	var there: Dictionary = nearby()
	if there.is_empty():
		return false
	(there["call"] as Callable).call()
	return true


func find_near() -> int:
	for i: int in _finds:
		if _finds[i].position.distance_to(hero.position) < 1.9:
			return i
	return -1


func pick_up(index: int) -> void:
	var find: Dictionary = World.find(area(), index)
	record.story.flags.append(World.found(area(), index))
	_after_talk(record.story.act(["learn:" + str(find["art"]) if find.has("art") else "stuff:" + str(find["stuff"]) if find.has("stuff") else "item:" + str(find["thing"])], record))


func speak_to(id: String) -> void:
	var part: Dictionary = World.words_of(id, record)
	var answers: Dictionary[String, Callable] = {}
	for one: Dictionary in part.get("answers", []):
		answers[one["text"]] = _answer.bind(id, one)
	if not Shop.about(id).is_empty():
		if answers.is_empty() and _has_news(id):  # what a task waits for comes before trade
			answers["Go on"] = talk.cancel
		answers["Show me what you have."] = _trade.bind(id)
		if answers.size() == 1:
			answers["Farewell."] = talk.cancel
	if part.get("answers", []).is_empty() and part.get("then", []).is_empty() and World.person(id).has("teaches") and record.is_member(World.person(id)["teaches"]) and World.place_of(id, record).get("area", "") == "library":
		answers["Teach me something."] = func() -> void:
			talk.cancel()
			ledger.open("schools")
		answers["That's all for now."] = talk.cancel
	_people[id].look_at(Vector3(hero.position.x, _people[id].position.y, hero.position.z), Vector3.UP, true)
	acting.line(id)
	_say_all(World.person(id)["name"], _pages_of(part["text"]), answers, _heard_out.bind(id, part) if part.get("answers", []).is_empty() else Callable())


## A longer speech comes page by page, and the answers with its last one.
## See _page for what stands in front of a page.
func _say_all(who: String, pages: Array, answers: Dictionary[String, Callable] = {}, closing: Callable = Callable()) -> void:
	var text: String = str(pages[0])
	if pages.size() > 1:
		_page(who, text, {}, _say_all.bind(who, pages.slice(1), answers, closing))
	else:
		_page(who, text, answers, closing)


## One page. What begins with ~ is not said by `who`, but told; with @ the hero says it, and with = it is something written that is read.
func _page(who: String, text: String, answers: Dictionary[String, Callable], closing: Callable) -> void:
	if text.begins_with("~"):
		talk.say("", text.trim_prefix("~"), answers, closing)
	elif text.begins_with("="):
		talk.say("", text.trim_prefix("="), answers, closing, TalkPanel.Kind.PAPER)
	elif text.begins_with("@") or who == Story.ME:
		talk.say(record.name, text.trim_prefix("@"), answers, closing, TalkPanel.Kind.HERO)
	else:
		talk.say(who, text, answers, closing)


## Who stands here, or null.
func person_here(id: String) -> Person:
	return _people.get(id)


static func _pages_of(text: Variant) -> Array:
	return text if text is Array else [text]


func _trade(id: String) -> void:
	talk.cancel()
	shop.open(id)


## Something was bought, sold or worked on.
func traded(news: PackedStringArray) -> void:
	_after_talk(news)


func _heard_out(id: String, part: Dictionary) -> void:
	if record == null:
		return
	var news: PackedStringArray = record.story.act(part.get("then", []), record)
	news.append_array(record.story.happened("talk", id, record))
	_after_talk(news)


## An answer that leads back ("back") goes on with what they say next.
func _answer(id: String, one: Dictionary) -> void:
	_after_talk(record.story.act(one.get("then", []), record))
	var next: Callable = _speak_on.bind(id) if one.get("back", false) else Callable()
	if one.has("reply"):
		_say_all(World.person(id)["name"], _pages_of(one["reply"]), {}, next)
	elif next.is_valid():
		next.call()
	else:
		talk.cancel()


func _speak_on(id: String) -> void:
	if _people.has(id):
		speak_to(id)


func _after_talk(news: PackedStringArray) -> void:
	_tell_news(news)
	wear_record()
	if in_run():
		save()
		return
	if _cast() != _standing:
		_place_people_anew()
	if shared.keeps():
		_call_bands()
	save()


## Only the keeper sees whether somebody stands at an exit, and takes the whole party along.
func _watch_exits(delta: float) -> void:
	_closed_in -= delta
	var at: Dictionary = {}
	for one: Dictionary in World.area(area())["exits"]:
		if _anybody_near(exit_spot(one), DOOR_REACH):
			at = one
	if at.is_empty():
		_may_leave = true
		_at_door = 0.0
	elif _may_leave and not hud.screen_open():
		_at_door += delta
		if _at_door < 0.35:
			return
		_at_door = 0.0
		if Story.all_hold(at.get("needs", []), record):
			walk_to(at["to"], area())
		elif _closed_in <= 0.0:
			_closed_in = 5.0
			hud.toast(at["closed"], PaperTheme.SEAL, 5.0)


func exit_spot(one: Dictionary) -> Vector3:
	return Fighter.land.footing(Terrain.pair(one["at"]), Fighter.land.low)


## What the red button at home leads to.
func _next_step() -> String:
	var id: String = teacher_near()
	if id == "":
		var there: Dictionary = nearby()
		return Words.say("出行: Set out") if there.is_empty() else there["text"]
	return Words.say("试炼: Challenge %s" if record.is_member(id) else "Speak to %s") % StyleData.schools()[id]["master"]["name"]


## The masters stand at home as teachers. Striking one gets an answer instead of nothing.
func _on_struck(from: Fighter, window: Dictionary) -> void:
	super(from, window)
	var id: String = teacher_near() if from == hero and not in_run() and record != null else ""
	if id != "" and now > _answered + 4.0:
		_answered = now
		var about: Dictionary = StyleData.schools()[id]
		hud.announce(about["master"]["name"], Words.say("Not in the village. %s") % Words.say("Challenge me with the red button." if record.is_member(id) else "Only my pupils may challenge me."))


## What a hero must know on the first journey.
func first_lesson() -> PackedStringArray:
	var strong: Dictionary = hero.style()["moves"][Kit.strong(hero.style(), hero.tier())[0]]
	return [
		Words.say("%s: strike. Again and again makes a chain.") % Settings.label("light"),
		Words.say("%s: dash as the ring closes, then answer with %s.") % [Settings.label("dodge"), Words.say("强") if Settings.on_touch else Settings.label("strong")],
		how_to_leap(),
		Words.say("%s: %s. %s: the ultimate. Hits shorten the wait.") % [Settings.label("strong"), strong["name"], Settings.label("ultimate")],
		"Practice makes every attack of a style richer.",
	]


static func how_to_leap() -> String:
	if Settings.on_touch:
		return "轻: hold it, draw towards a roof or over water, and let go."
	return Words.say("%s and let go: leap onto a roof or over water.") % Settings.label("leap")


## Tells a hero who never leaps how to reach somebody above.
func _hint_at_heights(delta: float) -> void:
	_leapt = _leapt or hero.leap != null
	_hint_in -= delta
	if _leapt or _hint_in > 0.0 or not in_run() or not hero.alive():
		return
	if foes.any(func(foe: Foe) -> bool: return foe.alive() and foe.position.y > hero.position.y + Encounter.HIGH and foe.position.distance_to(hero.position) < 12.0):
		_hint_in = 20.0
		hud.toast("Somebody stands up on a roof or a rock, out of reach.", PaperTheme.SEAL, 8.0)
		hud.toast(how_to_leap(), PaperTheme.SEAL, 8.0)


func _arrive(share: float) -> void:
	hero.position = start_place()
	hero.push = Vector3.ZERO
	var left: float = hero.health / hero.most_health
	hero.rise(maxf(share, maxf(left, 0.3)))


func _has_goal() -> bool:
	return room()["kind"] in ["crossing", "treasure", "rest"]


func goal() -> Vector3:
	var there: Array = StyleData.place(room()["room"])["goal"]
	return Fighter.land.footing(Vector2(there[0], there[1]), 0.8)


func door_spot(index: int) -> Vector3:
	var list: Array = StyleData.place(room()["room"])["doors"]
	# A single door stands behind the gate that is there.
	return Fighter.land.footing(Terrain.pair(list[index]), 0.0)


func set_tide(level: int) -> void:
	if level == tide:
		return
	super(level)
	if not in_run() or fight == null:
		return
	if level > 0:
		fight.let_in(mini(level, fight.waves))
	if level >= CLEARED:
		_cleared()
	elif level < 0:
		_lost()


func _move_foes(delta: float) -> void:
	if auto_play and in_run():
		_lead_the_bot()
	if not in_run() and record != null and shared.keeps() and not auto_play:
		_watch_exits(delta)
	if in_run() and fight != null:
		if tide < CLEARED and tide >= 0:
			spent += delta
		if shared.keeps():
			_keep(delta)
	if not in_run() and (zone != null or not bands.is_empty()) and record != null:
		_move_bands(delta)
	if not in_run() and record != null:
		_lead_followers(delta)
	for foe: Foe in foes:
		foe.advance(delta, now, camera.basis.z)


## What only the keeper decides: waves, the end of a room and the way on.
func _keep(delta: float) -> void:
	fight.think(delta, nearest)
	if tide in range(0, CLEARED):
		if _has_goal():
			if tide == 0:
				set_tide(1)
			elif _anybody_near(goal(), 1.9):
				set_tide(CLEARED)
		else:
			var next: int = fight.watch(delta, tide)
			set_tide(next if next <= fight.waves else CLEARED)
	elif tide >= CLEARED and not choice.open():
		for i: int in doors.size():
			if _anybody_near(door_spot(i), DOOR_REACH):
				_at_door += delta
				if _at_door > 0.35:
					var next: Dictionary = plan.duplicate(true)
					next["past"].append(doors[i])
					next["players"] = maxi(Party.members.size(), 1)
					shared.travel(next)
				return
		_at_door = 0.0
	if not Party.together() and tide >= 0 and not hero.alive() and hero.state_ms > 1500.0:
		if chances > 0:
			chances -= 1
			hero.rise(0.5)
			hud.announce("一息尚存", "You get up once more on this journey.")
		else:
			all_down()


func _anybody_near(there: Vector3, reach: float) -> bool:
	return everyone.any(func(who: Fighter) -> bool:
		return not who is Foe and not who is Follower and who.alive() and who.leap == null and who.position.distance_to(there) < reach)


func all_down() -> void:
	if in_run():
		set_tide(-1)
	elif World.in_opening(area()) or zone != null:
		if Party.together():
			shared.reset()
		else:
			start_again()
	else:
		_lose_the_bundle()
		walk_to(_shelter)


# --- After a room

func _cleared() -> void:
	for foe: Foe in foes:
		if foe.alive() or foe.waiting:
			foe.waiting = false
			foe.fall()
	if not hero.alive():
		hero.rise(0.3)
	hero.health = minf(hero.health + hero.most_health * 0.08, hero.most_health)
	var kind: String = room()["kind"]
	if kind == "boss":
		_won()
		return
	doors = RunPlan.doors(plan["seed"], dungeon(), plan["past"])
	if record == null:
		return
	_praise_the_untouched()
	record.earn_standing(HeroRecord.school_of(record.inner), 3)
	_reward(room()["reward"], 0.3 if kind == "elite" else 0.0)
	if kind == "treasure":
		_reward("gear" if room()["reward"] == "page" else "page", 0.25)
	save()
	_next_offer()


func _won() -> void:
	if record != null:
		var tier: int = plan["tier"]
		_praise_the_untouched()
		record.runs[plan["dungeon"]] = maxi(record.runs.get(plan["dungeon"], 0), tier)
		record.earn_standing(HeroRecord.school_of(record.inner), 20 + tier * 5)
		_tell_news(record.story.happened("win", plan["dungeon"], record))
		_tell_news(Bounties.happened("win", plan["dungeon"], record))
		record.silver += 40 * tier
		if dungeon().has("school") and record.is_member(dungeon()["school"]):
			for id: String in record.prove(dungeon()["school"]):
				hud.toast(Words.say("%s has proved itself: its last 突破 is open.") % Screen.art_name(id), PaperTheme.SEAL, 6.0)
			record.win_trial(dungeon()["school"])
			hud.toast(Words.say("试炼: one 突破 in an art of %s.") % StyleData.schools()[dungeon()["school"]]["name"], PaperTheme.SEAL)
		_reward("gear", 0.55)
		_reward("page", 0.0)
	save()
	_offers.append(func() -> void: _over(true))
	_next_offer()


func _lost() -> void:
	save()
	_over(false)


func _over(won: bool) -> void:
	_print_result(won)
	if auto_play and _again > 0 and shared.keeps():
		_again -= 1
		_log.clear()
		_bot_learns()
		set_out.call_deferred(plan["dungeon"], plan["tier"], int(plan["seed"]) + 1)
		return
	var choices: Dictionary[String, Callable] = {}
	if shared.keeps():
		choices[Words.say("Back to %s") % World.area(record.area)["name"]] = go_home
		choices["Set out again"] = func() -> void: set_out(plan["dungeon"], plan["tier"])
	var line: String = "%s   ·   %d:%02d" % [dungeon()["name"], int(spent) / 60, int(spent) % 60]
	if not won and not last_blow.is_empty():
		line = Words.say("%s ended it. %s") % [last_blow["name"], Words.say("Crimson does not stumble when you dash past it: answer, and get away." if last_blow.get("unparryable", false) else "Dash as the ring closes, and it stumbles.")]
	_say_the_end("胜" if won else "败", line + "\n" + Words.say("What you found and practised stays yours."), choices)


## The points of a new level are offered here, where nobody is fighting. The banner comes back once the book is closed.
func _say_the_end(word: String, line: String, choices: Dictionary[String, Callable]) -> void:
	var all: Dictionary[String, Callable] = choices.duplicate()
	var here: int = place
	if record.points_left() > 0:
		all[Words.say("Spend %d attribute points") % record.points_left()] = func() -> void:
			ledger.open("points")
			ledger.visibility_changed.connect(func() -> void:
				if place == here and in_run() and not ledger.visible:
					_say_the_end(word, line, choices), CONNECT_ONE_SHOT)
	_banner.open(word, line, all)


func _reward(what: String, luck: float) -> void:
	var tier: int = plan["tier"]
	match what:
		"silver":
			var found: int = _rng.randi_range(25, 45) * tier
			record.silver += found
			hud.gain(Words.say("+%d silver") % found)
		"insight":
			for id: String in record.in_use():
				_practise(id, 24.0 + 6.0 * tier)
			hud.toast("What you saw here sharpens every art you use.")
		"standing":
			record.earn_standing(HeroRecord.school_of(record.inner), 10 + 4 * tier)
			hud.toast(Words.say("贡献 +%d") % (10 + 4 * tier))
		"rest":
			_offers.append(_offer_rest)
		"epiphany":
			_offers.append(_offer_epiphany)
		"gear":
			var items: Array[Dictionary] = []
			for i: int in 2:
				items.append(Loot.roll(_rng, tier, luck, "", record.families(), Chapters.finest(record)))
			_offers.append(_offer_gear.bind(items))
		"page":
			_offers.append(_offer_pages.bind(_pages(), 2 if room()["kind"] == "boss" else 1))


## Up to three arts whose pages lie here, all known to the hero: one that waits for them, the others by chance.
func _pages() -> Array[String]:
	var own: Array[String] = []
	own.assign(record.in_use())
	own.sort_custom(func(a: String, b: String) -> bool: return int(record.ripe(a)) * 10 - int(record.art(a)["opened"]) > int(record.ripe(b)) * 10 - int(record.art(b)["opened"]))
	var made: Array[String] = own.slice(0, 1)
	var others: Array[String] = []
	others.assign(record.within_reach().filter(func(id: String) -> bool: return not made.has(id)))
	while made.size() < 3 and not others.is_empty():
		made.append(others.pop_at(_rng.randi() % others.size()))
	return made


func _next_offer() -> void:
	if not _offers.is_empty() and not choice.open():
		(_offers.pop_front() as Callable).call()


## Whoever leaves before choosing takes the first of everything.
func _finish_offers() -> void:
	while choice.open() or not _offers.is_empty():
		if choice.open():
			choice.settle()
		elif _offers.size() > 0:
			var next: Callable = _offers.pop_front()
			if next.get_method() in ["_offer_gear", "_offer_pages", "_offer_rest", "_offer_epiphany"]:
				next.call()


## Three pieces of the second grade, each for another place on the body.
func _good_pieces() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for slot_of_it: String in ["weapon", "robe", "jade"]:
		var item: Dictionary = {}
		while item.is_empty() or int(item["grade"]) != 1:
			item = Loot.roll(_rng, 2, 0.1, slot_of_it, record.families())
		made.append(item)
	return made


## `owed` is what the story still has to show and what this choice settles.
func _offer_gear(items: Array[Dictionary], owed: String = "") -> void:
	var cards: Array[Dictionary] = []
	for item: Dictionary in items:
		var worn: Dictionary = record.weapon_for(record.place_for(item)) if Loot.slot_of(item) == "weapon" else record.worn.get(Loot.slot_of(item), {})
		var lines: PackedStringArray = Loot.lines(item)
		lines.append(Words.say("now: %s") % (Loot.title(worn) + ", " + ", ".join(Loot.lines(worn)) if not worn.is_empty() else Words.say("nothing worn")))
		cards.append({"title": Loot.title(item), "lines": lines, "ink": Screen.grade_ink(item), "take": func() -> void:
			if owed != "":
				record.story.ahead.erase(owed)
			record.take(item)
			_log.append(Loot.title(item))
			_taken(Words.say("%s goes into the bag.") % Loot.title(item))})
	choice.offer("Equipment", "One of these is yours.", cards)


func _offer_pages(ids: Array[String], count: int) -> void:
	var cards: Array[Dictionary] = []
	for id: String in ids:
		var line: String = "Opens the next 突破 of an art you know." if not record.art(id).is_empty() else Words.say("%d of %d pages to learn it yourself.") % [record.pages.get(id, 0) + count, HeroRecord.PAGES_TO_LEARN]
		cards.append({"title": Screen.art_name(id), "lines": PackedStringArray([Words.say("秘籍 page ×%d") % count if count > 1 else "秘籍 page", line]), "take": func() -> void:
			record.pages[id] = record.pages.get(id, 0) + count
			_log.append(id + " page")
			_taken(Words.say("A page of %s") % Screen.art_name(id))})
	choice.offer("秘籍", "One of these is yours.", cards)


## Three to choose from, for the weapons in hand.
func _offer_epiphany() -> void:
	var cards: Array[Dictionary] = []
	for id: String in Epiphanies.offer(_rng, epiphanies, hero.styles):
		var about: Dictionary = Epiphanies.about(id)
		cards.append({"title": about["name"], "ink": PaperTheme.SEAL, "lines": PackedStringArray([Words.say(PARTS[about["part"]]), about["about"]]), "take": func() -> void:
			epiphanies.append(id)
			_log.append(id)
			_taken(Words.say("顿悟: %s") % about["name"])})
	if cards.is_empty():
		_next_offer.call_deferred()
		return
	choice.offer("顿悟", "It stays with you until this journey ends.", cards)


func _offer_rest() -> void:
	choice.offer("茶亭", "There is time for one thing.", [
		{"title": "Rest", "lines": PackedStringArray(["Health and 真气 return in full."]), "take": func() -> void:
			hero.health = hero.most_health
			hero.qi = hero.most_qi
			_taken("Rested.")},
		{"title": "Practise", "lines": PackedStringArray(["Every art you use gains practice."]), "take": func() -> void:
			for id: String in record.in_use():
				_practise(id, 35.0)
			_taken("Practised until the tea was cold.")},
	] as Array[Dictionary])


func _taken(text: String) -> void:
	hud.toast(text)
	wear_record()
	save()
	_next_offer.call_deferred()


# --- Growing

func _on_hit(hit: Dictionary) -> void:
	if hit["target"] == hero and not hit["result"] in ["miss", "dodge", "parry"]:
		_untouched = false
		_fell_to = (hit["attacker"] as Foe).number if hit["attacker"] is Foe else _fell_to
	if record == null or hit["attacker"] != hero or not hit["target"] is Foe or hit["result"] in ["miss", "dodge", "parry"]:
		return
	var worth: float = {"fodder": 0.4, "elite": 0.6, "boss": 0.8}[(hit["target"] as Foe).rank()] * Mastery.HIT
	match hit["result"]:
		"finish":
			worth += Mastery.FINISH
		"break":
			worth += Mastery.BREAK
	if hero.form != null and hero.form != _praised and Ways.part(hero.style(), hero.form.id) == "answer":
		_praised = hero.form
		worth += Mastery.ANSWER
	_practise(hero.style()["id"], worth * _worthy(_tier_of(hit["target"])))
	_practise(record.inner, worth * 0.8 * _worthy(_tier_of(hit["target"])))


func _on_deed(who: Fighter, art: String) -> void:
	if record == null or who != hero or record.art(art).is_empty() or not record.by_deeds(art):
		return
	var one: Dictionary = record.art(art)
	var called: bool = record.calls(art)
	one["deeds"] = record.deeds(art) + 1
	if record.calls(art) and not called:
		hud.toast(Words.say("%s is ready for its 突破.") % Screen.art_name(art), PaperTheme.SEAL)


## Half for who is far beyond the enemies of this difficulty.
func _worthy(tier: int) -> float:
	return 0.5 if record.level() > World.SUITS[clampi(tier, 1, World.SUITS.size()) - 1] + 8 else 1.0


func _on_felled(who: Fighter) -> void:
	if record == null or not who is Foe or in_run() and tide >= CLEARED:
		return
	var tier: int = _tier_of(who)
	var before: int = record.level()
	var crowd: float = 1.0 + 0.5 * (int(plan.get("players", 1)) - 1) if (who as Foe).rank() == "fodder" else 1.0  # a party meets more of them
	record.xp += float((who as Foe).about.get("xp", 0.0)) * (1.0 + 0.35 * (tier - 1)) * HeroRecord.teaches(before, World.SUITS[clampi(tier, 1, World.SUITS.size()) - 1]) / crowd
	_practise(hero.style()["id"], Mastery.KILL * 0.5 * _worthy(tier))
	_breath = 1.4
	_moved(record.story.happened("fell", (who as Foe).about.get("id", ""), record))
	_tell_news(Bounties.happened("fell", (who as Foe).about.get("id", ""), record))
	if (who as Foe).rank() != "fodder":
		_tell_news(Bounties.happened("elite", (who as Foe).about.get("id", ""), record))
	if not (who as Foe).about.has("looks"):  # nobody robs a neighbour
		_pocket(Craft.drops(_rng, (who as Foe).rank(), (who as Foe).about.get("drops", {})))
	if record.level() > before:
		hud.toast(Words.say("Level %d. 属性: %d points to spend, in your book.") % [record.level(), record.points_left()], PaperTheme.SEAL)
		wear_record()
	if _has_the_bundle((who as Foe).number):
		_win_the_bundle()
	if zone != null:
		zone.felled(who as Foe)
	if band_of(who) != null:
		_on_band_beaten(band_of(who))


## A new level brings back all health and 真气, in the middle of a fight too.
func _watch_the_level() -> void:
	if record == null or record.level() <= _level:
		_level = record.level() if record != null else 0
		return
	_level = record.level()
	if hero.alive():
		wear_record()
		hero.health = hero.most_health
		hero.qi = hero.most_qi
		hero.show_art("mend", hero.position, hero.facing(), 1.8)
		impact.sound.play("burst")


# --- The bundle: whoever beats the hero takes what was found since the last safe place

func _feel_safe() -> void:
	if record != null:
		bundle_at = {"silver": record.silver, "pouch": record.pouch.duplicate()}


## Silver and what lies in the pouch, never equipment, stones or things of the story. A second defeat loses the first bundle.
func _lose_the_bundle() -> void:
	if record == null or in_run() or bundle_at.is_empty():
		return
	var thief: Foe = _who_beat_us()
	record.bundle = {}
	if thief == null:
		return
	var silver: int = maxi(record.silver - int(bundle_at["silver"]), 0)
	var stuff: Dictionary[String, int] = {}
	for id: String in record.pouch:
		if Craft.kind_of(id) == "stone":
			continue
		var more: int = record.pouch[id] - int(bundle_at["pouch"].get(id, 0))
		if more > 0:
			stuff[id] = more
	if silver == 0 and stuff.is_empty():
		return
	record.silver -= silver
	for id: String in stuff:
		Craft.give(record, id, -stuff[id])
	record.bundle = {"area": area(), "ground": int(plan.get("ground", 0)), "number": thief.number, "who": str(thief.about["name"]), "silver": silver, "stuff": stuff}
	_feel_safe()
	hud.announce(Words.say("%s has your bundle") % Words.say(record.bundle["who"]), Words.say("%s. Beat them and you get it back, and a little more.") % _in_the_bundle())
	save()


func _in_the_bundle() -> String:
	var parts: PackedStringArray = []
	if int(record.bundle["silver"]) > 0:
		parts.append(Words.say("%d silver") % int(record.bundle["silver"]))
	for id: String in record.bundle["stuff"]:
		parts.append("%s ×%d" % [Words.say(Craft.about(id)["name"]), int(record.bundle["stuff"][id])])
	return Words.say(", ").join(parts)


## The one whose blow it was; if they have fallen meanwhile, a friend of theirs. Nobody whom the story called, and no thief on the run.
func _who_beat_us() -> Foe:
	for band: Band in bands:
		if World.is_extra(band.about) or band.about.has("until") or not band.foes.any(func(foe: Foe) -> bool: return foe.number == _fell_to):
			continue
		for foe: Foe in band.foes:
			if foe.number == _fell_to and foe.alive():
				return foe
		for foe: Foe in band.foes:
			if foe.alive():
				return foe
	return null


func _has_the_bundle(number: int) -> bool:
	return record != null and not record.bundle.is_empty() and int(record.bundle["number"]) == number and record.bundle["area"] == area() and int(record.bundle["ground"]) == int(plan.get("ground", 0))


func _win_the_bundle() -> void:
	record.bundle["silver"] = int(record.bundle["silver"]) + 10 + int(record.bundle["silver"]) / 5
	hud.announce("Your bundle is yours again", _in_the_bundle())
	record.unpack()
	save()


## With a new start of the game the enemies are others, and nobody could say who has it.
func _bring_the_bundle_back() -> void:
	if record.bundle.is_empty() or _has_the_bundle(int(record.bundle["number"])):
		return
	var what: String = _in_the_bundle()
	record.unpack()
	hud.toast(Words.say("Somebody left your bundle at the door: %s") % what, PaperTheme.GOOD, 7.0)


## Where it is now, or Vector3.INF.
func bundle_spot() -> Vector3:
	if record == null or in_run() or record.bundle.is_empty() or not _has_the_bundle(int(record.bundle["number"])):
		return Vector3.INF
	var number: int = int(record.bundle["number"])
	for band: Band in bands:
		if number >= band.first and number < band.first + band.kinds.size():
			for foe: Foe in band.foes:
				if foe.number == number:
					return foe.position
			return band.spot if not band.gone else Vector3.INF
	return Vector3.INF


## Tasks may ask for it, and on the road there may be something inside.
func _on_thing(kind: String, _at: Vector3, _way: Vector3, from: Fighter, broke: bool) -> void:
	if record == null or from != hero or not broke:
		return
	_moved(record.story.happened("broke", kind, record))
	_pocket(Craft.from_broken(_rng, kind))
	var about: Dictionary = Breakables.about(kind)
	if in_run() and _rng.randf() < float(about.get("chance", 0.0)):
		_tell_news(record.story.act(about.get("gives", []), record))


## Materials go straight into the pouch.
func _pocket(what: PackedStringArray) -> void:
	for id: String in Craft.carried_order(what):
		Craft.give(record, id, what.count(id))
		hud.gain("+%d %s" % [what.count(id), Craft.about(id)["name"]], PaperTheme.INK)


func remedy() -> Dictionary:
	if record == null or record.pouch.get(record.remedy, 0) < 1:
		return {}
	return {"id": record.remedy, "count": record.pouch[record.remedy], "left": mini(record.pouch[record.remedy], maxi(Craft.each_journey() - record.used, 0)),
		"wait": _remedy_in / float(StyleData.craft()["remedies"]["wait"])}


## Takes the medicine under the button.
func use_remedy() -> void:
	var it: Dictionary = remedy()
	if it.is_empty() or not hero.alive() or hud.busy():
		return
	if it["wait"] > 0.0 or it["left"] < 1:
		impact.sound.play("dry")
		if it["left"] < 1:
			hud.toast("Your body takes no more medicine on this journey.", PaperTheme.SEAL)
		return
	var about: Dictionary = Craft.about(it["id"])
	hero.health = minf(hero.health + hero.most_health * float(about.get("heal", 0.0)), hero.most_health)
	hero.qi = minf(hero.qi + hero.most_qi * float(about.get("qi", 0.0)), hero.most_qi)
	hero.posture.value = maxf(hero.posture.value - hero.posture.most * float(about.get("posture", 0.0)), 0.0)
	if about.get("ready", false) and hero.kit != null:
		for style: Dictionary in hero.styles:
			for button: String in ["strong", "ultimate"]:
				hero.kit.ready(style, button)
	record.used += 1
	_remedy_in = float(StyleData.craft()["remedies"]["wait"])
	Craft.give(record, it["id"], -1)
	if not record.pouch.has(it["id"]):  # the next kind takes its place
		var others: Array[String] = Craft.carried(record, "remedy")
		record.remedy = others[0] if not others.is_empty() else ""
	impact.sound.play("drink")
	marks.stain(hero.position, 1.1, now, Color(PaperTheme.GOOD, 0.6), InkMarks.Mark.RING)
	hud.toast(about["name"], PaperTheme.GOOD, 2.0)
	did("remedy")
	save()


func _practise(id: String, gain: float) -> void:
	match record.practise(id, gain):
		"level":
			hud.toast("%s: %s" % [Screen.art_name(id), Mastery.name_of(record.level_in(id))], PaperTheme.SEAL)
			hero.learn(_build(), record.life(record.place_of(hero.slot)))
		"ripe":
			hud.toast(Words.say("%s needs a 突破 to go on. Look at its 经脉图 in your book.") % Screen.art_name(id), PaperTheme.SEAL)


## A room in which nobody touched the hero.
func _praise_the_untouched() -> void:
	if _untouched and hero.alive() and room()["kind"] in ["horde", "elite", "boss"]:
		for id: String in record.in_use():
			_practise(id, Mastery.UNTOUCHED * _worthy(plan["tier"]))
		hud.toast("Nobody touched you: every art you use gains practice.")


# --- Screens

func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	var opens: bool = key != null and key.pressed and not key.echo and key.physical_keycode == KEY_C or pad != null and pad.pressed and pad.button_index == JOY_BUTTON_START
	if opens and record != null and not hud.settings.visible:
		if shop.visible:
			shop.close()
		elif ledger.visible:
			ledger.close()
		elif board.visible:
			board.close()
		elif not title.visible:
			if not talk.open() and (pad != null or not _turn_to()):
				ledger.open("self")
		return
	if pad != null and pad.pressed and pad.button_index == JOY_BUTTON_A and _a_turns_to():
		Settings.use_up(JOY_BUTTON_A)
		_turn_to()
		get_viewport().set_input_as_handled()
		return
	if key != null and ledger.shows_map() and Settings.action_of(event) == "map":  # the same key closes it again
		ledger.close()
		return
	if ledger != null and (ledger.visible or shop.visible or board.visible or title.visible or choice.open() or talk.open() or learned.visible) and not hud.settings.visible and not _is_for_everywhere(key, pad):
		return
	super(event)


## On a controller A is for whoever or whatever is near, and for 轻功 everywhere else. In a fight and in the air it only leaps.
func _a_turns_to() -> bool:
	return record != null and ready_to_play and _quiet > AFTER_TALK and not Settings.in_menu and not hud.busy() and not hud.covered and (not in_fight() or zone != null and not zone.at_hand().is_empty()) \
			and hero.alive() and hero.leap == null and not hero.climbing and not nearby().is_empty()


## Esc and the settings also work while a screen is open.
func _is_for_everywhere(key: InputEventKey, pad: InputEventJoypadButton) -> bool:
	return key != null and key.physical_keycode in [KEY_ESCAPE, KEY_O] and not get_viewport().gui_get_focus_owner() is LineEdit or pad != null and pad.button_index == JOY_BUTTON_BACK


func back() -> bool:
	if super():
		return true
	if talk.open():
		talk.cancel()
	elif learned.visible:
		learned.close()
	elif shop.visible:
		shop.close()
	elif board.visible:
		board.close()
	elif ledger.visible:
		ledger.close()
	elif title.visible:
		return not Settings.is_phone()  # leaves the game there
	elif record != null and not choice.open():
		ledger.open("self")
	return true


func nearby() -> Dictionary:
	if record == null or in_run():
		return {}
	if zone != null and not zone.at_hand().is_empty():
		return zone.at_hand()
	var who: String = person_near()
	if who != "" and not in_fight():
		return {"text": Words.say("Speak to %s") % World.person(who)["name"], "call": speak_to.bind(who)}
	var find: int = find_near()
	if find >= 0:
		return {"text": Words.say("Pick up: %s") % World.find_name(World.find(area(), find)), "call": pick_up.bind(find)}
	if _board != null and _board.position.distance_to(hero.position) < 2.4:
		return {"text": Words.say("Read the notices"), "call": board.open}
	var gate: String = gate_near()
	if gate != "":
		return {"text": Words.say("Enter %s") % StyleData.dungeons()[gate]["name"], "call": func() -> void: ledger.open("way")}
	if zone != null and not in_fight() and not zone.nearby().is_empty():
		return zone.nearby()
	var id: String = teacher_near()
	if id == "":
		return {}
	return {"text": Words.say("Speak to %s") % StyleData.schools()[id]["master"]["name"], "call": func() -> void: ledger.open("schools")}


## Alone, the world waits while its hero reads or talks.
func rests() -> bool:
	return super() or Party.friends().is_empty() and record != null and not in_run() and (ledger.visible or talk.open() or shop.visible or board.visible or film.visible or card.visible or learned.visible)


## A phone may never come back to a game it has put aside.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and record != null:
		save()


func _process(delta: float) -> void:
	for id: String in _teachers:
		_teachers[id].tick(delta)
	for id: String in _people:
		var close: bool = minf(_people[id].position.distance_to(hero.position), _people[id].position.distance_to(_glance)) < SEEN
		_people[id].visible = close
		if close:
			_people[id].tick(delta)
	if talk != null and not talk.open() and _playing == "":
		acting.end()
	acting.tick(delta)
	if crowd != null and (not rests() or talk.open()):  # they eat on while somebody tells a story
		crowd.tick(delta, _glance if _glance != Vector3.INF else hero.position)
	if ready_to_play and title != null:
		var busy: bool = ledger.visible or shop.visible or board.visible or title.visible or hud.settings.visible or talk.open() or learned.visible
		hud.covered = busy
		_quiet = 0.0 if busy or hud.busy() else _quiet + delta
		_set_out.visible = record != null and not in_run() and (shared.keeps() and not World.in_opening(area()) and zone == null or not nearby().is_empty()) and (not in_fight() or zone != null and not zone.at_hand().is_empty()) and not hud.busy()
		_set_out.text = _next_step() + ("" if Settings.on_touch else " (%s)" % ("C" if not Settings.on_pad else "Start" if nearby().is_empty() else "A"))
		_set_out.reset_size()
		_set_out.position = Vector2((get_viewport().get_visible_rect().size.x - _set_out.size.x) * 0.5, 52)
		hero.climbs = hero.climbs and not busy
	super(delta)
	_stand_easy(delta)
	if _glance != Vector3.INF and _people.has(_glance_on):
		_glance = _between(_people[_glance_on])
	if _glance != Vector3.INF and rests():
		camera.back = maxf(_glance_back, steps_back())
	if ready_to_play and rests() and _glance != Vector3.INF:
		camera.follow(_glance + Vector3.BACK * ABOVE_THE_BOX, delta)
		_opens = move_toward(_opens, SCENE_OPENS, delta * 4.0)
		Ink.look_at(_glance, _opens)
	else:
		_opens = 1.0
	if ready_to_play and record != null:
		_watch_the_level()
		_tell_of_arts()
	if ready_to_play and not rests():
		_go_on_with_the_story(delta)
		if record != null:
			_show_how(delta)
		_remedy_in = maxf(_remedy_in - delta, 0.0)
		_hint_at_heights(delta)
	if _tells:
		_tell(delta)


func _go_on_with_the_story(delta: float) -> void:
	_breath = maxf(_breath - delta, 0.0)
	_let_the_move_end(delta)
	if _awake > 0.0:
		_awake -= delta
		if _awake <= 0.0:
			wear_record()
			hud.toast("And then it is gone again.", PaperTheme.SEAL, 6.0)
	for one: Dictionary in _later.duplicate():
		one["left"] -= delta
		if one["left"] <= 0.0:
			_later.erase(one)
			(one["call"] as Callable).call()
	if _stirred and record != null:
		_stirred = false
		_after_talk([])
	if title != null:
		_go_ahead()


func _tell(delta: float) -> void:
	_tell_in -= delta
	if _tell_in > 0.0:
		return
	_tell_in = 0.5
	var screen: Vector2 = get_viewport().get_visible_rect().size
	for one: Node in hud.find_children("*", "Button", true, false):
		var it: Button = one as Button
		if it.is_visible_in_tree() and not it.disabled and it.text != "":
			var at: Vector2 = it.get_global_rect().get_center() / screen
			print("BUTTON %s %.4f %.4f" % [it.text.trim_prefix("出行: ").trim_prefix("试炼: ").get_slice(" (", 0), at.x, at.y])
	print("BUTTONS")
	var up: int = foes.filter(func(foe: Foe) -> bool: return foe.alive() and not foe.waiting).size()
	if in_run() and up > 0:
		print("FOES %d" % up)
	if _in_lesson() and _playing == "":
		print("LESSON")


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if not in_run():
		for id: String in (_teachers if record != null else {} as Dictionary[String, Person]):
			var far: float = _teachers[id].position.distance_to(hero.position)
			if far < 9.0:
				made.append({"at": _teachers[id].position + Vector3(0, 2.5, 0), "seal": str(StyleData.schools()[id]["name"]).left(1), "ink": Color(str(StyleData.schools()[id]["ink"])),
					"text": StyleData.schools()[id]["master"]["name"] if far > 2.4 or Settings.on_touch else Words.say("%s: press %s") % [StyleData.schools()[id]["master"]["name"], "A" if Settings.on_pad else "C"]})
		if record != null:
			made.append_array(_signs_of_the_world())
		return made
	if tide >= CLEARED:
		for i: int in doors.size():
			made.append({"at": door_spot(i) + Vector3(0, 3.6, 0), "seal": RunPlan.REWARDS[doors[i]["reward"]] if doors[i]["kind"] != "boss" else "战", "ink": PaperTheme.SEAL,
				"text": "%s: %s" % [Words.say(RunPlan.KINDS[doors[i]["kind"]]), Words.say(RunPlan.HINTS[doors[i]["reward"]])] if doors[i]["kind"] != "boss" else "The duel"})
	elif _has_goal() and tide >= 0:
		made.append({"at": goal() + Vector3(0, 2.2, 0), "seal": RunPlan.REWARDS[room()["reward"]], "ink": Color(0.10, 0.36, 0.38), "text": "Get here"})
	return made


func _signs_of_the_world() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for band: Band in bands:
		if band.mood == Band.Mood.FIGHT and band.since < 1.3:
			for foe: Foe in band.foes:
				if foe.alive() and not foe.unseen:
					made.append({"at": foe.position + Vector3(0, 2.3, 0), "seal": "!", "ink": PaperTheme.SEAL, "text": ""})
		for foe: Foe in band.foes:
			if foe.alive() and foe.rank() == "boss" and (band.mood != Band.Mood.FIGHT or band.since >= 1.3):
				made.append({"at": foe.position + Vector3(0, 2.3, 0), "seal": foe.title().right(1) if Words.language == "zh" else foe.title().get_slice(" ", foe.title().count(" ")).left(1),
					"ink": PaperTheme.SEAL, "text": foe.title(), "always": true})
	var about: Dictionary = World.area(area())
	for id: String in _people:
		var far: float = _people[id].position.distance_to(hero.position)
		var calls: bool = _has_news(id)
		if far < 9.0 or calls:
			var name_of: String = World.person(id)["name"]
			made.append({"at": _people[id].position + Vector3(0, 2.5, 0), "seal": "!" if calls else name_of.left(1), "ink": PaperTheme.SEAL if calls else PaperTheme.INK,
				"text": name_of if far > 2.4 or Settings.on_touch or World.place_of(id, record).get("mute", false) else Words.say("%s: press %s") % [name_of, "A" if Settings.on_pad else "C"]})
	for i: int in _finds:
		if _finds[i].position.distance_to(hero.position) < 12.0:
			made.append({"at": _finds[i].position + Vector3(0, 1.3, 0), "seal": "拾", "ink": PaperTheme.GOOD, "text": World.find_name(about["finds"][i])})
	if _board != null and _board.position.distance_to(hero.position) < 9.0:
		var pays: bool = Bounties.any_ready(record)
		made.append({"at": _board.position + Vector3(0, 2.7, 0), "seal": "赏" if pays else "榜", "ink": PaperTheme.SEAL if pays else PaperTheme.INK, "text": "Notices"})
	for one: Follower in followers:
		if one.health < one.most_health:
			made.append({"at": one.position + Vector3(0, 2.4, 0), "seal": str(World.person(one.id)["name"]).left(1), "ink": PaperTheme.INK, "text": "%s %d%%" % [World.person(one.id)["name"], roundi(one.health / one.most_health * 100.0)]})
	if bundle_spot().distance_to(hero.position) < 24.0:
		made.append({"at": bundle_spot() + Vector3(0, 3.0, 0), "seal": "包", "ink": PaperTheme.GOOD, "text": "Your bundle"})
	if zone != null:
		made.append_array(zone.signs())
	for one: Dictionary in about["exits"]:
		if zone != null and exit_spot(one).distance_to(hero.position) > 30.0:
			continue
		made.append({"at": exit_spot(one) + Vector3(0, 1.6, 0), "seal": "路", "ink": PaperTheme.INK, "text": World.area(one["to"])["name"]})
	for one: Dictionary in about.get("gates", []):
		if not Story.all_hold(one.get("needs", []), record):
			continue
		made.append({"at": Fighter.land.footing(Terrain.pair(one["at"]), Fighter.land.low) + Vector3(0, 3.6, 0), "seal": "战", "ink": PaperTheme.SEAL, "text": StyleData.dungeons()[_dungeon_of(one)]["name"]})
	return made


## Whom the present step of a task names. "own" is the master of the own sect.
func _who_waits(task: String) -> String:
	var who: String = World.task(task)["steps"][int(record.story.tasks[task]["step"])].get("who", "")
	return str(World.OWN.get(record.school(), "")) if who == "own" else who


## Somebody whom a task waits for, or who has one to give.
func _has_news(id: String) -> bool:
	if World.place_of(id, record).get("mute", false):
		return false
	for task: String in record.story.tasks:
		var goal_now: PackedStringArray = record.story.goal_of(task)
		if _who_waits(task) == id:
			return true
		if _still_to_meet(goal_now, id):
			return true
		if goal_now[1] == id and (goal_now[0] in ["talk", "lead"] or goal_now[0] == "bring" and record.story.items.get(goal_now[2], 0) >= int(goal_now[3])):
			return true
	var lends: bool = record.story.tasks.keys().any(func(task: String) -> bool: return record.story.goal_of(task)[1] in ["lend", "second"])
	return ([World.words_of(id, record)] + World.words_of(id, record).get("answers", [])).any(func(part: Dictionary) -> bool:
		return part.get("then", []).any(func(what: String) -> bool: return what.begins_with("start:") or what.begins_with("flag:bout_") or lends and what.begins_with("lend:")))


## For a goal such as "flags:met_m_:5": the flag for each of them ends with their name.
func _still_to_meet(goal_now: PackedStringArray, who: String) -> bool:
	return goal_now[0] == "flags" and ("met_" + who).begins_with(goal_now[1]) and not record.story.flags.has("met_" + who)


## The quests as the screen lists them. A lesson has its own slip of paper, and on a run there are none.
func quests() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if record == null or in_run() or record.opening():
		return made
	for id: String in record.story.in_order():
		if id != _lesson_now():
			made.append({"id": id, "main": Story.is_main(id), "tag": "主" if Story.is_main(id) else "支", "name": World.task(id)["name"], "text": _moved_step(id)[1] if not _moved_step(id).is_empty() else record.story.step_text(id), "at": quest_spot(id)})
	for one: Dictionary in record.bounties:
		made.append({"id": "", "main": false, "tag": "榜" if Words.language == "zh" else "Bounty", "name": Bounties.about(one["kind"])["name"], "text": Bounties.text(one, record), "at": Vector3.INF})
	return made


## A step that goes along the road, such as carts that stand where the hero left them.
func _moved_step(id: String) -> Array:
	return zone.quest_step(id) if zone != null and not in_run() else []


## Where the present step of a quest is, as far as it is in this area, or the way out that leads there. Vector3.INF when nobody can say.
func quest_spot(id: String) -> Vector3:
	if not _moved_step(id).is_empty():
		return _moved_step(id)[0]
	var way: Array = record.story.way_to(id, area())
	if not way.is_empty():
		return Fighter.land.footing(Terrain.pair(way), Fighter.land.low)
	var goal_now: PackedStringArray = record.story.goal_of(id)
	if goal_now[0] in ["talk", "bring", "lead"] and _people.has(goal_now[1]):
		return _people[goal_now[1]].position
	if _people.has(_who_waits(id)):
		return _people[_who_waits(id)].position
	if goal_now[0] == "flags":  # whoever of them is nearest and has not been spoken to
		var next: Vector3 = Vector3.INF
		for who: String in _people:
			if _still_to_meet(goal_now, who) and (next == Vector3.INF or _people[who].position.distance_to(hero.position) < next.distance_to(hero.position)):
				next = _people[who].position
		return next
	var there: String = record.story.place_of(id) if goal_now[0] != "visit" else goal_now[1]
	if goal_now[0] == "lead":
		there = goal_now[2]
	for one: Dictionary in World.area(area())["exits"]:
		if one["to"] == there:
			return exit_spot(one)
	return Vector3.INF


func keeps_still() -> bool:
	return zone != null and zone.keeps_still()


func resists(action: String) -> void:
	for one: SetPiece in zone.plays:
		one.resisted(action)


func shows_map() -> bool:
	return record != null


func map_veil() -> Texture2D:
	return zone.veil if zone != null else null


func open_map() -> void:
	if record != null and not hud.busy():
		ledger.open("map")


func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = super()
	if in_run():
		if tide >= CLEARED:
			for i: int in doors.size():
				made.append({"at": door_spot(i), "kind": "gate"})
		elif _has_goal() and tide >= 0:
			made.append({"at": goal(), "kind": "goal"})
		return made
	for one: Dictionary in made:
		if one["kind"] == "foe" and not in_fight():
			one["kind"] = "calm"
	for one: Person in _teachers.values():
		made.append({"at": one.position, "kind": "person"})
	for id: String in _people:
		made.append({"at": _people[id].position, "kind": "news" if _has_news(id) else "person"})
	for one: Node3D in _finds.values():
		made.append({"at": one.position, "kind": "find"})
	for one: Follower in followers:
		made.append({"at": one.position, "kind": "friend"})
	if _board != null:
		made.append({"at": _board.position, "kind": "board"})
	if bundle_spot() != Vector3.INF:
		made.append({"at": bundle_spot(), "kind": "bundle"})
	for id: String in (record.story.tasks if record != null else {}):
		var way: Array = record.story.way_to(id, area())
		if not way.is_empty() and _moved_step(id).is_empty():
			made.append({"at": Fighter.land.footing(Terrain.pair(way), Fighter.land.low), "kind": "news"})
	for one: Dictionary in World.area(area())["exits"]:
		made.append({"at": exit_spot(one), "kind": "exit"})
	if zone != null:
		made.append_array(zone.map_points())
	for one: Dictionary in World.area(area()).get("gates", []):
		made.append({"at": Fighter.land.footing(Terrain.pair(one["at"]), Fighter.land.low), "kind": "gate"})
	return made


## Here one fight follows another, and the music of battle does not stop between them.
func embattled() -> bool:
	var while_so: Array = World.area(area()).get("battle_while", [])
	return record != null and not while_so.is_empty() and Story.all_hold(while_so, record)


func mood() -> PackedStringArray:
	if film != null and film.visible:
		return ["", ""]
	var here: Dictionary = dungeon() if in_run() else World.area(area())
	var track: String = here.get("music", "road")
	if foes.any(func(foe: Foe) -> bool: return foe.alive() and not foe.waiting and foe.rank() == "boss"):
		track = "boss"
	elif in_fight() or not in_run() and embattled() or in_run() and tide > 0 and tide < CLEARED and room()["kind"] in ["horde", "elite"]:
		track = "fight"
	return [track, here.get("air", "wind")]


func status() -> String:
	if not in_run():
		if record == null:
			return ""
		if World.in_opening(area()):
			return World.area(area())["name"]
		if zone != null:
			return zone.status()
		var leads: String = record.story.leading() if not QuestList.shows(self) else ""
		return World.area(area())["name"] + ("   ·   " + record.story.step_text(leads) if leads != "" else "")
	return Words.say("%s   ·   difficulty %d   ·   %d of %d") % [dungeon()["name"], plan["tier"], plan["past"].size(), int(dungeon()["rooms"]) + 1]


func shows_tally() -> bool:
	return false


func fill_menu(to: FightHud, corner: Node) -> void:
	to.button(corner, "Hero (C)", func() -> void:
		if record != null and not title.visible:
			ledger.open("self"))


func waiting() -> int:
	return record.points_left() + record.arts_calling() + record.fresh.size() if record != null else 0


func fill_pause(column: Node) -> void:
	if record == null:
		return
	var both: HBoxContainer = Screen.row(column, 8)
	for one: Button in [Screen.button(both, "Save as a file", func() -> void: Saves.give_file(hud.settings, record)), Screen.button(both, "Copy as text", func() -> void:
			DisplayServer.clipboard_set(Saves.code(record))
			hud.toast("The hero's text is copied."))]:
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Screen.words(column, "The game saves by itself, on this device only. A file or the text takes the hero to another one.", 16, 0.75)
	if not in_run():
		Screen.button(column, "Other heroes", func() -> void:
			hud.settings.close()
			ledger.close()
			leave_hero())


# --- The bot

## Between two runs it spends what it has, as a player would.
func _bot_learns() -> void:
	for id: String in record.schools:
		for art: String in StyleData.schools()[id]["styles"]:
			record.be_taught(art)
	for id: String in record.in_use():
		for way: String in record.ways_to_break(id):
			record.break_through(id, way)
		_bot_picks(id)
	record.spread(Attributes.suggest(record.level(), record.in_hands()))
	wear_record()


func _bot_picks(id: String) -> void:
	for place: int in record.ways_unpicked(id):
		record.choose_way(id, place, _rng.randi_range(0, 1))


func _lead_the_bot() -> void:
	bot.errand = Vector3.INF
	if choice.open():
		choice.pick(0)
		if record != null and tide >= CLEARED:
			for id: String in record.in_use():
				for way: String in record.ways_to_break(id):
					record.break_through(id, way)
				_bot_picks(id)
	elif tide >= CLEARED and not doors.is_empty():
		bot.errand = door_spot(0 if doors.size() == 1 or plan["seed"] % 2 == 0 else 1)
	elif tide >= 0 and tide < CLEARED and _has_goal():
		bot.errand = goal()


func _print_result(won: bool) -> void:
	if not auto_play:
		return
	print("RUN_RESULT ", JSON.stringify({"won": won, "rooms": plan["past"].map(func(one: Dictionary) -> String: return "%s/%s" % [one["room"], one["reward"]]), "seconds": roundi(spent), "level": record.level(),
		"silver": record.silver, "standing": record.standing(HeroRecord.school_of(record.inner)), "arts": record.styles.keys().map(func(id: String) -> String: return "%s %d %d" % [id, roundi(record.styles[id]["points"]), record.level_in(id)]),
		"inner": roundi(record.inners[record.inner]["points"]), "found": _log, "chances": chances}))


func _result() -> Dictionary:
	return {"home": not in_run(), "rooms": plan.get("past", []).size()}
