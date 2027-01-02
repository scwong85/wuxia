class_name Stage
extends Node3D
## Everything that a place with fighting needs, whatever happens in it: the hero, friends, enemies, camera, ink, sound,
## input and the order in which a frame is worked off. Arena, Trial and the dungeon build on it.
##
## Options that every stage knows (see StartOptions): auto=1 lets the hero fight by itself, seconds=20 prints a result after that long,
## room=123456 joins a party, host=1 opens one, players=4 waits for that many before the seconds count. inner=chiyao, tier=0..3,
## style1=caiyun and style2=... choose the build. For tests: relay=<address>, lag=100 and loss=5 (ms and percent), direct=0.

const HOLD: float = 0.25  ## seconds after which a press of the attack counts as held
const STEP: float = 0.1  ## seconds that the fight goes on at once, at most
const HITCH: float = 0.25  ## a frame that took longer than this holds the fight up, so nobody is struck during a long stop

var hero: Fighter
var foes: Array[Foe] = []
var numbered: Dictionary[int, Foe] = {}  ## the enemies that are here, by the number that all games of a party know them by
var everyone: Array[Fighter] = []
var marks: InkMarks
var camera: FightCamera
var missiles: Missiles
var warnings: Warnings
var impact: Impact
var music: Music
var marker: LeapMarker
var scenery: Node3D
var start_at: Vector3 = Vector3.ZERO
var hud: FightHud
var shared: SharedFight
var tuning: TuningPanel
var practice: PracticePanel
var bot: Bot = Bot.new(self)
var place: int = 0  ## grows with every new place, so that all games of a party talk about the same one
var tide: int = 0  ## how far the fight has come; what the numbers mean is up to the stage
var plan: Dictionary = {}  ## what the present place was built from
var now: float = 0.0
var ready_to_play: bool = false
var auto_play: bool = false
var counts: Dictionary[String, int] = {"hits": 0, "parries": 0, "breaks": 0, "finishers": 0}
var _striking: float = 0.0  ## seconds that the attack button has been down
var last_blow: Dictionary = {}  ## the move that hit the hero last
var stats: FrameStats = FrameStats.new(100000)
var seconds: float = -1.0
var fought: float = 0.0
var _leap_held: float = 0.0  ## seconds
var _players: int = 1
var _next_result: float = 0.0


func _ready() -> void:
	Fighter.land = Terrain.new()
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.929, 0.902, 0.839)
	add_child(world)
	camera = FightCamera.new()
	add_child(camera)
	camera.jump_to(Vector3.ZERO)
	marks = InkMarks.new()
	add_child(marks)
	warnings = Warnings.new()
	add_child(warnings)
	marker = LeapMarker.new()
	add_child(marker)
	missiles = Missiles.new()
	add_child(missiles)
	hero = Fighter.new("Hero", ["tingyu", "hanyue"], "Sword", 200.0, 16)
	hero.appearance = Appearance.usual(Party.look)
	hero.endless_qi = false
	hero.kit = Kit.new()
	hero.swims = true
	add_child(hero)
	missiles.crowd = hero.foes
	everyone.append(hero)
	hero.struck.connect(_on_struck)
	shared = SharedFight.new(self)
	add_child(shared)
	hero.report = shared.report
	var sound: FightSound = FightSound.new()
	add_child(sound)
	music = Music.new()
	add_child(music)
	impact = Impact.new(marks, camera, sound, hero)
	add_child(impact)
	_furnish()
	hud = FightHud.new(self)
	add_child(hud)
	tuning = TuningPanel.new(hero)
	hud.add_child(tuning)
	practice = PracticePanel.new(self)
	hud.add_child(practice)
	Events.hit_landed.connect(func(hit: Dictionary) -> void:
		counts["hits"] += int(hit["attacker"] == hero)
		if hit["target"] == hero:
			last_blow = hit["move"])
	Events.parried.connect(func(hit: Dictionary) -> void: counts["parries"] += int(hit["target"] == hero))
	Events.posture_broken.connect(func(who: Fighter) -> void: counts["breaks"] += int(who != hero))
	Events.art_shown.connect(_on_art)
	Events.finished.connect(func(hit: Dictionary) -> void: counts["finishers"] += int(hit["attacker"] == hero))
	var options: Dictionary[String, String] = StartOptions.all()
	_dress_hero(options)
	present()
	practice.visible = options.get("panel", "0") == "1"
	auto_play = options.get("auto", "0") == "1"
	seconds = float(options.get("seconds", "-1"))
	_players = int(options.get("players", "1"))
	_warm_up(options)


