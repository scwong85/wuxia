class_name KilnFight
extends JumpingLead
## The Kiln Master, in the last yard of the brickyard.
##   DRUM  He and his men strike when the drum does, and hardly anything hurts him. A perfect dash on the beat opens him.
##   SONG  The drum is broken. One of his men sings instead, and it jumps on as at the inn; whoever strikes that one down opens him.
##   HUO   Captain Huo falls silent and begins the sentence. A strong blow on his shield, in time, brings him back.
##   LAST  He has nobody left who tells him when.
##   "who": the companion   "kneels": [x, z] where it takes hold of him   "holds": as at the inn

enum Part { DRUM, SONG, HUO, LAST }

const FLOORS: Dictionary[int, Array] = {0: [0.82, 0.64], 1: [0.54, 0.44, 0.34]}  ## his health in each part, step by step
const IN_TIME: float = 16.0  ## seconds to reach Huo
const REACH: float = 3.6
const HEALS: float = 0.12
const STEPS: int = 8

var part: Part = Part.DRUM
var step: int = 0
var _left: float = IN_TIME
var _kneels: Vector3
var _hit_him: bool = false


func _init(game: Journey, index: int, about: Dictionary) -> void:
	super(game, index, about)
	_kneels = Fighter.land.footing(Terrain.pair(about["kneels"]), 0.6)


func master() -> Foe:
	return _kind("kilnmaster")


func _kind(id: String) -> Foe:
	for foe: Foe in band().foes:
		if foe.about.get("id", "") == id:
			return foe
	return null


func busy() -> bool:
	return not over and fights()


func times() -> int:
	return SEATS  # it goes on until he gives way


func _holds() -> float:
	return float(_about["holds"])


func back() -> float:
	return 4.0


func status() -> String:
	if not busy():
		return ""
	match part:
		Part.DRUM:
			return Words.say("Dash on the beat of the drum")
		Part.SONG:
			return Words.say("Strike down the one who sings")
		Part.HUO:
			return Words.say("A strong blow on Huo's shield: %d") % maxi(ceili(_left), 0)
	return ""


func signs() -> Array[Dictionary]:
	if part == Part.HUO and busy():
		return [{"at": _kneels + Vector3(0, 2.8, 0), "seal": "霍", "ink": PaperTheme.SEAL, "text": "Strike his shield", "always": true}]
	return super() if part == Part.SONG else [] as Array[Dictionary]


func tick(delta: float) -> void:
	if over:
		return
	var he: Foe = master()
	if not fights() or he == null:
		if _tide > 0 or step > 0:
			_begin_anew()
		return
	if _game.tide != _tide:
		_follow(_game.tide)
	if _tide == 0 and _game.shared.keeps():
		_go_to(_state(Part.DRUM, 0, -1))
	if not he.alive():
		if _game.shared.keeps():
			_go_to(_state(Part.LAST, STEPS - 1, -1))
		return
	for foe: Foe in band().foes:
		foe.sung = part != Part.LAST or foe != he
		if foe.about.get("id", "") == "drumman":
			foe.far_off = true
	he.keeps = _floor()
	held += delta
	var huo: Follower = companion(_about["who"])
	if huo != null:
		huo.kneels = _kneels if part == Part.HUO else Vector3.INF
	match part:
		Part.SONG:
			_mark(delta)
		Part.HUO:
			_left -= delta
			_say("huo1", _about["who"], "It was…")
			if _left < IN_TIME * 0.5:
				_say("huo2", _about["who"], "It was a…")
	if _game.shared.keeps():
		_lead(he, delta)


func _floor() -> float:
	var steps: Array = FLOORS.get(int(part), [])
	if steps.is_empty():
		return 0.34 if part == Part.HUO else 0.0
	return float(steps[mini(step, steps.size() - 1)])


func did(what: String) -> void:
	if part == Part.HUO and what == "strong" and _game.hero.position.distance_to(_kneels) < REACH:
		_hit_him = true


# --- What the keeper decides

func _lead(he: Foe, delta: float) -> void:
	match part:
		Part.DRUM, Part.SONG:
			if he.worn:
				he.worn = false
				var steps: Array = FLOORS[int(part)]
				if step + 1 < steps.size():
					_go_to(_state(part, step + 1, lead))
				else:
					_go_to(_state(Part.SONG if part == Part.DRUM else Part.HUO, 0, -1))
			elif part == Part.SONG:
				_keep(band(), delta)
		Part.HUO:
			if _hit_him or Party.together() and _game.shared.allies.values().any(func(one: Ally) -> bool: return one.alive() and one.position.distance_to(_kneels) < REACH and one.state == Fighter.Kind.ATTACK):
				_go_to(_state(Part.LAST, 0, -1))
			elif _left <= 0.0:
				he.health = minf(he.health + he.most_health * HEALS, he.most_health)
				_go_to(_state(Part.HUO, (step + 1) % (STEPS - 1), -1))


