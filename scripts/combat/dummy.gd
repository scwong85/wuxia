class_name Dummy
extends Fighter
## Something to practise on. It goes back to its place after a beating, and attacks slowly when told to.
## In a party one game keeps the dummies. In the others `mine` is false: they show at once what they hit, and take
## health, broken posture and death from the keeper.

const REST: float = 1.3  ## seconds between two attacks of the same dummy
const LATE_FINISHER: float = 0.4  ## a friend's finisher still counts this long after the posture has recovered

var home: Vector3
var attacks: bool = false
var life: int = 0  ## counts how often it got up, so late news about an earlier life is recognised
var guide: Guide = Guide.new()
var _wait: float = 0.6
var _calm: float = 0.0
var _since_broken: float = INF
var _wrong: float = 0.0


func _init(kind: String, style_id: String, weapon: String, place: Vector3, size: float = 1.0) -> void:
	super(kind, [style_id], weapon, 420.0)
	home = place
	position = place
	scale = Vector3.ONE * size
	tint = Color(0.55, 0.20, 0.15)


## Says whether this game keeps it.
func hand_to(us: bool) -> void:
	if mine == us:
		return
	mine = us
	rises = us
	guide.hear(position, facing(), Vector3.ZERO)
	wish = Vector3.ZERO


## `may_attack` is true for one dummy at a time.
func think(delta: float, hero: Fighter, may_attack: bool) -> void:
	wish = Vector3.ZERO
	var way: Vector3 = hero.position - position
	way.y = 0.0
	_calm = 0.0 if state != Kind.FREE else _calm + delta
	if state != Kind.FREE:
		return
	if attacks and may_attack and hero.alive():
		_wait -= delta
		if way.length() > 2.1:
			wish = way.normalized() * 0.55
		elif _wait <= 0.0:
			_wait = REST
			begin(style()["chain"][0], way)
		else:
			face(way)
		return
	var back: Vector3 = home - position
	back.y = 0.0
	if back.length() > 0.25 and _calm > 1.4:
		wish = back.limit_length(1.0) * 0.6
	else:
		face(way)


func advance(delta: float, now: float, view: Vector3) -> void:
	_since_broken = 0.0 if state == Kind.BROKEN else _since_broken + delta
	_wrong += delta
	if not mine:
		guide.steer(self, delta)
	super(delta, now, view)


## True while its attack is on the way but has not landed, for the warning over its head.
func winding_up() -> bool:
	return form != null and form.ms < float(form.windows[0]["from"])


func receive(attacker: Fighter, move: Dictionary, direction: Vector3, power: Power = Power.new()) -> String:
	var finishes: bool = move.get("finisher", false)
	if mine:
		if finishes and alive() and state != Kind.BROKEN and _since_broken < LATE_FINISHER:
			break_open()
		return super(attacker, move, direction, power)
	if not alive():
		return "miss"
	guide.calm = 0.35
	_feel(attacker, move, direction, power)
	if state == Kind.BROKEN:
		if finishes:
			fall()
			return "finish"
	elif power.hold != Power.Hold.NONE:
		be_held(power.hold, power.hold_ms * (1.0 - resist))
	elif move.get("heavy", false) or state != Kind.HELD and not steady():
		stagger(bool(move.get("heavy", false)), -direction)
	return "hit"


func was_parried(by: Fighter, amount: float) -> bool:
	if mine:
		return super(by, amount)
	guide.calm = 0.35
	stagger(true, by.position - position)
	return false


func rise(share: float = 1.0) -> void:
	super(share)
	life += 1
	position = home
	_since_broken = INF


## What the keeper says about it. Small differences are only timing; one that lasts is put right.
func hear(place: Vector3, heading: Vector3, pace: Vector3, their_state: Kind, their_life: int) -> void:
	guide.hear(place, heading, pace)
	if their_life != life:
		rise()
		life = their_life
		position = place
		if their_state == Kind.DOWN:
			fall()
		return
	if their_state == state or not _lasting(their_state) and not _lasting(state):
		_wrong = 0.0
	elif _wrong > 0.6:
		match their_state:
			Kind.DOWN:
				fall()
			Kind.BROKEN:
				break_open()
			Kind.HELD:
				be_held(Power.Hold.THREAD, 400.0)
			_:
				_rest()


static func _lasting(kind: Kind) -> bool:
	return kind in [Kind.DOWN, Kind.BROKEN, Kind.HELD]
