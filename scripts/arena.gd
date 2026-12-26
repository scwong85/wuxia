class_name Arena
extends Node3D
## A place to hit dummies, alone or with up to three friends.
##
## Options (see StartOptions): auto=1 lets the hero fight by itself, attack=1 lets the dummies attack,
## seconds=20 prints ARENA_RESULT after that long, room=123456 joins a party, host=1 opens one, players=4 waits for that many
## before the seconds count. inner=chiyao, tier=0..3, style1=caiyun and style2=... choose the build. For tests: relay=<address>, lag=100 and loss=5 (ms and percent), direct=0.

const CAST: Array[Array] = [
	["Bandit", "dummy_sabre", "", Vector3(0.0, 0, -2.6), 1.0],
	["Monk", "dummy_fist", "", Vector3(3.0, 0, -1.2), 1.0],
	["Brute", "dummy_sabre", "", Vector3(-3.0, 0, -1.2), 1.14],
	["Lady", "dummy_sabre", "Sword", Vector3(-1.7, 0, 2.2), 0.96],
	["Bandit", "dummy_sabre", "", Vector3(1.7, 0, 2.2), 1.0],
]
const LOOKS: PackedStringArray = ["Hero", "Lady", "Monk"]

var hero: Fighter
var dummies: Array[Dummy] = []
var everyone: Array[Fighter] = []
var marks: InkMarks
var camera: FightCamera
var missiles: Missiles
var impact: Impact
var hud: FightHud
var shared: SharedFight
var attacks: bool = false
var tuning: TuningPanel
var practice: PracticePanel
var now: float = 0.0
var ready_to_play: bool = false
var auto_play: bool = false
var counts: Dictionary[String, int] = {"hits": 0, "parries": 0, "breaks": 0, "finishers": 0}
var _turn: int = 0
var _next_auto: float = 0.0
var _auto_count: int = 0
var _stats: FrameStats = FrameStats.new(100000)
var _seconds: float = -1.0
var _players: int = 1
var _fought: float = 0.0
var _next_result: float = 0.0


func _ready() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.929, 0.902, 0.839)
	add_child(world)
	add_child(Grove.new())
	camera = FightCamera.new()
	add_child(camera)
	camera.jump_to(Vector3.ZERO)
	marks = InkMarks.new()
	add_child(marks)
	missiles = Missiles.new()
	add_child(missiles)
	hero = Fighter.new("Hero", ["tingyu", "hanyue"], "Sword", 200.0, 16)
	hero.endless_qi = false
	add_child(hero)
	for one: Array in CAST:
		var dummy: Dummy = Dummy.new(one[0], one[1], one[2], one[3], one[4])
		add_child(dummy)
		dummies.append(dummy)
		dummy.foes = [hero]
		hero.foes.append(dummy)
	everyone.append(hero)
	everyone.append_array(dummies)
	for who: Fighter in everyone:
		# Every game settles only what its own hero does and suffers.
		who.struck.connect(func(from: Fighter, window: Dictionary) -> void:
			var targets: Array[Fighter] = [hero]
			missiles.handle(from, window, from.foes if from == hero else targets))
	shared = SharedFight.new(self)
	add_child(shared)
	for who: Fighter in everyone:
		who.report = shared.report
	var sound: FightSound = FightSound.new()
	add_child(sound)
	impact = Impact.new(marks, camera, sound, hero)
	add_child(impact)
	hud = FightHud.new(self)
	add_child(hud)
	tuning = TuningPanel.new(hero)
	hud.add_child(tuning)
	practice = PracticePanel.new(self)
	hud.add_child(practice)
	Events.hit_landed.connect(func(hit: Dictionary) -> void: counts["hits"] += int(hit["attacker"] == hero))
	Events.parried.connect(func(hit: Dictionary) -> void: counts["parries"] += int(hit["target"] == hero))
	Events.posture_broken.connect(func(who: Fighter) -> void: counts["breaks"] += int(who != hero))
	Events.finished.connect(func(hit: Dictionary) -> void: counts["finishers"] += int(hit["attacker"] == hero))
	var options: Dictionary[String, String] = StartOptions.all()
	var build: Build = Build.new()
	if StyleData.inners().has(options.get("inner", "")):
		build.inner = options["inner"]
	build.inner_tier = clampi(int(options.get("tier", "0")), 0, Build.TOP)
	for id: String in StyleData.player_styles():
		build.style_tiers[id] = build.inner_tier
	hero.learn(build)
	for i: int in 2:
		var wanted: String = options.get("style%d" % (i + 1), "")
		if StyleData.player_styles().has(wanted):
			hero.arm(i, wanted)
	present()
	practice.visible = options.get("panel", "0") == "1"
	auto_play = options.get("auto", "0") == "1"
	_seconds = float(options.get("seconds", "-1"))
	_players = int(options.get("players", "1"))
	show_attacks(options.get("attack", "0") == "1")
	_warm_up()


