class_name Foe
extends Fighter
## An enemy. In a party one game keeps the enemies. In the others `mine` is false: they show at once what they hit,
## and take health, broken posture and death from the keeper.

const LATE_FINISHER: float = 0.4  ## a friend's finisher still counts this long after the posture has recovered
const GONE_AFTER_MS: float = 1900.0
const PLACE: int = 1000  ## lives of the enemies in place n start at n * PLACE, so news about another place is recognised
const YIELDS_MS: float = 1300.0  ## who only trains kneels for so long
const VOICE_DOWN_MS: float = 5000.0  ## one of a chorus gets up again after this, as long as somebody leads it
const PALE: float = 0.42
const WAITING: int = 9  ## how SharedFight writes that an enemy has not come yet; one more than the last state

var about: Dictionary = {}  ## its entry in data/enemies.json
var wave: int = 0
var waiting: bool = false  ## has not entered yet
var number: int = -1  ## what every game of a party calls it, see Stage.numbered
var trait_of: Dictionary = {}  ## what sets the leader of a strong group apart, see "traits" in data/zones.json
var quiet: bool = false  ## it comes without a sign, because it was there all the time
var home: Vector3
var ground: Rect2  ## it never leaves this part of the place, such as a stage; empty for everybody else
var life: int = 0  ## counts how often it got up, so late news about an earlier life is recognised
var phase: int = 1
var guide: Guide = Guide.new()
var mind: Mind
var _since_broken: float = INF
var _lure: Vector3 = Vector3.ZERO  ## an image it takes for the hero
var _lured: float = 0.0  ## seconds
var _wrong: float = 0.0
var friends: Array[Foe] = []  ## who came with it, itself included
var heartened: float = 0.0  ## seconds in which a drum or a howl makes it stronger
var _heart: Foe  ## whose: without it that ends at once
var _spur: float = 1.0  ## how much harder it strikes while it is heartened
var _bare: float = 0.0  ## seconds in which its shield is down
var _covered: bool = false  ## its shield has taken this blow
var _done: FormClock  ## the move whose deed for its friends is done
var far_off: bool = false  ## nothing reaches it, see FerryFight
var keeps: float = 0.0  ## the share of its health that nobody can take from it for now
var worn: bool = false  ## it has lost all the rest
var spared: bool = false  ## a lesson is not over yet, so nothing brings it down
var sung: bool = false  ## the voice goes on whoever falls, see JumpingLead
var muted: float = 0.0  ## seconds in which it cannot call the others, see Power.hush
var dull: float = 1.0  ## the share of a blow that it feels, because it is not the one who matters, see JumpingLead
var hushed: bool = false  ## it looks on and strikes at nobody, so that a trick can be seen for the first time
var unaware: bool = false  ## it has noticed nobody yet, and feels the first blow twice, see Watch
var unseen: bool = false  ## the reeds hide it, see Reeds
var scratches: int = 0  ## how many blows have only scratched it
var _spent: float = 0.0  ## seconds that one who "opens" has its guard down after a blow
static var _faces: int = 0
var _last: String = ""  ## its last move, for what is still flying


## `about` as in data/enemies.json.
static func make(kind: String, players: int = 1, level: int = 0) -> Foe:
	var data: Dictionary = StyleData.enemies()[kind]
	var made: Foe = Foe.new(data["body"], data["style"], "", float(data["health"]), 3 if data["rank"] == "fodder" else 8)
	made.about = data
	made.name = kind.capitalize()
	made.scale = Vector3.ONE * float(data.get("size", 1.0))
	made.resist = float(data.get("resist", 0.0))
	made.ward = Damage.ward_of(data.get("ward", ""))
	made.mind = Mind.new(made)
	if data.has("looks"):  # an ordinary person, each with a face of their own
		_faces += 1
		made.appearance = Appearance.stranger(int(data["looks"][_faces % data["looks"].size()]))
	if data.has("person"):  # somebody of the story, as they look there
		made.appearance = Appearance.of_person(World.person(data["person"]))
		made.shown = Appearance.worn_by(World.person(data["person"]))
	made.pale = float(data.get("pale", PALE if data.get("chorus", false) or data.get("leads", false) else 0.0))
	var next: Build = Build.new()
	next.extra["pushed"] = -float(data.get("weight", 0.0))
	next.extra["damage"] = 0.14 * level - float(data.get("gentle", 0.0))
	var big: bool = data["rank"] != "fodder"
	made.learn(next)
	made.most_health = float(data["health"]) * (1.0 + 0.12 * level) * (1.0 + (0.7 if big else 0.15) * (players - 1))
	made.health = made.most_health
	made.posture.most = float(data["posture"]) * (1.0 + 0.05 * level) * (1.0 + (0.45 if big else 0.0) * (players - 1))
	return made