## Builds the scenery of a layout, or the bare clearing for {}.
func set_place(layout: Dictionary) -> void:
	if scenery != null:
		remove_child(scenery)
		scenery.queue_free()
	if layout.is_empty():
		scenery = Grove.new()
		Fighter.land = Terrain.new()
	else:
		scenery = Place.new(layout)
		Fighter.land = (scenery as Place).terrain
	missiles.things = things()
	add_child(scenery)
	var from: Array = layout.get("start", [0.0, 0.0])
	start_at = Vector3(from[0], 0, from[1])
	marks.clear()
	impact.planted.clear()
	if ready_to_play:
		camera.jump_to(start_at)


## Where this player begins.
func start_place(id: int = Party.me) -> Vector3:
	return start_at + SharedFight.STARTS[maxi(id - 1, 0) % SharedFight.STARTS.size()]


# --- What each stage does its own way

## Builds the scenery, and enemies that are there from the start.
func _furnish() -> void:
	pass


func _begin_play(_options: Dictionary[String, String]) -> void:
	pass


## Moves the enemies, in every game.
func _move_foes(_delta: float) -> void:
	pass


## The keeper, or the party itself, builds a new place. `new_plan` comes from another game, so take nothing for granted.
func go(new_place: int, new_plan: Dictionary) -> void:
	place = new_place
	plan = new_plan


## News from the keeper about how far the fight has come.
func set_tide(level: int) -> void:
	tide = level


## Everybody is down; only the keeper hears of it.
func all_down() -> void:
	pass


## The last word of the keeper after everybody was down.
func start_again() -> void:
	pass


## Buttons for the corner.
func fill_menu(_hud: FightHud, _rows: Node) -> void:
	pass


func can_practise() -> bool:
	return false


## Marks above places: {at, seal, text, ink}. Those out of sight are shown at the edge.
func signs() -> Array[Dictionary]:
	return []


## What the hero has to do, see QuestList: {id, main, tag, name, text, at}.
func quests() -> Array[Dictionary]:
	return []


## Marks for the small map: {at, kind}, see MiniMap.
func map_points() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	for foe: Foe in foes:
		if foe.alive() and not foe.waiting and foe.visible and not foe.unseen:
			made.append({"at": foe.position, "kind": "foe"})
	for ally: Ally in shared.allies.values():
		made.append({"at": ally.position, "kind": "friend"})
	return made


## What lies over the part of the small map that nobody has seen, or null.
func map_veil() -> Texture2D:
	return null


## The page with the map, where there is one.
func open_map() -> void:
	pass


## The medicine under its button: {id, count, left, wait: 0 to 1}, or {} where there is none.
func remedy() -> Dictionary:
	return {}


func use_remedy() -> void:
	pass


## The piece of music and the sound of the place that fit now.
func mood() -> PackedStringArray:
	var danger: bool = foes.any(func(foe: Foe) -> bool: return foe.alive() and not foe.waiting and foe.rank() == "boss")
	return ["boss" if danger else "fight", "wind"]


## A line at the top of the screen.
func status() -> String:
	return ""


## What to do now, in larger letters than the line at the top.
func lesson() -> String:
	return ""


## The colour of the light, laid over everything that is not paper.
func light() -> Color:
	return Color.WHITE


## Somebody or something the hero can turn to here: {text, call}, or {}.
func nearby() -> Dictionary:
	return {}


## What the back button of a phone and Esc do. False when there is nothing to close.
func back() -> bool:
	if hud.settings.visible:
		hud.settings.close()
	elif hud.party.visible:
		hud.party.visible = false
	else:
		return close_panels()
	return true


## The training and tuning panels. False when neither was open.
func close_panels() -> bool:
	var open: bool = practice.visible or tuning.visible
	practice.visible = false
	tuning.visible = false
	return open


## What the Start button does, in a word.
## How many things wait for the player in the hero's book.
func waiting() -> int:
	return 0


## More for the page "Game" of the settings.
func fill_pause(_column: Node) -> void:
	pass