func _warm_up() -> void:
	var people: Array[Person] = []
	var strokes: Array[RibbonStroke] = []
	for who: Fighter in everyone:
		people.append(who)
		strokes.append_array(who.strokes)
	var warm_up: WarmUp = WarmUp.new(marks, people, strokes, camera.basis.z)
	add_child(warm_up)
	await warm_up.done
	for who: Fighter in everyone:
		who.rise()
	now = 10.0
	ready_to_play = true
	print("ARENA_READY")
	_meet(StartOptions.all())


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


## A friend's hero comes into the arena.
func welcome(ally: Ally) -> void:
	add_child(ally)
	everyone.append(ally)
	ally.struck.connect(missiles.show_only)
	for dummy: Dummy in dummies:
		dummy.foes.append(ally)


func farewell(ally: Ally) -> void:
	everyone.erase(ally)
	for dummy: Dummy in dummies:
		dummy.foes.erase(ally)


func set_attacks(on: bool) -> void:
	show_attacks(on)
	shared.set_attacks(on)


func show_attacks(on: bool) -> void:
	attacks = on
	for dummy: Dummy in dummies:
		dummy.attacks = on


## The hero's build or styles have changed: friends must know.
func present() -> void:
	Party.about_me = {"build": hero.build.to_wire(), "styles": hero.styles.map(func(style: Dictionary) -> String: return style["id"])}
	Party.introduce()


func next_look() -> void:
	Party.look = (Party.look + 1) % LOOKS.size()
	hero.wear(LOOKS[Party.look])
	Party.introduce()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_T:
			tuning.visible = not tuning.visible
			return
		if key.physical_keycode == KEY_G:
			practice.visible = not practice.visible
			return
		if key.physical_keycode == KEY_P:
			hud.party.visible = not hud.party.visible
			return
	if event is InputEventMouseButton:
		get_viewport().gui_release_focus()  # done typing
	var action: String = Settings.action_of(event)
	if action != "" and ready_to_play and not auto_play:
		hero.press(action, now)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not ready_to_play:
		return
	_stats.add(delta * 1000.0)
	delta = minf(delta, 0.1)
	now += delta
	if auto_play:
		_fight_alone()
	else:
		var stick: Vector2 = Settings.stick()
		hero.wish = Vector3(stick.x, 0, stick.y)
		hero.aim = _aim()
	# The hero goes first, so a parry pressed now meets a blow that lands in this frame.
	hero.advance(delta, now, camera.basis.z)
	for ally: Ally in shared.allies.values():
		ally.advance(delta, now, camera.basis.z)
	_move_dummies(delta)
	missiles.tick(delta, now, camera.basis.z)
	_keep_apart()
	shared.tick(delta)
	var places: PackedVector3Array = []
	for who: Fighter in everyone:
		who.tick_strokes(now)
		places.append(who.position)
	marks.shadows(places)
	marks.tick(now)
	impact.tick(now)
	camera.follow(hero.position, delta)
	_report(delta)


func _move_dummies(delta: float) -> void:
	if not shared.keeps():
		for dummy: Dummy in dummies:
			dummy.advance(delta, now, camera.basis.z)
		return
	# The dummies take turns: only one comes at a time.
	if dummies[_turn].state != Fighter.Kind.FREE and dummies[_turn].state != Fighter.Kind.ATTACK:
		_turn = (_turn + 1) % dummies.size()
	for i: int in dummies.size():
		var was: FormClock = dummies[i].form
		dummies[i].think(delta, _nearest(dummies[i]), i == _turn)
		dummies[i].advance(delta, now, camera.basis.z)
		if i == _turn and was != null and dummies[i].form == null:
			_turn = (_turn + 1) % dummies.size()