func _init(kind: String, style_id: String, weapon: String, health_most: float, brushes: int = 4) -> void:
	super(kind, [style_id], weapon, health_most, brushes)
	own_tint = Color(0.55, 0.20, 0.15)
	tint = own_tint
	rises = false


## The leader of a strong group in a zone.
func stand_out(which: String) -> void:
	trait_of = Zone.trait_of(which)
	about = about.duplicate()
	about["speed"] = float(about["speed"]) * float(trait_of.get("speed", 1.0))
	if trait_of.has("rest"):
		about["attacks"] = (about["attacks"] as Array).duplicate(true)
		for one: Dictionary in about["attacks"]:
			one["rest"] = [float(one["rest"][0]) * float(trait_of["rest"]), float(one["rest"][1]) * float(trait_of["rest"])]
	scale *= 1.12
	most_health *= float(trait_of.get("health", 1.0))
	health = most_health
	posture.most *= float(trait_of.get("posture", 1.0))
	resist = minf(resist + float(trait_of.get("weight", 0.0)), 0.9)


## What it does for those around it all the time. Every game counts the same; the keeper's word on health stands.
func _lead_on(delta: float) -> void:
	if not trait_of.has("reach"):
		return
	for friend: Foe in friends:
		if friend == self or not friend.alive() or friend.position.distance_to(position) > float(trait_of["reach"]):
			continue
		if trait_of.has("rouses"):
			friend.heartened = maxf(friend.heartened, 0.5)
			friend._heart = self
			friend._spur = float(trait_of["damage"])
		elif mine:
			friend.health = minf(friend.health + friend.most_health * float(trait_of["mends"]) * delta, friend.most_health)


func rank() -> String:
	return about.get("rank", "fodder")


func title() -> String:
	return about.get("name", "") if trait_of.is_empty() else "%s · %s" % [trait_of["name"], about.get("name", "")]


## Says whether this game keeps it.
func hand_to(us: bool) -> void:
	if mine == us:
		return
	mine = us
	guide.hear(position, facing(), Vector3.ZERO)
	wish = Vector3.ZERO
	look = Vector3.ZERO


# --- Coming and going

## Out of sight until its wave comes.
func wait() -> void:
	waiting = true
	visible = false
	state = Kind.DOWN


func enter() -> void:
	waiting = false
	visible = true
	position = home
	_safe = 0.4
	guide.hear(home, facing(), Vector3.ZERO)
	_rest()
	if not quiet:
		show_art("enter", position, facing(), 1.0 if rank() == "fodder" else 1.7)


func alive() -> bool:
	return not waiting and super()


func advance(delta: float, now: float, view: Vector3) -> void:
	if waiting:
		return
	muted = maxf(muted - delta, 0.0)
	_since_broken = 0.0 if state == Kind.BROKEN else _since_broken + delta
	_wrong += delta
	_lured = maxf(_lured - delta, 0.0)
	_bare = maxf(_bare - delta, 0.0)
	if about.has("opens"):  # between two blows of the chorus
		_spent = float(about["opens"]["seconds"]) if state == Kind.ATTACK else maxf(_spent - delta, 0.0)
	heartened = maxf(heartened - delta, 0.0) if is_instance_valid(_heart) and _heart.alive() else 0.0
	if not mine:
		guide.steer(self, delta)
	_track()
	if (trait_of.has("rouses") or trait_of.has("mends")) and alive():
		_lead_on(delta)
	super(delta, now, view)
	if mine and ground.has_area():
		position = Vector3(clampf(position.x, ground.position.x, ground.end.x), position.y, clampf(position.z, ground.position.y, ground.end.y))
	_care()
	if state != Kind.DOWN or rises or not visible:
		return
	if about.get("chorus", false) and led():
		if mine and state_ms > VOICE_DOWN_MS:
			var here: Vector3 = position
			rise(0.6)
			position = here
	elif about.get("yields", false):
		visible = state_ms < YIELDS_MS
	elif state_ms > GONE_AFTER_MS:
		visible = false
		show_art("gone", position, facing(), 0.8)


