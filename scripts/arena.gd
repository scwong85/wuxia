class_name Arena
extends Node3D
## Milestone 1: a place to hit dummies until it feels good.
##
## Options (see StartOptions): auto=1 lets the hero fight by itself, attack=1 lets the dummies attack,
## seconds=20 prints ARENA_RESULT after that long.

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
var impact: Impact
var hud: FightHud
var tuning: TuningPanel
var now: float = 0.0
var ready_to_play: bool = false
var auto_play: bool = false
var counts: Dictionary[String, int] = {"hits": 0, "parries": 0, "breaks": 0, "finishers": 0}
var _look: int = 0
var _turn: int = 0
var _next_auto: float = 0.0
var _auto_count: int = 0
var _stats: FrameStats = FrameStats.new(100000)
var _seconds: float = -1.0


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
	hero = Fighter.new("Hero", ["tingyu", "hanyue"])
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
		who.struck.connect(func(from: Fighter, window: Dictionary) -> void: HitResolver.resolve(from, window, from.foes))
	var sound: FightSound = FightSound.new()
	add_child(sound)
	impact = Impact.new(marks, camera, sound, hero)
	add_child(impact)
	hud = FightHud.new(self)
	add_child(hud)
	tuning = TuningPanel.new(hero)
	hud.add_child(tuning)
	Events.hit_landed.connect(func(hit: Dictionary) -> void: counts["hits"] += int(hit["attacker"] == hero))
	Events.parried.connect(func(hit: Dictionary) -> void: counts["parries"] += int(hit["target"] == hero))
	Events.posture_broken.connect(func(who: Fighter) -> void: counts["breaks"] += int(who != hero))
	Events.finished.connect(func(_hit: Dictionary) -> void: counts["finishers"] += 1)
	var options: Dictionary[String, String] = StartOptions.all()
	auto_play = options.get("auto", "0") == "1"
	_seconds = float(options.get("seconds", "-1"))
	set_attacks(options.get("attack", "0") == "1")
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


func set_attacks(on: bool) -> void:
	for dummy: Dummy in dummies:
		dummy.attacks = on


func next_look() -> void:
	_look = (_look + 1) % LOOKS.size()
	hero.wear(LOOKS[_look])


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_T:
		tuning.visible = not tuning.visible
		return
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
	# The dummies take turns: only one comes at a time.
	if dummies[_turn].state != Fighter.Kind.FREE and dummies[_turn].state != Fighter.Kind.ATTACK:
		_turn = (_turn + 1) % dummies.size()
	for i: int in dummies.size():
		var was: FormClock = dummies[i].form
		dummies[i].think(delta, hero, i == _turn)
		dummies[i].advance(delta, now, camera.basis.z)
		if i == _turn and was != null and dummies[i].form == null:
			_turn = (_turn + 1) % dummies.size()
	_keep_apart()
	var places: PackedVector3Array = []
	for who: Fighter in everyone:
		who.tick_strokes(now)
		places.append(who.position)
	marks.shadows(places)
	marks.tick(now)
	impact.tick(now)
	camera.follow(hero.position, delta)
	if _seconds > 0.0 and now - 10.0 > _seconds:
		_seconds = -1.0
		var result: Dictionary = counts.duplicate()
		result.merge({"fps": snappedf(_stats.fps(), 0.1), "worstMs": snappedf(_stats.worst(), 0.1), "problems": StyleData.problems.size()})
		print("ARENA_RESULT ", JSON.stringify(result))


func _keep_apart() -> void:
	for i: int in everyone.size():
		for j: int in range(i + 1, everyone.size()):
			var a: Fighter = everyone[i]
			var b: Fighter = everyone[j]
			if not a.alive() or not b.alive() or a.state == Fighter.Kind.DODGE or a.running_move().get("through", false):
				continue
			var gap: Vector3 = b.position - a.position
			gap.y = 0.0
			var close: float = Fighter.RADIUS * 1.9 - gap.length()
			if close > 0.0:
				var way: Vector3 = gap.normalized() if gap.length() > 0.01 else Vector3.RIGHT
				b.position += way * close * 0.7
				a.position -= way * close * 0.3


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