## The nearest hero still standing.
func _nearest(dummy: Dummy) -> Fighter:
	var best: Fighter = hero
	var least: float = INF
	for one: Fighter in dummy.foes:
		var far: float = one.position.distance_to(dummy.position)
		if one.alive() and far < least:
			best = one
			least = far
	return best


## Once the seconds are over the bot rests. The results that follow then stay the same, and those of friends must agree.
func _report(delta: float) -> void:
	if _seconds <= 0.0 or _fought == 0.0 and Party.members.size() < _players and _players > 1:
		return
	_fought += delta
	if _fought < _seconds + (6.0 if _players > 1 else 0.0) or now < _next_result:
		return
	_next_result = now + 1.0
	var result: Dictionary = {}
	result.merge(counts)
	result.merge({"fps": snappedf(_stats.fps(), 0.1), "worstMs": snappedf(_stats.worst(), 0.1), "problems": StyleData.problems.size()})
	if Party.together():
		var known: Array = shared.deaths.keys()
		known.sort()
		result.merge({"me": Party.me, "keeper": shared.keeper, "term": shared.term, "friends": Party.friends(),
			"direct": Party.friends().filter(Party.is_direct).size(), "deaths": known,
			"lives": dummies.map(func(dummy: Dummy) -> int: return dummy.life),
			"alive": dummies.map(func(dummy: Dummy) -> bool: return dummy.alive())})
	print("ARENA_RESULT ", JSON.stringify(result))


func _keep_apart() -> void:
	for i: int in everyone.size():
		for j: int in range(i + 1, everyone.size()):
			var a: Fighter = everyone[i]
			var b: Fighter = everyone[j]
			if not a.alive() or not b.alive() or not a.mine and not b.mine or a.state == Fighter.Kind.DODGE or a.running_move().get("through", false):
				continue
			var gap: Vector3 = b.position - a.position
			gap.y = 0.0
			var close: float = Fighter.RADIUS * 1.9 - gap.length()
			if close > 0.0:
				var way: Vector3 = gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT
				# Somebody whom another game moves stays where that game puts them.
				if b.mine:
					b.position += way * close * 0.7
				if a.mine:
					a.position -= way * close * (0.3 if b.mine else 0.7)


func _aim() -> Vector3:
	if Settings.on_pad:
		var stick: Vector2 = Settings.aim_stick()
		if stick == Vector2.ZERO:
			stick = Settings.stick()
		return Vector3(stick.x, 0, stick.y) if stick.length() > 0.2 else hero.facing()
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var spot: Variant = Plane.PLANE_XZ.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if spot is Vector3 and hero.position.distance_to(spot) > 0.2:
		return spot - hero.position
	return hero.facing()


## A simple bot for tests and films: it parries what comes, finishes what is broken and shows every form.
func _fight_alone() -> void:
	hero.wish = Vector3.ZERO
	if _seconds > 0.0 and _fought > _seconds or not hero.alive():
		return
	for ally: Ally in shared.allies.values():
		if not ally.alive() and ally.position.distance_to(hero.position) < 12.0:
			var there: Vector3 = ally.position - hero.position
			hero.wish = there.normalized() if there.length() > 1.2 else Vector3.ZERO
			return
	var near: Dummy = null
	var least: float = INF
	for dummy: Dummy in dummies:
		var far: float = hero.position.distance_to(dummy.position)
		if dummy.winding_up() and far < 3.2 and hero.state != Fighter.Kind.HURT:
			var left: float = dummy.form.windows[0]["from"] - dummy.form.ms
			if left < 90.0:
				hero.aim = dummy.position - hero.position
				hero.press("parry", now)
			if left < 500.0:
				return
		# A broken enemy is worth a walk.
		var cost: float = far - (6.0 if dummy.state == Fighter.Kind.BROKEN else 0.0)
		if dummy.alive() and cost < least:
			near = dummy
			least = cost
	if near == null:
		return
	var way: Vector3 = near.position - hero.position
	way.y = 0.0
	hero.aim = way
	if way.length() > 2.0 and hero.state == Fighter.Kind.FREE:
		hero.wish = way.normalized()
	if now < _next_auto or way.length() > 2.6:
		return
	var plan: PackedStringArray = ["light", "light", "light", "form_1", "light", "form_2", "light", "form_3", "light", "light", "form_4",
		"swap", "light", "form_5"]
	hero.press("light" if near.state == Fighter.Kind.BROKEN else plan[_auto_count % plan.size()], now)
	_next_auto = now + 0.3
	_auto_count += 1