func hide_in_reeds(on: bool) -> void:
	if on != unseen:
		unseen = on
		(get_child(0) as Node3D).visible = not on


## While it winds up, an attack still turns towards its target.
func _track() -> void:
	if form == null or form.ms > float(form.move.get("trackMs", 0.0)):
		return
	if not mine:
		_heading = guide.heading
	elif mind != null and is_instance_valid(mind.target):
		var way: Vector3 = sees(mind.target) - position
		way.y = 0.0
		if way.length() > 0.2:
			_heading = _heading.slerp(way.normalized(), 0.16).normalized() if _heading.dot(way.normalized()) > -0.95 else way.normalized()
	face(_heading)


## It goes for an image at this place for a while. The great ones notice sooner.
func lure(at: Vector3, seconds: float) -> void:
	_lure = at
	_lured = seconds * (0.5 if rank() == "boss" else 1.0)


## Where it believes the hero to be.
func sees(hero: Fighter) -> Vector3:
	return _lure if _lured > 0.0 else hero.position


## True while its attack is on the way but has not landed, for the warning.
func winding_up() -> bool:
	return form != null and not form.windows.is_empty() and form.ms < float(form.windows[0]["from"]) and float(form.move["damage"]) > 0.0


# --- What only some of them can do, see docs/enemies-design.md

func start(id: String, heading: Vector3, dash: float) -> void:
	_last = id
	super(id, heading, dash)


## A drum or a howl gives its friends heart, a flask closes their wounds. Every game sees it happen; the keeper counts the health.
func _care() -> void:
	if form == null or form == _done:
		return
	var rally: Dictionary = about.get("rally", {})
	var mends: Dictionary = about.get("mends", {})
	if form.id == rally.get("move", "") and form.ms >= float(rally["atMs"]):
		_done = form
		for friend: Foe in friends:
			if friend.alive() and friend.position.distance_to(position) < float(rally["reach"]):
				friend.heartened = float(rally["seconds"])
				friend._heart = self
				friend._spur = float(rally["damage"])
				show_art("whet", friend.position, friend.facing(), 0.8)
	elif form.id == mends.get("move", "") and form.ms >= float(mends["atMs"]):
		_done = form
		var friend: Foe = worst_hurt()
		if friend != null:
			show_art("mend", friend.position, friend.facing(), 1.0)
			if mine:
				friend.heal(friend.most_health * float(mends["share"]))


## Becomes the one who begins, or one of the others again. Who was struck down while leading is awake and out of it.
func lead_on(leads: bool, awake: bool = false) -> void:
	if about.get("leads", false) == leads and not awake or not about.has("chorus"):
		return
	about = about.duplicate()
	about["leads"] = leads
	about["chorus"] = not leads and not awake
	about["passes"] = leads
	if leads:
		health = most_health
		posture.value = 0.0


## Somebody sings first, and the others follow.
func led() -> bool:
	return sung or friends.any(func(friend: Foe) -> bool: return friend.about.get("leads", false) and friend.alive())


## Who needs its flask most, or null.
func worst_hurt() -> Foe:
	var found: Foe = null
	var least: float = 0.7
	for friend: Foe in friends:
		var share: float = friend.health / friend.most_health
		if friend != self and friend.alive() and share < least and friend.position.distance_to(position) < float(about["mends"]["reach"]):
			least = share
			found = friend
	return found