func start_means() -> String:
	return "this menu"


## What becomes of the present game when the player leaves for the main menu.
func leaving() -> String:
	return ""


## Before another stage opens.
func put_away() -> void:
	if Party.together():
		Party.leave()


## Whether the tuning and training screens make sense here, with their numbers.
func shows_tally() -> bool:
	return true


## Whether the small map belongs here.
func shows_map() -> bool:
	return false


## What a test wants to know at the end.
func _result() -> Dictionary:
	return {}


# --- Setting up

func _dress_hero(options: Dictionary[String, String]) -> void:
	var build: Build = Build.new()
	if StyleData.inners().has(options.get("inner", "")):
		build.inner = options["inner"]
	build.inner_tier = clampi(int(options.get("inner_tier", options.get("tier", "0"))), 0, Build.TOP)
	for id: String in StyleData.player_styles():
		build.style_tiers[id] = clampi(int(options.get("tier", "0")), 0, Build.TOP)
	Signature.deaf = options.get("accord", "") == "0"
	var picks: Array[int] = Ways.tidy(Array(options.get("ways", "").split(",", false)).map(func(one: String) -> int: return int(one)))
	for id: String in StyleData.player_styles():
		build.ways[id] = picks.duplicate()
	build.inner_way = clampi(int(options.get("inner_way", "-1")), Ways.NONE, 1)
	var points: Dictionary = {}
	for id: String in Attributes.ids():
		points[id] = float(options.get(id, "0"))
	build.extra = Attributes.gives(int(options.get("level", "1")), Attributes.tidy(points, 99))
	build.feats = Attributes.feats(Attributes.tidy(points, 99))
	build.epiphanies = Epiphanies.tidy(Array(options.get("epiphanies", "").split(",", false)))
	for one: String in options.get("stones", "").split(",", false):  # stones=robe:frost,shoes:wind+
		build.stones[one.get_slice(":", 0)] = one.get_slice(":", 1)
	for one: String in options.get("extra", "").split(",", false):  # like equipment: extra=damage:0.1,life:0.2
		build.extra[one.get_slice(":", 0)] = build.extra.get(one.get_slice(":", 0), 0.0) + float(one.get_slice(":", 1))
	hero.learn(build, Attributes.life(build.extra))
	for i: int in 2:
		var wanted: String = options.get("style%d" % (i + 1), "")
		if StyleData.player_styles().has(wanted):
			if options.has("ways%d" % (i + 1)):
				build.ways[wanted] = Ways.tidy(Array(options["ways%d" % (i + 1)].split(",", false)).map(func(one: String) -> int: return int(one)))
			hero.arm(i, wanted)


func _warm_up(options: Dictionary[String, String]) -> void:
	var people: Array[Person] = []
	var strokes: Array[RibbonStroke] = []
	for who: Fighter in everyone:
		people.append(who)
		strokes.append_array(who.strokes)
	var warm_up: WarmUp = WarmUp.new(marks, people, strokes, camera.basis.z)
	add_child(warm_up)
	marker.show_it(Vector3(-2, 0, 0), Vector3(2, 0, 0), 0.0)
	impact.rehearse()
	missiles.spirits.rehearse(camera.position - camera.basis.z * 14.0)
	await warm_up.done
	missiles.spirits.end_rehearsal()
	marker.hide_it()
	impact.end_rehearsal()
	for who: Fighter in everyone:
		who.rise()
	now = 10.0
	ready_to_play = true
	_begin_play(options)
	print("ARENA_READY")
	_meet(options)


func _meet(options: Dictionary[String, String]) -> void:
	# A link must not be able to send players to a strange server.
	if not OS.has_feature("web") or JavaScriptBridge.eval("['localhost', '127.0.0.1'].includes(location.hostname)"):
		Party.address = options.get("relay", "")
		Party.lag = float(options.get("lag", "0")) / 1000.0
		Party.loss = float(options.get("loss", "0")) / 100.0
		Party.no_direct = options.get("direct", "1") == "0"
	Party.began.connect(func() -> void: print("PARTY_ROOM ", Party.room))
	if options.get("host", "0") == "1":
		Party.open_room()
	elif options.get("room", "").is_valid_int():
		hud.party.visible = true
		Party.join(options["room"])


