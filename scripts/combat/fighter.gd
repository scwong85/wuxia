class_name Fighter
extends Person
## Players, elites and bosses. It owns a state, two weapon slots and its own clock.
## Rules live in scripts/rules, hits are settled by HitResolver, and what a hit looks like is up to scripts/view.

signal struck(who: Fighter, window: Dictionary)  ## a hit window is open; sent for every step it stays open
signal showed(what: String, at: Vector3, direction: Vector3, size: float)  ## the 内功 did something to be seen
signal acted(what: String, id: String, dash: float)  ## something the other games have to be told

const Kind := FightState.Kind
const PATH_STEP: float = 0.04  ## a stroke with a way of its own has 25 points
const RADIUS: float = 0.4
const SPEED: float = 5.2
const BLEND: float = 0.06
const FINE_STEP: float = 0.004  ## strokes follow the weapon this finely at any frame rate
const DODGE_METRES: float = 3.2
const CHAIN_MEMORY: float = 0.55  ## seconds a light chain waits for the next press
const RISE_AFTER_MS: float = 2300.0
const FINISHER_REACH: float = 2.6
const QI: float = 100.0
const QI_BACK: float = 5.0  ## every second
const QI_LIGHT: float = 5.0  ## for a hit that costs none
const QI_PARRY: float = 12.0
const CHILL_LASTS: float = 4.0
const CHILL_SLOWS: float = 0.06  ## per layer
const BLEED_TIME: float = 3.0
const SWAP_TIME: float = 1.6
const SWAP_BONUS: float = 1.3
const CLIMB_SPEED: float = 4.6
const WALL_QI: float = 18.0
const SINKS_AFTER: float = 0.45  ## seconds on the water after a leap that fell short; only another leap helps
const HEIGHT_REACH: float = 1.7  ## a blow touches nobody further above or below
const FASTEST: float = 1.4  ## nothing makes a hero strike faster than this
const TOUCH: float = 1.05  ## a dash stops this far from the target it aims at

static var land: Terrain = Terrain.new()  ## the place everybody is in

var styles: Array[Dictionary] = []
var leap: Leap  ## the running leap or fall, or null
var leap_goal: Vector3 = Vector3.INF  ## where the next leap goes
var climbs: bool = false  ## runs up the wall in its way
var climbing: bool = false
var swims: bool = false  ## a hero: a leap may touch water, and an edge may be stepped over
var slot: int = 0
var covered: bool = false  ## stands where the reeds hide them, see Reeds
var bare: bool = false  ## nothing in the hands: walks, leaps and dashes, but cannot strike
var state: Kind = Kind.FREE
var state_ms: float = 0.0
var health: float
var most_health: float
var posture: Posture = Posture.new()
var clock: FightClock = FightClock.new()
const TEARS_MS: float = 230.0  ## every press takes this much from what a net or a dog holds

var buffer: InputBuffer = InputBuffer.new()
var form: FormClock  ## the running move, or null
var chain: int = 0  ## place in the light chain; it survives a weapon swap
var aim: Vector3 = Vector3(0, 0, 1)
var look: Vector3 = Vector3.ZERO  ## where it faces while walking, if not where it goes
var wish: Vector3 = Vector3.ZERO  ## where the player wants to walk, up to length 1
var build: Build = Build.new()
var art: InnerArt  ## the rule of the active 内功, only for the fighter this game decides about
var kit: Kit  ## what the six buttons of a hero do, or null for everybody else
var shield: float = 0.0  ## seconds in which blows do half their harm
var qi: float = QI
var most_qi: float = QI
var way_art: WayArt  ## the 变招 of a hero, only in the game of its owner
var signs: Dictionary[String, Signature] = {}  ## the small rule of each style in hand, see Signature
var passives: Passives  ## what lasts whichever 内功 is active
var feat_art: FeatArt  ## and what the hero's attributes have brought
var stone_art: StoneArt  ## and the stones in what the hero wears
var since_leap: float = INF
var light_feet: bool = false  ## leaps cost nothing here, see FourRoofs
var cut: PackedStringArray = []  ## moves that somebody has cut out of this hero, see RulerFight
var given_leap: bool = false  ## a fight has begun and nobody has leapt yet, see "freeLeap"
var slowed: float = 0.0  ## seconds in which its own time runs slowly
var endless_qi: bool = true  ## enemies never run out
var chill: float = 0.0  ## layers of frost
var venom: float = 0.0  ## layers of poison
var feeble: float = 0.0  ## how much weaker each of them makes the blows of this fighter
var hold: Power.Hold = Power.Hold.NONE
var resist: float = 0.0  ## share of a hold that a strong enemy shakes off
var bleed: float = 0.0
var ward: Damage.Ward = Damage.Ward.NONE  ## what holds off a part of the blows; a hero has none
var report: Callable = Callable()  ## hears of every hit, so the other games can be told
var foes: Array[Fighter] = []
var tint: Color = Color(0.36, 0.62, 0.50)
var strokes: Array[RibbonStroke] = []
var push: Vector3 = Vector3.ZERO
var mine: bool = true  ## false when another game moves this fighter
var pale: float = 0.0  ## how white the face and clothes are, for who speaks with one voice
var rises: bool = true  ## gets up again without help
var own_tint: Color = Color(0.36, 0.62, 0.50)  ## ink without a 内功
var appearance: Dictionary = {}  ## see Appearance; empty for everybody who is not a hero
var shown: Dictionary = {}
var girth: float = RADIUS  ## half its width; an animal is longer than that, see near()
var fore: float = 0.0
var aft: float = 0.0
var breast: float = 1.15  ## metres above the ground, where blows land
var crown: float = 2.25  ## and where its bars float
var faint: float = 1.0  ## how strong its ink and sound are; friends are fainter