func vigour() -> float:
	return super() * (_spur if heartened > 0.0 else 1.0)


func power() -> Power:
	var made: Power = super()
	var sting: Dictionary = about.get("venom", {})
	if _last in sting.get("moves", []):
		made.venom = float(sting["layers"])
		made.venom_bite = float(sting["bite"])
		made.venom_s = float(sting["seconds"])
	return made


## A shield takes most of what comes from the front while its bearer is not striking. A heavy blow knocks it aside.
func meets(attacker: Fighter, move: Dictionary, power_of_it: Power) -> void:
	_covered = false
	if power_of_it.hush > 0.0 and facing().dot(attacker.position - position) < 0.0:
		muted = power_of_it.hush
	if about.has("hard") and state != Kind.BROKEN:  # it takes more than that, unless a perfect dash has opened it
		power_of_it.damage *= float(about["hard"])
		scratches += 1
	elif _spent > 0.0 and state != Kind.ATTACK:
		power_of_it.damage *= float(about["opens"]["more"])
	power_of_it.damage *= dull * (Watch.SURPRISE if unaware else 1.0)
	var guard: Dictionary = about.get("shield", {})
	if guard.is_empty() or state != Kind.FREE or _bare > 0.0 or move.get("finisher", false):
		return
	if absf(flat(facing()).angle_to(flat(attacker.position - position))) > deg_to_rad(float(guard["degrees"])) * 0.5:
		return
	if move.get("heavy", false):
		_bare = float(guard["bare"])
		show_art("shove", position, -facing(), 0.7)
		return
	_covered = true
	power_of_it.damage *= float(guard["leaves"])
	power_of_it.posture *= 0.6
	power_of_it.knock *= 0.3
	power_of_it.pull = 0.0
	power_of_it.hold = Power.Hold.NONE
	show_art("firm", position + facing() * 0.5, facing(), 0.7)


## Whoever charges into a wall has only itself to blame.
func _settle(delta: float) -> void:
	var wanted: Vector3 = position
	super(delta)
	if not mine or form == null or form.id != about.get("crashes", "") or form.ms > float(form.move["dash"]["toMs"]):
		return
	if (wanted - position).dot(_heading) > 0.06:
		show_art("quake", position + _heading * fore * scale.x, _heading, 0.8)
		var breaks: bool = posture.add(posture.most * 0.6)
		push = -_heading * 4.0
		stagger(true, _heading)
		_hurt_ms = 1700.0
		if mind != null:
			mind.forget()
		if breaks:
			break_open()


# --- Being hit

func steady() -> bool:
	return super() or about.has("poise")


func _gives_way(heavy: bool) -> bool:
	if _covered:
		return false
	match str(about.get("poise", "")):
		"light":
			return heavy and state != Kind.ATTACK
		"heavy":
			return false
	return super(heavy)


## The keeper of the enemies says how sick it is.
func hear_venom(layers: float, weak: float) -> void:
	venom = layers
	if layers > 0.0:
		feeble = weak
		_venom_left = 1.0


## Neither do they carry a boss past its next phase: that takes a blow.
func _least() -> float:
	return _floor() + 1.0


## The health at which the next phase begins, or 0.
func _floor() -> float:
	var phases: Array = about.get("phases", [])
	return maxf(float(phases[phase - 1]["below"]) if phase <= phases.size() else 0.0, keeps) * most_health


