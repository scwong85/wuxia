class_name Proof
extends Node3D
## Milestone 0: does an ink-wash crowd hold 60 fps in a browser?
##
## Options, after `--` on the command line or as ?name=value in the browser:
##   count=30   enemies at the start
##   auto=1     the hero fights by itself
##   test=20    run the test for this many seconds, then print PROOF_RESULT with the numbers

const VIEW_PITCH: float = 47.0
const VIEW_DISTANCE: float = 15.0
const WARM_FRAMES: int = 12
const FIRST_HIT_WATCH: float = 0.6  ## seconds after the first hit in which a stutter counts
const CROWD_LIMIT: int = 60
const STYLE: String = "tingyu"

var hero: Swordsman
var bandits: Array[Bandit] = []
var marks: InkMarks
var camera: Camera3D
var hud: ProofHud
var stats: FrameStats = FrameStats.new()
var ready_to_play: bool = false
var auto_play: bool = false
var calm_crowd: bool = true  ## update enemy animation 30 times a second instead of every frame
var first_hit_ms: float = -1.0
var last_result: Dictionary = {}
var tint: Color = Color(0.36, 0.62, 0.50)

var _now: float = 0.0
var _warm: int = 0
var _last_usec: int = 0
var _focus: Vector3 = Vector3.ZERO
var _first_hit_at: float = -1.0
var _test_left: float = -1.0
var _test_stats: FrameStats
var _script_stats: FrameStats = FrameStats.new()  ## what game code and animation cost, without drawing
var _next_auto: float = 0.0
var _auto_count: int = 0


func _ready() -> void:
	ProofControls.register()
	_set_up_view()
	add_child(Grove.new())
	marks = InkMarks.new()
	add_child(marks)
	hero = Swordsman.new(STYLE)
	add_child(hero)
	hero.struck.connect(_on_struck)
	hud = ProofHud.new(self)
	add_child(hud)
	var options: Dictionary[String, String] = _options()
	auto_play = options.get("auto", "0") == "1"
	set_crowd(int(options.get("count", "30")))
	_begin_warm_up()
	if options.has("test"):
		_test_left = maxf(float(options["test"]), 1.0)
		auto_play = true
	hud.refresh_choices()


func _options() -> Dictionary[String, String]:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		words = str(JavaScriptBridge.eval("location.search.slice(1)")).split("&", false)
	var found: Dictionary[String, String] = {}
	for word: String in words:
		found[word.get_slice("=", 0)] = word.get_slice("=", 1)
	return found


func _set_up_view() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.929, 0.902, 0.839)
	add_child(world)
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.near = 0.5
	camera.far = 60.0
	camera.rotation_degrees.x = -VIEW_PITCH
	add_child(camera)
	_follow(1.0)


func _follow(share: float) -> void:
	if hero != null:
		_focus = _focus.lerp(hero.position, share)
	camera.position = _focus + Vector3(0, 0.8, 0) + camera.basis.z * VIEW_DISTANCE


# --- Warm-up: every effect is drawn once behind the loading screen, so the browser builds its shaders there.

func _begin_warm_up() -> void:
	hud.show_loading(true)
	marks.splash(Vector3(0, 1, 0), Vector3(1, 0, 0), 0.0, tint)
	marks.stain(Vector3(1, 0, 1), 1.0, 0.0)
	for bandit: Bandit in bandits:
		bandit.position = Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		bandit.flash_white()
	hero.flash_white()
	for stroke: RibbonStroke in hero.strokes:
		stroke.start({"kind": "cut", "width": 0.6, "life": 1.0})
		for i: int in 8:
			stroke.add(Vector3(i * 0.3 - 1.0, 1.0, 0.0), Vector3(i * 0.3 - 1.0, 0.2, 0.0), 0.0)
		stroke.draw(camera.basis.z)
		stroke.finish(0.0)


func _warm_up() -> void:
	_warm += 1
	# Every clip runs once as well, and the effects stay young enough to be drawn.
	var clips: PackedStringArray = hero.player.get_animation_list()
	hero.play(clips[_warm % clips.size()], 0.0)
	hero.tick(0.02)
	for bandit: Bandit in bandits:
		bandit.tick(0.04)
	_now = _warm * 0.01
	marks.tick(_now)
	hero.tick_strokes(_now)
	if _warm < WARM_FRAMES:
		return
	marks.clear()
	for stroke: RibbonStroke in hero.strokes:
		stroke.tick(INF)
	hero.play(str(hero.style["stance"]), 0.0)
	for bandit: Bandit in bandits:
		bandit.appear(hero.position)
	_now = 10.0
	ready_to_play = true
	stats.clear()
	hud.show_loading(false)
	if _test_left > 0.0:
		_test_stats = FrameStats.new(100000)
	print("PROOF_READY")


# --- The crowd

func set_crowd(count: int) -> void:
	count = clampi(count, 0, CROWD_LIMIT)
	while bandits.size() > count:
		bandits.pop_back().queue_free()
	while bandits.size() < count:
		var bandit: Bandit = Bandit.new()
		add_child(bandit)
		bandits.append(bandit)
		_arrange(bandits.size() - 1)
		bandit.appear(hero.position)
	set_calm_crowd(calm_crowd)
	stats.clear()


func _arrange(i: int) -> void:
	# Rings of 8, 14, 20 ... places, so nobody needs to push anybody aside.
	var ring: int = 0
	var place: int = i
	while place >= 8 + ring * 6:
		place -= 8 + ring * 6
		ring += 1
	bandits[i].ring = 2.1 + ring * 1.35
	bandits[i].slot = place * TAU / (8 + ring * 6) + ring * 0.3