var _heading: Vector3 = Vector3(0, 0, 1)
var _drawing: Dictionary[int, RibbonStroke] = {}
var _dashed_from: Vector3 = Vector3.ZERO
var _opener: Fighter  ## whose blow the last perfect dash turned away
var _goes_on: Array = []  ## the moves of the strong attack that still follow
var _later_stage: bool = false  ## the running move followed another by itself
var _leaps: int = 0  ## in this chain
var _dry: float = 0.0  ## seconds on firm ground
var _sinking: float = 0.0
var _firm: Vector3 = Vector3.ZERO  ## the last safe place
var _stood: Vector3 = Vector3.ZERO  ## the place at the start of this frame
var _since_chain: float = INF
var _hurt_ms: float = 0.0
var _own_weapon: String  ## for a style that names none
var _fresh: float = 0.0  ## seconds in which the first hit after a swap is stronger
var _fresh_hits: int = 1
var _hold_ms: float = 0.0
var _chill_left: float = 0.0
var _venom_left: float = 0.0
var _venom_bite: float = 0.0
var _safe: float = 0.0  ## seconds in which nothing touches this fighter, after a parry


func _init(kind: String, style_ids: PackedStringArray, weapon: String = "Sword", life: float = 200.0, brushes: int = 20) -> void:
	super(kind)
	if beast:
		for size: String in Beast.KINDS[kind]:
			set(size, Beast.KINDS[kind][size])
	_own_weapon = weapon
	most_health = life
	health = life
	for id: String in style_ids:
		styles.append(StyleData.load_style(id))
	for i: int in brushes:
		var stroke: RibbonStroke = RibbonStroke.new()
		strokes.append(stroke)
		add_child(stroke)
	show_weapon()
	play(stance(), 0.0)


func style() -> Dictionary:
	return styles[slot]


func family() -> String:
	return style()["family"]


func stance() -> String:
	return style()["stance"] if not bare else "idle"


## How it stands while others talk, with its weapon lowered.
func easy() -> String:
	if bare or not held.visible:
		return "idle"
	return "hold_tall" if stance() in ["spear_idle", "staff_idle"] else "hold_low"


## Takes on another build. Health and posture keep their share.
func learn(next: Build, life: float = 0.0) -> void:
	build = next
	art = InnerArt.of(self) if mine else null
	if mine and kit != null and way_art == null:
		way_art = WayArt.new(self)
		feat_art = FeatArt.new(self)
		stone_art = StoneArt.new(self)
		passives = Passives.new(self)
	_take_signs()
	tint = build.inner_ink() if build.inner != "" else own_tint
	if not appearance.is_empty():
		dress_up(appearance, shown)
	_measure(life)


## Another weapon in the hand brings other numbers. What the fight has gathered so far stays.
func change_numbers(next: Build, life: float) -> void:
	build = next
	_measure(life)


func _measure(life: float) -> void:
	if life > 0.0:
		health = life * health / most_health
		most_health = life
	posture.most = 100.0 * build.factor("mostPosture")
	most_qi = QI + build.plus("mostQi")
	qi = minf(qi, most_qi)
	if kit != null:
		kit.pace = build.factor("wait")


## A look of one's own, and the equipment that can be seen on it. The sash has the colour of the 内功.
func dress_up(new_look: Dictionary, equipment: Dictionary) -> void:
	appearance = new_look
	shown = equipment
	dress(appearance, shown, tint)


## Changes a weapon slot.
func arm(place: int, style_id: String) -> void:
	styles[place] = StyleData.load_style(style_id)
	_take_signs()
	_leave()
	show_weapon()
	_rest()


## Takes up these styles, one or two, in place of the present ones.
func take_up(ids: PackedStringArray) -> void:
	styles.clear()
	for id: String in ids:
		styles.append(StyleData.load_style(id))
	slot = mini(slot, styles.size() - 1)
	_take_signs()
	_leave()
	show_weapon()
	if state != Kind.DOWN:
		_rest()


## Lays the weapon down, or takes it up again.
func lay_down(down: bool) -> void:
	if bare == down:
		return
	bare = down
	_leave()
	show_weapon()
	if state != Kind.DOWN:
		_rest()


## Every style in hand keeps its own signature; one that is put away forgets.
func _take_signs() -> void:
	if not mine or way_art == null:
		return
	var kept: Dictionary[String, Signature] = {}
	for one: Dictionary in styles:
		var made: Signature = signs.get(one["id"], null)
		if made == null:
			made = Signature.of(self, one)
		if made != null:
			kept[one["id"]] = made
	for id: String in signs:
		if not kept.has(id):
			signs[id].clear()
	signs = kept


## A new start: nothing that a signature gathered or left standing remains.
func forget_signs() -> void:
	for id: String in signs:
		signs[id].clear()
	signs.clear()
	_take_signs()


## The signature of the style in hand, or null.
func signature() -> Signature:
	return signs.get(style()["id"], null)


## The button that a move belongs to, for equipment and 内功.
func part_of(id: String) -> String:
	return Kit.part(style(), id)


func power() -> Power:
	var made: Power = build.power(style()["id"], part_of(form.id) if form != null else "")
	if _fresh > 0.0:
		made.damage *= SWAP_BONUS
		made.posture *= SWAP_BONUS
	made.hush = 4.0 if build.extra.get("hush", 0.0) > 0.0 else 0.0
	return made


## A hit after a swap has landed. True when it got the bonus.
func spend_swap() -> bool:
	var was: bool = _fresh > 0.0
	_fresh_hits -= 1
	if _fresh_hits <= 0:
		_fresh = 0.0
	return was


func show_art(what: String, at: Vector3, direction: Vector3, size: float) -> void:
	Events.art_shown.emit(self, what, at, direction, size)
	showed.emit(what, at, direction, size)