## One who sang is down, and he does not know when to strike. Then somebody else begins.
func _keep(all: Band, delta: float) -> void:
	var foe: Foe = leader()
	if foe != null and foe.alive() and held < _holds():
		return
	if foe != null and not foe.alive():
		_go_to(_state(part, step, -1))
		_quiet = 0.0
		return
	_quiet += delta
	if foe != null or _quiet > (3.4 if master().state == Fighter.Kind.BROKEN else 0.8):
		_pass_on(all, step)


func _state(next: Part, at_step: int, who: int) -> int:
	return 1 + (int(next) * STEPS + at_step) * SEATS + who + 1


## From JumpingLead: only who sings has changed.
func _pass_on(all: Band, _now: int) -> void:
	var may: Array[Foe] = all.foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.about.get("chorus", false) and foe.rank() == "fodder")
	if not may.is_empty():
		_quiet = 0.0
		_go_to(_state(part, step, may[randi() % may.size()].number - all.first))


# --- What everybody works out

func _follow(tide: int) -> void:
	_tide = tide
	if tide <= 0:
		_begin_anew()
		return
	var he: Foe = master()
	var next: Part = ((tide - 1) / SEATS / STEPS) as Part
	var at_step: int = (tide - 1) / SEATS % STEPS
	var old: Foe = leader()
	lead = (tide - 1) % SEATS - 1
	held = 0.0
	_take_the_stick()
	if old != null:
		var down: bool = not old.alive()
		old.lead_on(false, down)
		if down and he != null and he.alive() and part == Part.SONG and next == Part.SONG:
			if _game.shared.keeps():
				he.break_open()
			_game.hud.announce("He's lost the beat", "Now, while he stands open!")
	if leader() != null:
		leader().lead_on(true)
	if next == Part.LAST and at_step == STEPS - 1:
		part = next
		_wake(band())
		return
	var changed: bool = next != part or tide == _state(Part.DRUM, 0, -1) or next == Part.HUO and at_step != step
	part = next
	step = at_step
	if changed and he != null:
		_begin(he)


func _begin(he: Foe) -> void:
	he.about = he.about.duplicate()
	he.about["chorus"] = part in [Part.DRUM, Part.SONG]
	he.about["opened"] = part in [Part.DRUM, Part.LAST]
	he.about["hard"] = [0.3, 0.12, 0.12, 1.0][int(part)]
	_hit_him = false
	match part:
		Part.DRUM:
			_game.hud.announce("Sixty men and one drum", "They strike when it does. Dash on the beat, and he stands open.")
		Part.SONG:
			_silence("drumman")
			_game.impact.sound.play("burst")
			_game.camera.kick(Vector3.DOWN, 1.0)
			_game.hud.announce("The drum is broken", "Now one of them sings in its place. Strike that one down.")
			_say("song", _about["who"], "They don't need the drum! One of 'em's calling it! Find him!")
		Part.HUO:
			_left = IN_TIME
			_silence("brickman")
			if step == 0:
				_game.hud.announce("Captain Huo has gone quiet", "Bring him back! A strong blow, right on his shield.")
			else:
				_game.hud.announce("He's got half of it out", "Again! A strong blow on his shield!")
		Part.LAST:
			_game.hud.announce("Captain Huo is back", "Nobody tells the Kiln Master when to strike any more. Finish it.")
			_say("back", _about["who"], "OW! What was that for? …Where's my spear? WHERE'S MY SPEAR?")


## They sit down, and are out of it.
func _silence(kind: String) -> void:
	for foe: Foe in band().foes:
		if foe.about.get("id", "") == kind and foe.alive():
			foe.lead_on(false, true)
			foe.far_off = false
			foe.sung = false
			foe.fall()
			foe.play("broken", 0.2)


func _begin_anew() -> void:
	part = Part.DRUM
	step = 0
	_left = IN_TIME
	_hit_him = false
	super()
	var he: Foe = master()
	if he != null:
		he.keeps = 0.0
		he.worn = false
		he.sung = false
	for foe: Foe in band().foes:
		foe.lead_on(foe.about.get("id", "") == "drumman")
	var huo: Follower = companion(_about["who"])
	if huo != null:
		huo.kneels = Vector3.INF


func _wake(all: Band) -> void:
	var huo: Follower = companion(_about["who"])
	if huo != null:
		huo.kneels = Vector3.INF
	super(all)
