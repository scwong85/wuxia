class_name Fighter
extends Person
## Players, elites and bosses. It owns a state, two weapon slots and its own clock.
## Rules live in scripts/rules, hits are settled by HitResolver, and what a hit looks like is up to scripts/view.

signal struck(who: Fighter, window: Dictionary)  ## a hit window is open; sent for every step it stays open
signal acted(what: String, id: String, dash: float)  ## something the other games have to be told

const Kind := FightState.Kind
const RADIUS: float = 0.4
const SPEED: float = 5.2
const BLEND: float = 0.06
const FINE_STEP: float = 0.004  ## strokes follow the weapon this finely at any frame rate
const DODGE_METRES: float = 3.2
const CHAIN_MEMORY: float = 0.55  ## seconds a light chain waits for the next press
const RISE_AFTER_MS: float = 2300.0
const FINISHER_REACH: float = 2.6
const TOUCH: float = 1.05  ## a dash stops this far from the target it aims at

var styles: Array[Dictionary] = []
var slot: int = 0
var state: Kind = Kind.FREE
var state_ms: float = 0.0
var health: float
var most_health: float
var posture: Posture = Posture.new()
var clock: FightClock = FightClock.new()
var buffer: InputBuffer = InputBuffer.new()
var form: FormClock  ## the running move, or null
var chain: int = 0  ## place in the light chain; it survives a weapon swap
var aim: Vector3 = Vector3(0, 0, 1)
var wish: Vector3 = Vector3.ZERO  ## where the player wants to walk, up to length 1
var foes: Array[Fighter] = []
var tint: Color = Color(0.36, 0.62, 0.50)
var strokes: Array[RibbonStroke] = []
var push: Vector3 = Vector3.ZERO
var mine: bool = true  ## false when another game moves this fighter
var rises: bool = true  ## gets up again without help
var faint: float = 1.0  ## how strong its ink and sound are; friends are fainter

var _heading: Vector3 = Vector3(0, 0, 1)
var _drawing: Dictionary[int, RibbonStroke] = {}
var _since_chain: float = INF
var _hurt_ms: float = 0.0
var _safe: float = 0.0  ## seconds in which nothing touches this fighter, after a parry


func _init(kind: String, style_ids: PackedStringArray, weapon: String = "Sword", life: float = 200.0) -> void:
	super(kind, weapon)
	most_health = life
	health = life
	for id: String in style_ids:
		styles.append(StyleData.load_style(id))
	for i: int in 8:
		var stroke: RibbonStroke = RibbonStroke.new()
		strokes.append(stroke)
		add_child(stroke)
	_show_weapon()
	play(stance(), 0.0)


func style() -> Dictionary:
	return styles[slot]


func family() -> String:
	return style()["family"]


func stance() -> String:
	return style()["stance"]


func running_move() -> Dictionary:
	return form.move if form != null else {}


func alive() -> bool:
	return state != Kind.DOWN


func busy() -> bool:
	return not FightState.allows(state, state_ms, "light", running_move())


# --- Input

func press(action: String, now: float) -> void:
	buffer.press(action, now)


func _act(now: float) -> void:
	var action: String = buffer.take(now, func(wanted: String) -> bool:
		return FightState.allows(state, state_ms, wanted, running_move()))
	match action:
		"":
			return
		"light":
			_light()
		"dodge":
			_dodge()
		"parry":
			_leave()
			_enter(Kind.PARRY)
			face(aim)
			play(StyleData.family(family())["parryClip"], 0.02)
			acted.emit("parry", "", 0.0)
		"swap":
			swap()
		_:
			var forms: Array = style()["forms"]
			var number: int = int(action.trim_prefix("form_")) - 1
			if number < forms.size():
				chain = 0
				begin(forms[number], aim)


func _light() -> void:
	var broken: Fighter = _broken_foe()
	if broken != null and style().has("finisher"):
		begin(style()["finisher"], broken.position - position)
		return
	if _since_chain > CHAIN_MEMORY:
		chain = 0
	var moves: Array = style()["chain"]
	begin(moves[chain % moves.size()], aim)
	chain += 1
	_since_chain = 0.0


func _broken_foe() -> Fighter:
	for foe: Fighter in foes:
		if foe.state == Kind.BROKEN and foe.position.distance_to(position) < FINISHER_REACH:
			return foe
	return null