## Where the running move goes.
func heading() -> Vector3:
	return _heading


func running_move() -> Dictionary:
	return form.move if form != null else {}


func alive() -> bool:
	return state != Kind.DOWN


func busy() -> bool:
	return not FightState.allows(state, state_ms, "light", running_move())


# --- Input

func press(action: String, now: float) -> void:
	if mine and state == Kind.HELD and hold == Power.Hold.THREAD:
		_hold_ms -= TEARS_MS
	if cut.has(action):
		Events.not_ready.emit(self)
		return
	buffer.press(action, now)
	if signature() != null:
		signature().pressed(action, true)


## The attack button stays down: the next blow of the chain comes as soon as it can. Any other press goes first, and in the
## air every blow wants a press of its own.
func keep_striking(now: float) -> void:
	if buffer.is_empty() and leap == null and not climbing and _allows("light"):
		buffer.press("light", now)
		if signature() != null:
			signature().pressed("light", false)


func _allows(wanted: String) -> bool:
	return _may(wanted) and FightState.allows(state, state_ms, wanted, running_move()) or _may_counter(wanted) or _may_break_off(wanted)


func _act(now: float) -> void:
	var action: String = buffer.take(now, _allows)
	match action:
		"":
			return
		"light":
			_light()
		"dodge":
			_dodge()
		"swap":
			swap()
		"leap":
			_spring()
		"strong":
			_strike_hard()
		"ultimate":
			_unleash()


## With the six buttons a press may wait for its art, and dashes keep a little apart.
func _may(wanted: String) -> bool:
	if bare and wanted in ["light", "strong", "ultimate", "swap"]:
		return false
	if kit == null:
		return true
	if not _goes_on.is_empty() and wanted in ["light", "strong", "ultimate"]:
		return false  # the strong attack comes to its end first; only a dash, a leap or a swap cuts it short
	if wanted == "dodge":
		return kit.dash_wait <= 0.0
	if wanted in ["strong", "ultimate"]:
		var left: float = kit.wait(style(), wanted)
		return left <= 0.0 or left > Kit.SOON
	return true


## The answer to a turned blow need not wait for the end of the dash.
func _may_counter(wanted: String) -> bool:
	return kit != null and wanted == "strong" and kit.opening > 0.0 and state == Kind.DODGE


## The later stages of a strong attack come by themselves, so a dash may end them at any time.
func _may_break_off(wanted: String) -> bool:
	return _later_stage and wanted == "dodge" and state == Kind.ATTACK and kit.dash_wait <= 0.0


func tier() -> int:
	return build.tier_of(style()["id"])


func _strike_hard() -> void:
	if kit == null:
		return
	if kit.wait(style(), "strong") > 0.0:
		Events.not_ready.emit(self)
		return
	var countering: bool = kit.opening > 0.0 and is_instance_valid(_opener) and _opener.alive()
	var moves: Array = Kit.strong(style(), tier(), "counter") if countering else []
	if moves.is_empty() and (state == Kind.DODGE or kit.since_dash < Kit.AFTER_DASH):
		moves = Kit.strong(style(), tier(), "dash")
	if moves.is_empty():
		moves = Kit.strong(style(), tier())
	if signature() != null:
		moves = signature().strong(moves, "counter" if countering else "plain")
	kit.spend(style(), "strong")
	chain = 0
	if styles.size() > 1 and Array(build.epiphanies).any(func(id: String) -> bool: return Epiphanies.about(id).get("borrow", false)):
		moves = moves + [Kit.strong(styles[(slot + 1) % styles.size()], 0)[0]]
	if countering:
		_counter(_opener, moves[0])
	else:
		_begin(moves[0], aim)
	_goes_on = moves.slice(1)


func _unleash() -> void:
	if kit == null:
		return
	if kit.wait(style(), "ultimate") > 0.0:
		Events.not_ready.emit(self)
		return
	kit.spend(style(), "ultimate")
	chain = 0
	_begin(Kit.ultimate(style(), tier()), aim)


## A dash in the last moment. True when the blow came from close enough to throw the attacker off as well.
func _dash_perfectly(attacker: Fighter, move: Dictionary) -> bool:
	gain_qi(QI_PARRY)
	_turned_away("parry")
	_safe = 0.35
	_opener = attacker
	kit.perfect(style())
	if feat_art != null:
		feat_art.dashed_perfectly()
		stone_art.dashed_perfectly()
	show_art("perfect", position, facing(), 1.0)
	return not move.get("unparryable", false) and attacker.position.distance_to(position) < 5.0


## Where a blow finds this fighter. A dash leaves before the blow lands, so for its first moment it counts where it began.
func stands_at() -> Vector3:
	return _dashed_from if _dashes_perfectly() else position


## The part of its body that is closest to this place, on the ground. An animal is a line and not a point.
func near(there: Vector2) -> Vector2:
	var at: Vector2 = flat(stands_at())
	if fore + aft == 0.0:
		return at
	var way: Vector2 = flat(facing()) * scale.x
	return Geometry2D.get_closest_point_to_segment(there, at - way * aft, at + way * fore)


func _dashes_perfectly() -> bool:
	return kit != null and state == Kind.DODGE and state_ms <= Kit.PERFECT_MS + build.plus("perfectMs")


func _pay(cost: float) -> bool:
	if endless_qi:
		return true
	if qi < cost:
		Events.short_of_qi.emit(self)
		return false
	qi -= cost
	return true


func heal(amount: float) -> void:
	if alive() and amount > 0.0:
		health = minf(health + amount, most_health)


func gain_qi(amount: float) -> void:
	qi = clampf(qi + amount * build.factor("qiGain"), 0.0, most_qi)