func set_calm_crowd(on: bool) -> void:
	calm_crowd = on
	for bandit: Bandit in bandits:
		bandit.step = 1.0 / 30.0 if on else 0.0


# --- Every frame

func _process(delta: float) -> void:
	_measure()
	if not ready_to_play:
		_warm_up()
		return
	delta = minf(delta, 0.1)
	_now += delta
	_control(delta)
	hero.advance(delta, _now, camera.basis.z)
	hero.tick_strokes(_now)
	var places: PackedVector3Array = [hero.position]
	for bandit: Bandit in bandits:
		bandit.think(delta, hero.position)
		bandit.tick(delta)
		if bandit.position.y > -0.01:
			places.append(bandit.position)
	marks.shadows(places)
	marks.tick(_now)
	_follow(1.0 - exp(-delta * 7.0))
	_script_stats.add((Time.get_ticks_usec() - _last_usec) / 1000.0)


func _measure() -> void:
	var usec: int = Time.get_ticks_usec()
	var ms: float = (usec - _last_usec) / 1000.0
	_last_usec = usec
	if not ready_to_play:
		return
	stats.add(ms)
	if _first_hit_at >= 0.0 and _now - _first_hit_at < FIRST_HIT_WATCH:
		first_hit_ms = maxf(first_hit_ms, ms)
	if _test_stats != null:
		_test_stats.add(ms)
		_test_left -= ms / 1000.0
		if _test_left <= 0.0:
			_finish_test()


func _notification(what: int) -> void:
	# A hidden browser tab stops drawing. That pause is not a slow frame.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_last_usec = Time.get_ticks_usec()
		stats.clear()


func start_test(seconds: float) -> void:
	auto_play = true
	_test_left = seconds
	_test_stats = FrameStats.new(100000)
	hud.refresh_choices()


func testing() -> bool:
	return _test_stats != null


func _finish_test() -> void:
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	last_result = {
		"holds60": _test_stats.holds_60(), "enemies": bandits.size(), "frames": _test_stats.count(),
		"fps": snappedf(_test_stats.fps(), 0.1), "p95Ms": snappedf(_test_stats.percentile(0.95), 0.1),
		"worstMs": snappedf(_test_stats.worst(), 0.1), "lateShare": snappedf(_test_stats.late_share(), 0.001),
		"firstHitMs": snappedf(first_hit_ms, 0.1), "drawCalls": draws,
		"scriptsMs": snappedf(_script_stats.average(), 0.1),
		"window": "%dx%d" % [get_window().size.x, get_window().size.y], "scale": get_viewport().scaling_3d_scale,
		"device": RenderingServer.get_video_adapter_name(),
	}
	_test_stats = null
	print("PROOF_RESULT ", JSON.stringify(last_result))
	hud.show_result(last_result)


# --- Control

func _control(delta: float) -> void:
	if auto_play:
		_fight_alone(delta)
		return
	var stick: Vector2 = Input.get_vector("left", "right", "up", "down")
	if Input.is_action_just_pressed("form_3"):
		attack("tingyu.3")
	elif Input.is_action_just_pressed("light"):
		attack("tingyu.light1")
	hero.walk(Vector3(stick.x, 0, stick.y), delta)


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not auto_play:
		attack("tingyu.light1")


func attack(id: String) -> void:
	if ready_to_play:
		hero.start(id, _aim())


func _aim() -> Vector3:
	var stick: Vector2 = Input.get_vector("left", "right", "up", "down")
	var by_mouse: bool = Input.get_connected_joypads().is_empty() and not DisplayServer.is_touchscreen_available()
	if by_mouse and not auto_play:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var spot: Variant = Plane.PLANE_XZ.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
		if spot is Vector3 and hero.position.distance_to(spot) > 0.3:
			return spot - hero.position
	elif stick.length() > 0.3:
		return Vector3(stick.x, 0, stick.y)
	var near: Bandit = _nearest()
	return near.position * Vector3(1, 0, 1) - hero.position if near != null else hero.facing()


func _nearest() -> Bandit:
	var best: Bandit = null
	for bandit: Bandit in bandits:
		if bandit.alive() and (best == null or bandit.position.distance_squared_to(hero.position) < best.position.distance_squared_to(hero.position)):
			best = bandit
	return best


func _fight_alone(delta: float) -> void:
	if _now < _next_auto:
		hero.walk(Vector3.ZERO, delta)
		return
	_next_auto = _now + (0.42 if _auto_count % 5 != 4 else 0.9)
	# Keep to the middle, so the crowd and the scenery stay in view.
	if hero.position.length() > 5.0:
		hero.start("tingyu.3", -hero.position)
	else:
		attack("tingyu.3" if _auto_count % 3 == 2 else "tingyu.light1")
	_auto_count += 1


func _on_struck(move: Dictionary, from: Vector3, direction: Vector3) -> void:
	var hits: int = 0
	for bandit: Bandit in bandits:
		if not bandit.alive() or not HitShapes.touches(move["shape"], _flat(from), _flat(direction), _flat(bandit.position), Bandit.RADIUS):
			continue
		var away: Vector3 = (bandit.position - from).normalized()
		away = (away * 0.6 + direction).normalized()
		bandit.take_hit(away, float(move["knockback"]))
		marks.splash(bandit.position + Vector3(0, 1.15, 0), away, _now, Color(tint, 0.85))
		hits += 1
	if hits > 0 and _first_hit_at < 0.0:
		_first_hit_at = _now


static func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)