func _dodge() -> void:
	_leave()
	chain = 0
	_enter(Kind.DODGE)
	_heading = (wish if wish.length() > 0.1 else facing()).normalized()
	face(_heading)
	play("dodge", 0.03, 1.1)
	Events.dodged.emit(self)
	acted.emit("dodge", "", 0.0)


func swap() -> void:
	if styles.size() < 2:
		return
	_leave()
	slot = (slot + 1) % styles.size()
	acted.emit("swap", "", 0.0)
	_show_weapon()
	_enter(Kind.FREE)
	play(stance(), 0.1)
	Events.swapped.emit(self)


func _show_weapon() -> void:
	if held != null:
		held.visible = family() == "sword"


# --- Moves

## Starts a move if nothing more important is going on. `from_ms` skips its beginning.
func begin(id: String, direction: Vector3) -> bool:
	if busy():
		return false
	_begin(id, direction)
	return true


func _begin(id: String, direction: Vector3) -> void:
	var move: Dictionary = style()["moves"][id]
	var spots: PackedVector2Array = []
	for foe: Fighter in foes:
		if foe.alive():
			spots.append(flat(foe.position))
	if direction.length_squared() < 0.0001:
		direction = facing()
	var choice: Dictionary = SoftAim.pick(flat(position), flat(direction), spots)
	var dash: float = float(move["dash"]["metres"])
	if not move.get("through", false):
		dash = minf(dash, maxf(float(choice["distance"]) - TOUCH, 0.0))
	start(id, Vector3(choice["facing"].x, 0, choice["facing"].y), dash)
	acted.emit("move", id, dash)


## Starts a move exactly like this, without aiming.
func start(id: String, heading: Vector3, dash: float) -> void:
	_leave()
	var move: Dictionary = style()["moves"][id]
	_heading = heading
	form = FormClock.new(move)
	form.id = id
	form.dash = dash
	_enter(Kind.ATTACK)
	face(_heading)
	play(str(move["clip"]), BLEND, float(move["clipSpeed"]), float(move["clipFromMs"]) / 1000.0)


func _enter(next: Kind) -> void:
	state = next
	state_ms = 0.0


## Ends the running move and lets its strokes dry.
func _leave() -> void:
	form = null
	for i: int in _drawing:
		_drawing[i].finish_now()
	_drawing.clear()


# --- Time

## `now` is the time at the end of this frame, `view` points from the scene to the camera.
func advance(delta: float, now: float, view: Vector3) -> void:
	_act(now)
	var own: float = clock.take(delta)
	_safe = maxf(_safe - own, 0.0)
	if form == null:
		_since_chain += own
	if state != Kind.BROKEN:
		posture.recover(own)
	# Knockback ignores hit-stop, so a struck fighter gives way at once.
	position += push * delta
	push = push.move_toward(Vector3.ZERO, delta * 24.0)
	if state == Kind.ATTACK:
		_attack(own, now, view)
		return
	var before: float = state_ms
	state_ms += own * 1000.0
	match state:
		Kind.FREE:
			_walk(own)
		Kind.DODGE:
			var share: Callable = func(ms: float) -> float: return sin(minf(ms / 260.0, 1.0) * PI * 0.5)
			position += _heading * DODGE_METRES * (share.call(state_ms) - share.call(before))
			if state_ms >= FightState.DODGE_MS:
				_rest()
		Kind.PARRY:
			if state_ms >= FightState.PARRY_MS:
				_rest()
		Kind.HURT:
			if state_ms >= _hurt_ms:
				_rest()
		Kind.BROKEN:
			if state_ms >= FightState.BROKEN_MS:
				_rest()
		Kind.DOWN:
			if rises and state_ms >= RISE_AFTER_MS:
				rise()
	tick(own)


func _rest() -> void:
	_enter(Kind.FREE)
	play(stance(), 0.15)


func _walk(delta: float) -> void:
	if wish.length() > 0.1:
		position += wish.limit_length(1.0) * SPEED * delta
		face(wish)
		if player.current_animation != "run":
			play("run", 0.1, 1.15)
	elif player.current_animation != stance():
		play(stance(), 0.18)


func _attack(delta: float, now: float, view: Vector3) -> void:
	var left: float = delta
	while left > 0.0 and form != null and state == Kind.ATTACK:
		var part: float = minf(left, FINE_STEP) if _near_stroke(left) else left
		left -= part
		_step(part, now - left)
	for i: int in _drawing:
		_drawing[i].draw(view)
	if form == null or state != Kind.ATTACK:
		return
	if form.over() or (wish.length() > 0.1 and not busy()):
		_leave()
		_rest()