func _light() -> void:
	if leap != null:
		_strike_from_above()
		return
	var broken: Fighter = _broken_foe()
	if broken != null and style().has("finisher"):
		begin(style()["finisher"], broken.position - position)
		return
	if _since_chain > CHAIN_MEMORY:
		chain = 0
	var moves: Array = Kit.chain(style(), tier())
	if signature() != null:
		moves = signature().chain(moves)
	begin(moves[chain % moves.size()], aim)
	chain += 1
	_since_chain = 0.0


## On the way up a cut all around; on the way down a dive that lands as a heavy blow.
func _strike_from_above() -> void:
	var id: String = "air.slash" if leap.share() < 0.5 else "air.plunge"
	chain = 0
	start(id, facing(), 0.0)
	acted.emit("move", id, 0.0)


func _spring() -> void:
	if leap_goal == Vector3.INF:
		return
	if land.swift(flat(position), position.y):
		return
	var free: bool = given_leap and build.extra.get("freeLeap", 0.0) > 0.0
	given_leap = given_leap and not free
	if not free and not light_feet and not _pay((Leap.COST + Leap.MORE * _leaps) * build.factor("leapCost")):
		return
	_leaps += 1
	_leave()
	chain = 0
	fly(land.bound(position, leap_goal))
	acted.emit("leap", "", 0.0)


## Takes off, or falls.
func fly(way: Leap) -> void:
	climbing = false
	rotation.x = 0.0
	leap = null
	if state != Kind.ATTACK or way.high > 0.0:
		_enter(Kind.LEAP)
		play("leap", 0.05, 1.0 if way.high > 0.0 else 0.6)
	leap = way
	if way.high > 0.0:
		face(Vector3(way.to.x - way.from.x, 0, way.to.z - way.from.z))
		if stone_art != null:
			stone_art.took_off()
		Events.leapt.emit(self)


func _broken_foe() -> Fighter:
	for foe: Fighter in foes:
		if foe.state == Kind.BROKEN and absf(foe.position.y - position.y) < HEIGHT_REACH and foe.position.distance_to(position) < FINISHER_REACH \
				and not land.parts(position, foe.position):
			return foe
	return null


func _dodge() -> void:
	_leave()
	chain = 0
	_enter(Kind.DODGE)
	_heading = (wish if wish.length() > 0.1 else facing()).normalized()
	face(_heading)
	play("dodge", 0.03, 1.1)
	if kit != null:
		kit.dashed()
		_dashed_from = position
	Events.dodged.emit(self)
	if feat_art != null:
		feat_art.dashed()
		stone_art.dashed()
	if signature() != null:
		signature().dashed(position)
	acted.emit("dodge", "", 0.0)


func swap() -> void:
	if styles.size() < 2:
		return
	_leave()
	slot = (slot + 1) % styles.size()
	_fresh = SWAP_TIME * (1.0 + build.plus("swapLonger"))
	_fresh_hits = 1
	if feat_art != null:
		if feat_art.has("flow"):
			_fresh *= 1.6
			_fresh_hits = 3
		feat_art.swapped()
		stone_art.swapped()
		way_art.moment("swap")
	acted.emit("swap", "", 0.0)
	show_weapon()
	_enter(Kind.FREE)
	play(stance(), 0.1)
	Events.swapped.emit(self)


func show_weapon() -> void:
	if bare:
		wield("")
		return
	var weapon: Dictionary = style().get("weapon", {})
	wield(str(weapon.get("model", _own_weapon if family() != "fist" else "")), float(weapon.get("tip", 0.98)), bool(weapon.get("left", false)))


# --- Moves

## Starts a move if nothing more important is going on. `from_ms` skips its beginning.
func begin(id: String, direction: Vector3) -> bool:
	if busy():
		return false
	_begin(id, direction)
	return true


func _begin(id: String, direction: Vector3) -> void:
	var move: Dictionary = _shaped(id)
	var spots: PackedVector2Array = []
	for foe: Fighter in foes:
		if foe.alive() and absf(foe.position.y - position.y) < HEIGHT_REACH and foe.position.distance_to(position) < 16.0 and not land.parts(position, foe.position):
			spots.append(foe.near(flat(position)) if foe.beast else flat(foe.position))
	if direction.length_squared() < 0.0001:
		direction = facing()
	var choice: Dictionary = SoftAim.pick(flat(position), flat(direction), spots, maxf(float(move["shape"].get("range", 0.0)), SoftAim.REACH))
	var dash: float = float(move["dash"]["metres"])
	if not move.get("through", false):
		dash = minf(dash, maxf(float(choice["distance"]) - TOUCH, 0.0))
	start(id, Vector3(choice["facing"].x, 0, choice["facing"].y), dash)
	acted.emit("move", id, dash)


func move_of(id: String) -> Dictionary:
	var moves: Dictionary = style()["moves"]
	return moves[id] if moves.has(id) else StyleData.find_move(id)


func _shaped(id: String) -> Dictionary:
	return signature().shaped(move_of(id), id) if signature() != null else move_of(id)


## Looks and strikes this way from now on, in the middle of a form.
func turn_to(way: Vector3) -> void:
	way.y = 0.0
	if way.length() > 0.05:
		_heading = way.normalized()
		face(_heading)


## Starts a move exactly like this, without aiming.
func start(id: String, heading: Vector3, dash: float) -> void:
	_leave()
	var plain: Dictionary = move_of(id)
	var shaped: Dictionary = _shaped(id)
	var grown: float = float(shaped["shape"].get("radius", 1.0)) / maxf(float(plain["shape"].get("radius", 1.0)), 0.01)
	var move: Dictionary = build.tune(shaped, style()["id"], part_of(id), build.way_for(style(), id), grown)
	_heading = heading
	form = FormClock.new(move)
	form.id = id
	form.dash = dash
	_enter(Kind.ATTACK)
	if id == "air.plunge" and leap != null:
		leap = Leap.dive(position, leap.to, float(move["hitWindowsMs"][0][0]) / 1000.0)
	face(_heading)
	play(str(move["clip"]), BLEND, float(move["clipSpeed"]), float(move["clipFromMs"]) / 1000.0)
	Events.began_form.emit(self, move)
	if art != null:
		art.form_started(form)
	if way_art != null:
		way_art.form_started(form)
		stone_art.form_started(form)
	if signature() != null:
		signature().form_started(form)