## Every game settles only what its own hero does and suffers.
func _on_struck(from: Fighter, window: Dictionary) -> void:
	_sweep(from, window)
	missiles.handle(from, window, from.foes if from == hero or from is Follower else _in_the_way())


## Whom the blows of enemies can hurt in this game.
func _in_the_way() -> Array[Fighter]:
	return [hero]


## Every blow that is seen cuts and breaks what stands in its way.
func _sweep(from: Fighter, window: Dictionary) -> void:
	if things() != null:
		things().sweep(from, window)


## What can be broken here, or null.
func things() -> Breakables:
	return (scenery as Place).things if scenery is Place else null


func put_foes(some: Array[Foe]) -> void:
	for foe: Foe in some:
		foe.number = numbered.size()
		_put_foe(foe)
	shared.new_place()


func _put_foe(foe: Foe) -> void:
	numbered[foe.number] = foe
	foe.life = place * Foe.PLACE
	add_child(foe)
	foes.append(foe)
	everyone.append(foe)
	foe.step = 0.03 if Settings.low_detail() and foe.rank() != "boss" else 0.0
	foe.foes = [hero]
	foe.foes.append_array(shared.allies.values())
	foe.struck.connect(_on_struck)
	foe.report = shared.report
	hero.foes.append(foe)
	shared.watch(foe)
	foe.hand_to(shared.keeps())


## They are too far away to matter.
func take_away(some: Array[Foe]) -> void:
	for foe: Foe in some:
		numbered.erase(foe.number)
		foes.erase(foe)
		everyone.erase(foe)
		hero.foes.erase(foe)
		foe.queue_free()


## The keeper speaks of an enemy that is not here.
func missing(_number: int) -> void:
	pass


## The enemy with this number is dead, whether it is here or not.
func on_death(_number: int) -> void:
	pass


## The numbers of all that have died where not everybody can have seen it.
func all_fallen() -> PackedInt32Array:
	return []


func clear_foes() -> void:
	missiles.clear()
	if hero.way_art != null:
		hero.way_art.clear()
		for id: String in hero.signs:
			hero.signs[id].clear()
		hero.feat_art.clear()
		hero.stone_art.clear()
	for foe: Foe in foes:
		everyone.erase(foe)
		hero.foes.erase(foe)
		foe.queue_free()
	foes.clear()
	numbered.clear()
	warnings.show_all(foes)
	shared.new_place()


## A friend's hero comes in.
func welcome(ally: Ally) -> void:
	add_child(ally)
	everyone.append(ally)
	ally.struck.connect(missiles.show_only)
	ally.struck.connect(_sweep)
	for foe: Foe in foes:
		foe.foes.append(ally)


func farewell(ally: Ally) -> void:
	everyone.erase(ally)
	for foe: Foe in foes:
		foe.foes.erase(ally)


## The hero's build or styles have changed: friends must know.
func present() -> void:
	Party.about_me = {"appearance": hero.appearance, "shown": hero.shown, "build": hero.build.to_wire(), "styles": hero.styles.map(func(style: Dictionary) -> String: return style["id"])}
	Party.introduce()


func next_look() -> void:
	Party.look = (Party.look + 1) % Appearance.lists()["usual"].size()
	hero.dress_up(Appearance.usual(Party.look), hero.shown)
	present()


# --- Every frame

func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_T and can_practise():
			tuning.visible = not tuning.visible
			return
		if key.physical_keycode == KEY_G and can_practise():
			practice.visible = not practice.visible
			return
		if key.physical_keycode == KEY_P:
			hud.party.visible = not hud.party.visible
			return
		if key.physical_keycode == KEY_ESCAPE:
			back()
			return
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_O or pad != null and pad.pressed and pad.button_index == JOY_BUTTON_BACK:
		if hud.settings.visible:
			hud.settings.close()
		else:
			hud.settings.open()
		return
	if hud.settings.visible:
		return
	if pad != null and pad.pressed and pad.button_index == JOY_BUTTON_START:
		if not back():
			hud.pad_menu = not hud.pad_menu
		return
	if event is InputEventMouseButton:
		get_viewport().gui_release_focus()  # done typing
	var action: String = Settings.action_of(event)
	if action != "":
		act(action)
		get_viewport().set_input_as_handled()