func receive(attacker: Fighter, move: Dictionary, direction: Vector3, power: Power = Power.new()) -> String:
	if waiting or far_off:
		return "miss"
	if spared:
		health = most_health
	var finishes: bool = move.get("finisher", false)
	if mine:
		if finishes and alive() and state != Kind.BROKEN and _since_broken < LATE_FINISHER:
			break_open()
		if _floor() > 0.0 and alive() and _safe <= 0.0 and not _slips_away() and not _answers(move):
			var lost: float = Damage.health(move, state == Kind.BROKEN, power, ward)
			if finishes and state == Kind.BROKEN or health - lost <= _floor():
				_feel(attacker, move, direction, power)
				_next_phase()
				return "hit"
		if not spared:
			return super(attacker, move, direction, power)
		if finishes:
			move = move.duplicate()
			move.erase("finisher")
		var felt: String = super(attacker, move, direction, power)
		return "hit" if felt == "fell" else felt
	if not alive() or _slips_away():
		return "miss"
	if _answers(move):
		return "parry"
	guide.calm = 0.35
	_feel(attacker, move, direction, power)
	if state == Kind.BROKEN:
		if finishes and _floor() <= 0.0:
			fall()
			return "finish"
	elif power.hold != Power.Hold.NONE:
		be_held(power.hold, power.hold_ms * (1.0 - resist))
	elif state != Kind.HELD and _gives_way(bool(move.get("heavy", false))):
		stagger(bool(move.get("heavy", false)), -direction)
	return "hit"


func _next_phase() -> void:
	health = _floor()
	posture = Posture.new(posture.most)
	if keeps > 0.0:
		worn = true
		_leave()
		_rest()
		return
	var next: Dictionary = about["phases"][phase - 1]
	phase += 1
	_begin_phase(next)
	start(next["enter"], facing(), 0.0)
	acted.emit("move", next["enter"], 0.0)


## Follows somebody up or down.
func leap_to(goal: Vector3) -> void:
	leap_goal = goal
	_spring()


func _begin_phase(next: Dictionary) -> void:
	build.extra["speed"] = float(next.get("speed", 0.0))
	if next.has("ward"):
		ward = Damage.ward_of(next["ward"])
	Events.phase_begun.emit(self, next)


func _feel(attacker: Fighter, move: Dictionary, direction: Vector3, power: Power) -> void:
	power.chill *= 1.0 - resist
	super(attacker, move, direction, power)


## Reels longer than a hero does, because this is the reward for the parry.
func was_parried(by: Fighter, amount: float) -> bool:
	if not mine:
		guide.calm = 0.35
		stagger(true, by.position - position)
		return false
	var breaks: bool = posture.add(amount * by.build.factor("parryPosture")) or about.get("opened", false)
	stagger(true, by.position - position)
	_hurt_ms = 700.0
	if mind != null:
		mind.forget()
	if breaks:
		break_open()
	elif about.get("chorus", false):  # one who strikes on the same beat loses it as well
		for friend: Foe in friends:
			if friend != self and friend.alive() and friend.about.get("opened", false) and friend.about.get("chorus", false) and friend.state != Kind.BROKEN and friend.position.distance_to(by.position) < 8.0:
				friend.break_open()
	return breaks


## Out of step for a moment, and an easy prey.
func reel(ms: float) -> void:
	stagger(true, facing())
	_hurt_ms = ms
	if mind != null:
		mind.forget()


## Whoever has noticed nobody stands as one stands on a long watch.
func stance() -> String:
	if not unaware or beast:
		return super()
	return "hold_tall" if style()["stance"] == "spear_idle" else "hold_low"


func fall() -> void:
	if spared:  # whatever it was, the lesson goes on
		health = most_health
		return
	if mind != null:
		mind.forget()
	super()
	if about.get("yields", false):
		play("broken", 0.1)
	if about.get("leads", false) and not about.get("passes", false):  # and the others wake up
		for friend: Foe in friends:
			if friend.alive() and friend.about.get("chorus", false):
				friend.fall()
				friend.play("broken", 0.2)


func rise(share: float = 1.0) -> void:
	super(share)
	life += 1
	position = home
	visible = true
	_since_broken = INF


# --- News from the keeper

## What the keeper says about it. Small differences are only timing; one that lasts is put right.
func hear(place: Vector3, heading: Vector3, pace: Vector3, their_state: Kind, their_life: int) -> void:
	guide.hear(place, heading, pace)
	if waiting:
		return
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


## A guest notices the next phase by the health.
func hear_health(now_health: float) -> void:
	while _floor() > 0.0 and now_health <= _floor() + 0.5:
		phase += 1
		_begin_phase(about["phases"][phase - 2])


static func _lasting(kind: Kind) -> bool:
	return kind in [Kind.DOWN, Kind.BROKEN, Kind.HELD]