func _enter(next: Kind) -> void:
	state = next
	state_ms = 0.0
	if next != Kind.HELD:
		skeleton.position.y = 0.0
	if climbing:
		climbing = false
		rotation.x = 0.0
	# Struck out of the air.
	if leap != null and leap.high > 0.0 and next in [Kind.HURT, Kind.BROKEN, Kind.HELD, Kind.DOWN, Kind.DODGE]:
		leap = _drop(Vector3.ZERO)


## Ends the running move and lets its strokes dry.
func _leave() -> void:
	form = null
	_goes_on = []
	_later_stage = false
	for i: int in _drawing:
		_drawing[i].finish_now()
	_drawing.clear()


# --- Time

## `now` is the time at the end of this frame, `view` points from the scene to the camera.
func advance(delta: float, now: float, view: Vector3) -> void:
	_act(now)
	_suffer(delta)
	var own: float = clock.take(delta) * (1.0 - minf(chill * CHILL_SLOWS, 0.45)) * (lerpf(0.4, 1.0, resist) if slowed > 0.0 else 1.0)
	slowed = maxf(slowed - delta, 0.0)
	if art != null:
		art.tick(delta)
	if way_art != null:
		way_art.tick(delta)
		feat_art.tick(delta)
		stone_art.tick(delta)
		passives.tick(delta)
		for id: String in signs:
			signs[id].pass_time(delta)
		for one: Dictionary in Signature.banners.duplicate():
			one["left"] -= delta
			if one["left"] <= 0.0:
				Signature.banners.erase(one)
	since_leap = 0.0 if leap != null else since_leap + delta
	if kit != null:
		kit.tick(delta)
	_safe = maxf(_safe - own, 0.0)
	shield = maxf(shield - own, 0.0)
	_fresh = maxf(_fresh - own, 0.0)
	if form == null:
		_since_chain += own
	if not climbing and _sinking <= 0.0 and leap == null:
		gain_qi(own * QI_BACK)
	if state != Kind.BROKEN:
		posture.recover(own)
	_stood = position
	_live(own, delta, now, view)
	_settle(own)


func _live(own: float, delta: float, now: float, view: Vector3) -> void:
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
		Kind.HURT:
			if state_ms >= _hurt_ms:
				_rest()
		Kind.BROKEN:
			if state_ms >= FightState.BROKEN_MS:
				_rest()
		Kind.HELD:
			if hold == Power.Hold.AIR:
				skeleton.position.y = sin(clampf(state_ms / _hold_ms, 0.0, 1.0) * PI) * 1.25
			if state_ms >= _hold_ms:
				_rest()
			fade_flash(own)
			return  # nothing about it moves
		Kind.DOWN:
			if rises and state_ms >= RISE_AFTER_MS:
				rise()
	tick(own)


## Frost melts, and wounds go on bleeding.
func _suffer(delta: float) -> void:
	_chill_left -= delta
	if chill > 0.0 and _chill_left <= 0.0:
		chill = 0.0
	glaze(maxf(maxf(pale, clampf(chill * 0.12, 0.0, 0.6)), 0.45 if slowed > 0.0 else 0.0) if state != Kind.HELD or hold != Power.Hold.FROST else 0.9)
	if bleed > 0.0 and alive():
		var lost: float = minf(bleed, maxf(bleed, 6.0) * delta / BLEED_TIME)
		bleed -= lost
		if mine:
			health = maxf(health - lost, minf(_least(), health))
	_venom_left -= delta
	if _venom_left <= 0.0:
		venom = 0.0
	elif venom > 0.0 and alive() and mine:
		health = maxf(health - venom * _venom_bite * delta, minf(_least(), health))


## A wound or poison alone never kills.
func _least() -> float:
	return 1.0


func _rest() -> void:
	hold = Power.Hold.NONE
	if leap != null:
		_enter(Kind.LEAP)
		play("leap", 0.1, 1.0, 0.2)
		return
	_enter(Kind.FREE)
	play(stance(), 0.15)


## Puts it on the ground it has come to: over steps and roofs, around walls, off an edge, along water.
func _settle(delta: float) -> void:
	if leap != null:
		position = leap.advance(delta)
		if leap.over():
			_touch_down()
		return
	if not mine or climbing:
		return
	var free: bool = swims and state in [Kind.FREE, Kind.DODGE]
	var p: Vector2 = land.ashore(flat(_stood), _around_walls(), position.y)
	var wet: bool = land.over_water(p, position.y)
	var floor_height: float = land.surface(p, position.y)
	if floor_height < position.y - Terrain.STEP:
		if floor_height > Terrain.NOTHING and free:
			leap = _drop((position - _stood) / maxf(delta, 0.001) * 0.7)
			acted.emit("fall", "", 0.0)
			fly(leap)
			return
		p = flat(_stood)  # nobody is pushed or lunges over an edge
		floor_height = land.surface(p, _stood.y)
		if floor_height < _stood.y - Terrain.STEP - 0.01:
			floor_height = maxf(floor_height, 0.0)
	position = Vector3(p.x, move_toward(position.y, floor_height, delta * 9.0), p.y)
	if swims:
		_tread(delta, wet)
	elif not wet:
		_firm = position
	else:  # thrown or pulled there
		position = land.footing(p, position.y) if _firm == Vector3.ZERO else _firm