func act(action: String) -> void:
	if action == "map":
		if ready_to_play and shows_map():
			open_map()
	elif keeps_still():
		resists(action)
	elif ready_to_play and not auto_play and action == "remedy":
		use_remedy()
	elif ready_to_play and not auto_play:
		hero.press(action, now)
		if action == "light":
			_striking = 0.001


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and ready_to_play and not back():
		get_tree().quit()


## Whether the hero does nothing now but watch or breathe, whatever is pressed.
func keeps_still() -> bool:
	return false


## And this was pressed all the same.
func resists(_action: String) -> void:
	pass


## Alone, the fight waits while the settings are open. With friends in the room it cannot.
func rests() -> bool:
	return hud.settings.visible and Party.friends().is_empty()


## Metres that the camera goes back here, to show more.
func steps_back() -> float:
	return 0.0


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	stats.add(delta * 1000.0)
	var fits: PackedStringArray = mood()
	music.want(fits[0], fits[1])
	if rests():
		return
	# A slow phone draws fewer frames, but its fight goes on at full speed: a long frame passes in several steps.
	delta = minf(delta, HITCH)
	var steps: int = maxi(ceili(delta / STEP - 0.001), 1)
	for i: int in steps:
		_go_on(delta / steps)
	_show(delta)
	_report(delta)


## One step of the fight.
func _go_on(delta: float) -> void:
	now += delta
	if auto_play:
		bot.play(delta)
	else:
		var stick: Vector2 = Settings.stick()
		hero.wish = Vector3(stick.x, 0, stick.y)
		hero.aim = _aim()
		if keeps_still():
			hero.wish = Vector3.ZERO
		else:
			_aim_leap(delta)
			_keep_striking(delta)
	# The hero goes first, so a parry pressed now meets a blow that lands in this frame.
	hero.advance(delta, now, camera.basis.z)
	for ally: Ally in shared.allies.values():
		ally.advance(delta, now, camera.basis.z)
	_move_foes(delta)
	missiles.tick(delta, now, camera.basis.z)
	camera.back = maxf(4.5 if missiles.spirits.busy() else 0.0, steps_back())
	if things() != null:
		things().tick(delta, everyone)
	_keep_apart()
	shared.tick(delta)
	for who: Fighter in everyone:
		who.tick_strokes(now)


## What is seen of it, once for every frame.
func _show(delta: float) -> void:
	var places: PackedVector3Array = []
	for who: Fighter in everyone:
		if who.visible:
			var below: float = who.position.y
			if who.leap != null or who.climbing:
				below = maxf(Fighter.land.surface(Fighter.flat(who.position), below), 0.0)
			places.append(Vector3(who.position.x, below, who.position.z))
	marks.shadows(places)
	marks.tick(now)
	warnings.show_all(foes)
	impact.tick(now)
	camera.follow(hero.position, delta)
	Ink.look_at(hero.position)


## Two feats of a hero change what the enemies do, in every game: an image draws them, and slow time holds them.
func _on_art(who: Fighter, what: String, at: Vector3, _direction: Vector3, _size: float) -> void:
	if not what in ["decoy", "still"] or who is Foe:
		return
	for foe: Foe in foes:
		if not foe.alive():
			continue
		if what == "still" and foe.position.distance_to(at) < FeatArt.STILL_REACH:
			foe.slowed = FeatArt.STILL_TIME
		elif what == "decoy" and foe.position.distance_to(at) < 9.0 and (foe.mind == null or foe.mind.target == who or foe.mind.target == null):
			foe.lure(at, FeatArt.IMAGE_TIME)


## The nearest hero still standing.
func nearest(foe: Foe) -> Fighter:
	var best: Fighter = hero
	var least: float = INF
	for one: Fighter in foe.foes:
		var far: float = one.position.distance_to(foe.position)
		if one.alive() and far < least:
			best = one
			least = far
	return best