func _near_stroke(left: float) -> bool:
	for stroke: Dictionary in form.move["strokes"]:
		if form.ms < float(stroke["ms"][1]) and form.ms + left * 1000.0 >= float(stroke["ms"][0]):
			return true
	return false


func _step(delta: float, time: float) -> void:
	var running: FormClock = form
	var before: float = running.ms
	var open: Array[Dictionary] = running.advance(delta * 1000.0)
	state_ms = running.ms
	tick(delta)
	position += _heading * running.dash_between(before, running.ms)
	for window: Dictionary in running.windows:
		if not window["swung"] and running.ms >= window["from"] - 45.0:
			window["swung"] = true
			Events.swung.emit(self, window["move"])
	_draw_strokes(running, time)
	for window: Dictionary in open:
		struck.emit(self, window)
		if form != running:
			return  # the hit was parried, or knocked this fighter out of the move


func _draw_strokes(running: FormClock, time: float) -> void:
	var looks: Array = running.move["strokes"]
	for i: int in looks.size():
		var look: Dictionary = looks[i]
		if running.ms >= float(look["ms"][0]) and running.ms <= float(look["ms"][1]):
			if not _drawing.has(i):
				var fresh: RibbonStroke = strokes.pop_front()
				strokes.append(fresh)
				fresh.start(look, tint, faint)
				_drawing[i] = fresh
			var line: PackedVector3Array = line_of(look["from"])
			# "reach" carries the stroke beyond the weapon, for moves that hit further than the arm.
			var beyond: Vector3 = (line[0] - line[1]).normalized() * float(look.get("reach", 0.0))
			_drawing[i].add(line[0] + beyond, line[1] + beyond * 0.6, time)
		elif _drawing.has(i) and running.ms > float(look["ms"][1]):
			_drawing[i].finish_now()


func tick_strokes(now: float) -> void:
	for stroke: RibbonStroke in strokes:
		stroke.tick(now)


# --- Being hit. The target decides whether its own dodge or parry worked.

## Returns "miss", "dodge", "parry", "hit", "break", "finish" or "fell".
func receive(attacker: Fighter, move: Dictionary, direction: Vector3) -> String:
	if state == Kind.DOWN or _safe > 0.0:
		return "miss"
	if FightState.evades(state, state_ms):
		return "dodge"
	if FightState.parries(state, state_ms):
		_counter(attacker)
		return "parry"
	var was_broken: bool = state == Kind.BROKEN
	health = maxf(health - Damage.health(move, was_broken), 0.0)
	var breaks: bool = posture.add(Damage.posture(move, was_broken))
	push = direction * float(move["knockback"]) * 6.6
	flash_white()
	if was_broken and move.get("finisher", false):
		fall()
		return "finish"
	if health <= 0.0:
		fall()
		return "fell"
	if breaks:
		break_open()
		return "break"
	if not was_broken:
		stagger(bool(move.get("heavy", false)), -direction)
	return "hit"


func stagger(heavy: bool, towards: Vector3) -> void:
	_leave()
	_enter(Kind.HURT)
	_hurt_ms = 540.0 if heavy else 300.0
	face(towards)
	play("stagger" if heavy else "hit", 0.03)
	acted.emit("heavy" if heavy else "hurt", "", 0.0)


## Posture is gone: wide open for a finisher.
func break_open() -> void:
	_leave()
	_enter(Kind.BROKEN)
	play("broken", 0.05)
	acted.emit("broken", "", 0.0)


func _counter(attacker: Fighter) -> void:
	_safe = 0.35
	if style().has("counter"):
		_enter(Kind.FREE)
		_begin(style()["counter"], attacker.position - position)


## This fighter's attack was parried: it reels and loses posture. True when that breaks it.
func was_parried(by: Fighter) -> bool:
	var breaks: bool = posture.add(float(StyleData.family(by.family())["parry"]["posture"]))
	stagger(true, by.position - position)
	_hurt_ms = 700.0
	if breaks:
		break_open()
	return breaks


func fall() -> void:
	_leave()
	_enter(Kind.DOWN)
	play("death", 0.05, 1.4)
	acted.emit("down", "", 0.0)


## Back on its feet, with this share of its health.
func rise(share: float = 1.0) -> void:
	health = most_health * share
	posture = Posture.new(posture.most)
	push = Vector3.ZERO
	buffer.clear()
	_rest()
	acted.emit("rise", "", 0.0)


static func flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)