## In short steps, so that a dash in a slow frame does not come out on the other side of a wall.
func _around_walls() -> Vector2:
	var from: Vector2 = flat(_stood)
	var way: Vector2 = flat(position) - from
	var far: float = way.length()
	var steps: int = ceili(far / 0.3) if far < 3.0 else 1  # further than that somebody was put there
	if steps <= 1:
		return land.push_out(flat(position), position.y, RADIUS * 0.8, false)
	for i: int in steps:
		from = land.push_out(from + way / steps, position.y, RADIUS * 0.8, false)
	return from


func _drop(speed: Vector3) -> Leap:
	var down: Leap = Leap.fall(position, maxf(land.surface(flat(position), position.y), 0.0), speed.limit_length(SPEED))
	var p: Vector2 = land.push_out(flat(down.to), 0.0 if down.to.y < 0.5 else down.to.y, RADIUS, false)
	var height: float = land.surface(p, position.y)
	if land.over_water(p, position.y):  # an edge above water lets nobody in either
		p = flat(position)
		height = land.surface(p, position.y)
	down.to = Vector3(p.x, height, p.y) if height > Terrain.NOTHING else Vector3(position.x, maxf(land.surface(flat(position), position.y), 0.0), position.z)
	return down


func _touch_down() -> void:
	var ended: Leap = leap
	position = leap.to
	leap = null
	if way_art != null and ended.high > 0.0:
		way_art.moment("land")
		stone_art.landed(ended)
	Events.landed.emit(self)
	if state == Kind.LEAP:
		_enter(Kind.FREE)
		play("land", 0.04)
	if mine and swims and land.surface(flat(position), position.y) <= Terrain.NOTHING:
		go_back()


## Water is a border for whoever is on foot. A leap that ends in it touches it for a moment, in which the next leap can begin.
## Otherwise it is back to the last dry place, without harm.
func _tread(delta: float, wet: bool) -> void:
	if not wet:
		_sinking = 0.0
		_dry = _dry + delta if state == Kind.FREE else 0.0
		if _dry > 0.35:
			_leaps = 0
			_firm = position
		return
	_dry = 0.0
	_sinking += delta
	if _sinking > (0.08 if land.swift(flat(position), position.y) else SINKS_AFTER):
		go_back()


## Whoever falls into the water from here on is put down there.
func safe_at(place: Vector3) -> void:
	_firm = place
	_dry = 0.0


func go_back() -> void:
	Events.sank.emit(self)
	_sinking = 0.0
	position = _firm
	push = Vector3.ZERO
	if state != Kind.DOWN:
		_leave()
		_rest()
	Events.landed.emit(self)


## Runs up what stands in the way. At the top it steps over.
func _climb(delta: float) -> bool:
	if not climbs or wish.length() < 0.3 or qi <= 0.0 and not endless_qi:
		return false
	var found: Dictionary = land.wall(flat(position), position.y, flat(wish), RADIUS)
	if found.is_empty() or found["solid"].get("climb", true) == false:
		return false
	var into: Vector2 = -(found["out"] as Vector2)
	if not climbing:
		climbing = true
		Events.leapt.emit(self)
	if not endless_qi:
		qi = maxf(qi - WALL_QI * build.factor("leapCost") * delta, 0.0)
	var along: Vector2 = flat(wish) - into * flat(wish).dot(into)
	position += Vector3(along.x * 3.0, CLIMB_SPEED, along.y * 3.0) * delta
	face(Vector3(into.x, 0, into.y))
	rotation.x = -1.05
	if player.current_animation != "run":
		play("run", 0.05, 1.5)
	var over: Vector2 = flat(position) + into * (RADIUS + 0.75)
	var top: float = land.surface(over, position.y + 0.7)
	if top > position.y - 0.3 and top > 0.1:
		fly(Leap.between(position, Vector3(over.x, top, over.y)))
		acted.emit("leap", "", 0.0)
		climbs = false  # until the button is pressed again
	return true


func _walk(delta: float) -> void:
	if _climb(delta):
		return
	if climbing:  # let go, or out of breath
		leap = _drop(-facing() * 2.0)
		acted.emit("fall", "", 0.0)
		fly(leap)
		return
	if wish.length() > 0.1:
		position += wish.limit_length(1.0) * SPEED * delta
		face(look if look != Vector3.ZERO else wish)
		if player.current_animation != "run":
			play("run", 0.1, 1.15)
		# Slow steps are slow, and somebody who gives way walks backwards.
		player.speed_scale = maxf(wish.length(), 0.45) * (-1.0 if look != Vector3.ZERO and wish.dot(look) < -0.1 else 1.0)
	else:
		player.speed_scale = 1.0
		if player.current_animation != stance() and not (player.current_animation == "land" and state_ms < 200.0):
			play(stance(), 0.18)
		if look != Vector3.ZERO:
			face(look)