## Once the seconds are over the bot rests. The results that follow then stay the same, and those of friends must agree.
func _report(delta: float) -> void:
	if seconds <= 0.0 or fought == 0.0 and Party.members.size() < _players and _players > 1:
		return
	fought += delta
	if fought < seconds + (6.0 if _players > 1 else 0.0) or now < _next_result:
		return
	_next_result = now + 1.0
	var result: Dictionary = {}
	result.merge(counts)
	result.merge({"fps": snappedf(stats.fps(), 0.1), "worstMs": snappedf(stats.worst(), 0.1), "problems": StyleData.problems.size()})
	result.merge(_result())
	if Party.together():
		var known: Array = shared.deaths.keys()
		known.sort()
		var fallen: PackedInt32Array = all_fallen()
		fallen.sort()
		result.merge({"me": Party.me, "keeper": shared.keeper, "term": shared.term, "friends": Party.friends(),
			"direct": Party.friends().filter(Party.is_direct).size(), "deaths": known, "place": place, "tide": tide,
			# Far apart in a zone each game has other enemies around it, so there only the fallen can be compared.
			"lives": Array(fallen) if map_veil() != null else foes.map(func(foe: Foe) -> int: return foe.life),
			"alive": [] if map_veil() != null else foes.map(func(foe: Foe) -> bool: return foe.alive())})
	print("ARENA_RESULT ", JSON.stringify(result))


func _keep_apart() -> void:
	for i: int in everyone.size():
		for j: int in range(i + 1, everyone.size()):
			var a: Fighter = everyone[i]
			var b: Fighter = everyone[j]
			if not a.alive() or not b.alive() or not a.mine and not b.mine or a.state == Fighter.Kind.DODGE or a.running_move().get("through", false) \
					or b.running_move().get("through", false):
				continue
			var gap: Vector3 = b.position - a.position
			if absf(gap.y) > 1.4:
				continue
			gap.y = 0.0
			var close: float = Fighter.RADIUS * 1.9 - gap.length()
			if a.beast or b.beast:
				var here: Vector2 = a.near(Fighter.flat(b.position))
				close = (a.girth + b.girth) * 0.95 - here.distance_to(b.near(here))
			if close > 0.0:
				var way: Vector3 = gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT
				# Somebody whom another game moves stays where that game puts them.
				if b.mine:
					b.position += way * close * 0.7
				if a.mine:
					a.position -= way * close * (0.3 if b.mine else 0.7)


## A press that stays down goes on with the chain. It counts from the press, so a click on a panel never starts it.
func _keep_striking(delta: float) -> void:
	if _striking <= 0.0:
		return
	if not Settings.light_held() or hud.covered or hud.screen_open():
		_striking = 0.0
		return
	_striking += delta
	if _striking > HOLD and _leap_held == 0.0:
		hero.keep_striking(now)


## Holding the button shows where the leap will end; letting go leaps. Held against a wall, the hero runs up it.
func _aim_leap(delta: float) -> void:
	if not Settings.leap_held():
		if _leap_held > 0.0 and hero.climbs and hero.leap_goal != Vector3.INF:
			hero.press("leap", now)
		_leap_held = 0.0
		hero.climbs = false
		marker.hide_it()
		return
	if _leap_held == 0.0:
		hero.climbs = true
	_leap_held += delta
	if not hero.alive() or not hero.climbs:
		marker.hide_it()
		return
	if Settings.on_touch and Settings.touch_leap_way.length() > 0.2:
		var there: Vector2 = Settings.touch_leap_way * Leap.REACH
		hero.leap_goal = Fighter.land.landing(hero.position, hero.position + Vector3(there.x, 0, there.y), true)
	elif Settings.on_pad or Settings.on_touch:
		var stick: Vector2 = Settings.stick()
		var way: Vector3 = Vector3(stick.x, 0, stick.y) if stick.length() > 0.2 else hero.facing()
		hero.leap_goal = Fighter.land.landing(hero.position, hero.position + way.normalized() * minf(3.5 + _leap_held * 10.0, Leap.REACH), true)
	else:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var from: Vector3 = camera.project_ray_origin(mouse)
		hero.leap_goal = Fighter.land.landing(hero.position, Fighter.land.ray(from, camera.project_ray_normal(mouse)))
	marker.show_it(hero.position, hero.leap_goal, now)


func _aim() -> Vector3:
	if Settings.on_pad or Settings.on_touch:
		var stick: Vector2 = Settings.aim_stick()
		if stick == Vector2.ZERO:
			stick = Settings.stick()
		return Vector3(stick.x, 0, stick.y) if stick.length() > 0.2 else hero.facing()
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var spot: Variant = Plane(Vector3.UP, hero.position.y).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if spot is Vector3 and hero.position.distance_to(spot) > 0.2:
		return spot - hero.position
	return hero.facing()