func _attack(delta: float, now: float, view: Vector3) -> void:
	var left: float = delta * minf((build.factor("speed") + (stone_art.pace() if stone_art != null else 0.0)) * (signature().pace() if signature() != null else 1.0), FASTEST)
	while left > 0.0 and form != null and state == Kind.ATTACK:
		var part: float = minf(left, FINE_STEP) if _near_stroke(left) else left
		left -= part
		_step(part, now - left)
	for i: int in _drawing:
		_drawing[i].draw(view)
	if form == null or state != Kind.ATTACK:
		return
	if not _goes_on.is_empty() and form.ms >= float(form.move["cancelFromMs"]):
		var rest: Array = _goes_on.slice(1)
		_begin(_goes_on[0], aim)
		_goes_on = rest
		_later_stage = true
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
	# "wait" freezes the pose while the time goes on: the moment before an enemy strikes.
	var pause: Array = running.move.get("wait", [])
	if pause.is_empty() or running.ms < float(pause[0]) or running.ms > float(pause[1]):
		tick(delta)
	else:
		fade_flash(delta)
	if leap == null:
		position += _heading * running.dash_between(before, running.ms)
	var turn_at: float = running.move.get("turnMs", INF)
	if before < turn_at and running.ms >= turn_at:
		face(-_heading)  # past the enemy, and round to its back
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
				fresh.start(look, tint, faint, style().get("brush", {}), str(build.about().get("spread", "")))
				_drawing[i] = fresh
			if look.has("path"):
				_draw_path(_drawing[i], look, running.ms, time)
				continue
			var line: PackedVector3Array = line_of("hand.R" if look["from"] == "weapon" and family() == "fist" and not beast else str(look["from"]))
			# "reach" carries the stroke beyond the weapon, for moves that hit further than the arm.
			var beyond: Vector3 = (line[0] - line[1]).normalized() * float(look.get("reach", 0.0))
			_drawing[i].add(line[0] + beyond, line[1] + beyond * 0.6, time + float(look.get("late", 0.0)))
		elif _drawing.has(i) and running.ms > float(look["ms"][1]):
			if look.has("path"):
				_draw_path(_drawing[i], look, INF, time)
			_drawing[i].finish_now()


## A stroke with a way of its own, see BrushPath. It hangs on where the hero stood when it began.
func _draw_path(stroke: RibbonStroke, look: Dictionary, ms: float, time: float) -> void:
	if stroke.ends_at != INF:
		return
	var what: String = look["path"]
	if stroke.drawn == 0.0:
		var turn: float = 0.0 if BrushPath.still(what) else atan2(_heading.x, _heading.z) + deg_to_rad(float(look.get("turn", 0.0)))
		stroke.stands = Transform3D(Basis(Vector3.UP, turn), position)
	var share: float = clampf((ms - float(look["ms"][0])) / (float(look["ms"][1]) - float(look["ms"][0])), 0.0, 1.0)
	var beyond: Vector3 = Vector3(0, float(look.get("high", 0.0)), float(look.get("out", 0.0)))
	while stroke.drawn < share or share == 1.0 and stroke.drawn <= 1.0:
		var spot: Vector3 = stroke.stands * (BrushPath.at(what, stroke.drawn, float(look["size"])) + beyond)
		stroke.add(spot, spot + Vector3.DOWN, time + float(look.get("late", 0.0)))
		stroke.drawn += PATH_STEP if stroke.path.form != "beads" else PATH_STEP * 0.4


func tick_strokes(now: float) -> void:
	for stroke: RibbonStroke in strokes:
		stroke.tick(now)


# --- Being hit. The target decides whether its own dodge or parry worked.

## Returns "miss", "dodge", "parry", "hit", "break", "finish" or "fell".
func receive(attacker: Fighter, move: Dictionary, direction: Vector3, power: Power = Power.new()) -> String:
	if state == Kind.DOWN or _safe > 0.0:
		return "miss"
	if _slips_away():
		return "dodge"
	if _dashes_perfectly():
		return "parry" if _dash_perfectly(attacker, move) else "dodge"
	if FightState.evades(state, state_ms, build.plus("dodgeWindowMs")):
		_turned_away("dodge")
		return "dodge"
	if _answers(move):
		gain_qi(QI_PARRY)
		_turned_away("parry")
		_answer(attacker)
		return "parry"
	if signature() != null and not move.get("heavy", false) and signature().slips(attacker, move):
		_turned_away("dodge")
		return "dodge"
	if not move.get("unparryable", false) and (art != null and art.turns() or signature() != null and signature().turns()):
		gain_qi(QI_PARRY)
		_safe = 0.35
		return "parry"
	var was_broken: bool = state == Kind.BROKEN
	var heavy: bool = move.get("heavy", false)
	var lost: float = Damage.health(move, was_broken, power, ward) * build.harm(power.inner) * (0.5 if shield > 0.0 else 1.0) * attacker.vigour() * _sheltered()
	if feat_art != null and lost >= health and feat_art.clings():
		lost = health - 1.0
		_safe = 1.0
	health = maxf(health - lost, 0.0)
	var breaks: bool = posture.add(Damage.posture(move, was_broken, power) * (stone_art.steadies() if stone_art != null else 1.0))
	_feel(attacker, move, direction, power)
	if art != null:
		art.hit_taken(lost)
	if passives != null:
		passives.hit_taken(lost, attacker)
		stone_art.hit_taken(lost, attacker)
	if signature() != null:
		signature().hit_taken(lost, attacker)
	if was_broken and move.get("finisher", false):
		fall()
		return "finish"
	if health <= 0.0:
		fall()
		return "fell"
	if breaks:
		break_open()
		return "break"
	if was_broken:
		return "hit"
	if state == Kind.HELD and not heavy:
		if hold == Power.Hold.AIR and power.hold == Power.Hold.AIR:  # kept up by more kicks
			_hold_ms = clampf(_hold_ms + power.hold_ms, _hold_ms, state_ms + 900.0)
		return "hit"
	if power.hold != Power.Hold.NONE:
		be_held(power.hold, power.hold_ms * (1.0 - resist))
	elif _gives_way(heavy):
		stagger(heavy, -direction)
	return "hit"


## What a signature or a banner leaves of harm.
func _sheltered() -> float:
	var left: float = signature().harm() if signature() != null else 1.0
	return left * (Signature.BANNER_HARM if kit != null and Signature.under_banner(position) else 1.0)


## A blow is about to land. Whoever holds something against it takes strength from `power`.
func meets(_attacker: Fighter, _move: Dictionary, _power: Power) -> void:
	pass


func _gives_way(heavy: bool) -> bool:
	if not heavy and feat_art != null and not steady() and feat_art.stands_firm():
		return false
	return not steady() or heavy and not (art != null and art.unshaken())


func _turned_away(what: String) -> void:
	if art != null:
		art.turned_away(what)


## Some forms carry their own dodge.
func _slips_away() -> bool:
	if form == null or not form.move.has("safeMs"):
		return false
	return form.ms >= float(form.move["safeMs"][0]) and form.ms <= float(form.move["safeMs"][1])


## Some forms wait for a blow and answer it by themselves.
func _answers(move: Dictionary) -> bool:
	if form == null or not form.move.has("answer") or move.get("unparryable", false):
		return false
	var span: Array = form.move["answer"]["ms"]
	return form.ms >= float(span[0]) and form.ms <= float(span[1]) + build.plus("perfectMs")


func _answer(attacker: Fighter) -> void:
	var with: String = form.move["answer"]["move"]
	_safe = 0.35
	_enter(Kind.FREE)
	_begin(with, attacker.position - position)


## A missile arrives. True when it is parried out of the air.
func deflects(at: Vector3) -> bool:
	if _dashes_perfectly():
		_dash_perfectly(self, {})
		Events.deflected.emit(self, at)
		return true
	if not _answers({}):
		if not (art != null and art.turns() or signature() != null and signature().turns()):
			return false
		gain_qi(QI_PARRY)
		_safe = 0.35
		Events.deflected.emit(self, at)
		return true
	gain_qi(QI_PARRY)
	_turned_away("parry")
	_safe = 0.2
	Events.deflected.emit(self, at)
	return true


## What is left of its blows while it is poisoned.
func vigour() -> float:
	return clampf(1.0 - venom * feeble, 0.5, 1.0)


## True while small hits do not interrupt this fighter.
func steady() -> bool:
	return shield > 0.0 or state == Kind.ATTACK and (art != null and art.steady() or signature() != null and signature().steady() or form != null and form.move.get("steady", false))


## Knockback, frost, wounds and the white flash: everything a blow does besides health and posture.
func _feel(attacker: Fighter, move: Dictionary, direction: Vector3, power: Power) -> void:
	push = direction * float(move["knockback"]) * power.knock * 6.6 * build.factor("pushed")
	if power.pull > 0.0:
		push = (attacker.position - position).normalized() * sqrt(power.pull) * 7.0 * build.factor("pushed")
	if power.chill > 0.0:
		chill += power.chill
		_chill_left = CHILL_LASTS
	bleed = maxf(bleed, power.bleed)
	if power.venom < 0.0:
		venom = maxf(venom + power.venom, 0.0)
	elif power.venom_bite > 0.0:
		venom += power.venom
		feeble = power.feeble
		_venom_bite = power.venom_bite
		_venom_left = power.venom_s
	flash_white()


## Frozen, tied up or struck at a pressure point: nothing moves until it wears off or a heavy hit comes.
func be_held(by: Power.Hold, ms: float) -> void:
	if ms < 50.0:
		return
	_leave()
	hold = by
	_hold_ms = ms
	_enter(Kind.HELD)
	if by == Power.Hold.FROST:
		chill = 0.0
	elif by == Power.Hold.AIR:
		play("stagger", 0.0, 1.0, 0.05)
		player.advance(0.05)
	acted.emit("held", str(int(by)), ms)


func stagger(heavy: bool, towards: Vector3) -> void:
	_leave()
	hold = Power.Hold.NONE
	_enter(Kind.HURT)
	_hurt_ms = 540.0 if heavy else 300.0
	face(towards)
	play("stagger" if heavy else "hit", 0.03)
	acted.emit("heavy" if heavy else "hurt", "", 0.0)


## Posture is gone: wide open for a finisher.
func break_open() -> void:
	_leave()
	hold = Power.Hold.NONE
	_enter(Kind.BROKEN)
	play("broken", 0.05)
	acted.emit("broken", "", 0.0)


## The answer to a turned blow: a leap back at whoever struck, or to its back with a short weapon.
func _counter(attacker: Fighter, id: String) -> void:
	kit.opening = 0.0
	_safe = 0.35
	var way: Vector3 = attacker.position - position
	way.y = 0.0
	var dash: float = clampf(way.length() - TOUCH, 0.0, 5.5)
	way = way.normalized() if way.length() > 0.01 else facing()
	if StyleData.family(family())["parry"]["effect"] == "behind" and way != Vector3.ZERO and attacker.position.distance_to(position) < 6.0:
		position = attacker.position + way * 1.25
		show_art("slip", position, way, 0.8)
		way = -way
		dash = 0.0
	start(id, way, dash)
	acted.emit("move", id, dash)


## This hero's attack was parried by a master: a short stumble and lost posture. True when that breaks it.
func was_parried(by: Fighter, amount: float) -> bool:
	var breaks: bool = posture.add(amount * by.build.factor("parryPosture"))
	stagger(false, by.position - position)
	_hurt_ms = 380.0
	if breaks:
		break_open()
	return breaks


## Stays off balance for this long.
func reel(ms: float) -> void:
	if state == Kind.HURT:
		_hurt_ms = ms


func fall() -> void:
	_leave()
	hold = Power.Hold.NONE
	chill = 0.0
	bleed = 0.0
	_enter(Kind.DOWN)
	play("death", 0.05, 1.4)
	acted.emit("down", "", 0.0)


## Back on its feet, with this share of its health.
func rise(share: float = 1.0) -> void:
	health = most_health * share
	posture = Posture.new(posture.most)
	push = Vector3.ZERO
	venom = 0.0
	leap = null
	_sinking = 0.0
	_leaps = 0
	_firm = position
	qi = maxf(qi, most_qi * 0.5)
	buffer.clear()
	_rest()
	acted.emit("rise", "", 0.0)


static func flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)
