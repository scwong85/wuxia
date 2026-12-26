class_name SharedFight
extends Node
## One fight in several games. Each game decides everything about its own hero. One of them, the keeper, decides about
## the enemies: where they walk, whom they attack, their health, posture and death.
##
## Whoever hits an enemy shows it at once and sends a claim. The keeper settles it and answers everybody. Several times
## a second it also sends the whole state of the enemies, so nothing that gets lost stays wrong.
## When the keeper leaves or falls silent, another game takes over with the enemies as they are. Every change of hands
## raises `term`, so a game that wakes up late knows that it has to follow.

const SILENCE: float = 2.5
const RANK: float = 0.6  ## seconds between the first and the next game that would take over
const MOVE_EVERY: float = 0.05
const SNAP_EVERY: float = 1.0 / 12.0
const HELP_REACH: float = 1.9
const HELP_TIME: float = 3.0
const RESET_AFTER: float = 2.0
const STARTS: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1.4, 0, 0.6), Vector3(-1.4, 0, 0.6), Vector3(0, 0, 1.6)]

var allies: Dictionary[int, Ally] = {}
var keeper: int = 0
var term: int = 0
var help: float = 0.0  ## how far a friend has helped this hero up, 0 to 1
var deaths: Dictionary[String, bool] = {}  ## "enemy:life" of every enemy that is known to be dead
var _arena: Arena
var _claims: Dictionary[int, Dictionary] = {}  ## what this game hit and the keeper has not settled yet
var _claim: int = 0
var _settled: Dictionary[String, bool] = {}
var _health: Array[float] = []  ## of each enemy, as the keeper last said
var _silent: float = 0.0
var _next_move: float = 0.0
var _next_snap: float = 0.0
var _sent: int = 0
var _heard: Dictionary[int, int] = {}  ## last number of each friend's move, and of the keeper's snap under 0
var _all_down: float = 0.0


func _init(arena: Arena) -> void:
	_arena = arena


func _ready() -> void:
	Party.began.connect(_on_began)
	Party.ended.connect(func(_why: String) -> void: _on_ended())
	Party.came.connect(_on_came)
	Party.left.connect(_on_left)
	Party.heard.connect(_on_heard)
	_arena.hero.acted.connect(_on_hero_acted)
	_arena.hero.showed.connect(func(what: String, at: Vector3, direction: Vector3, size: float) -> void:
		Party.send("art", [what, Fighter.flat(at), Fighter.flat(direction), size]))
	for i: int in _arena.dummies.size():
		_health.append(0.0)
		_arena.dummies[i].acted.connect(_on_foe_acted.bind(i))
	Events.felled.connect(func(who: Fighter) -> void:
		if keeps() and who is Dummy:
			_note_death(_arena.dummies.find(who), (who as Dummy).life))


## True when this game decides about the enemies, as it always does alone.
func keeps() -> bool:
	return not Party.together() or keeper == Party.me


# --- Coming and going

func _on_began() -> void:
	var first: bool = Party.members.size() == 1
	keeper = Party.me if first else 0
	term = 1 if first else 0
	_silent = 0.0
	_claims.clear()
	_settled.clear()
	_heard.clear()
	deaths.clear()
	_arena.hero.rises = false
	_arena.hero.own_tint = Ally.TINTS[(Party.me - 1) % Ally.TINTS.size()]
	_arena.hero.learn(_arena.hero.build)
	if not first:
		_arena.hero.position = STARTS[(Party.me - 1) % STARTS.size()]
	for id: int in Party.friends():
		_on_came(id)
	_hand_over()


func _on_ended() -> void:
	for id: int in allies.keys():
		_on_left(id)
	keeper = 0
	_claims.clear()
	_arena.hero.rises = true
	_arena.hero.own_tint = Ally.TINTS[0]
	_arena.hero.learn(_arena.hero.build)
	_hand_over()


func _on_came(id: int) -> void:
	if allies.has(id):
		return
	var ally: Ally = Ally.new(id)
	ally.position = STARTS[(id - 1) % STARTS.size()]
	ally.guide.hear(ally.position, Vector3(0, 0, 1), Vector3.ZERO)
	allies[id] = ally
	_dress(id)
	_arena.welcome(ally)
	_next_snap = 0.0


func _on_left(id: int) -> void:
	if allies.has(id):
		_arena.farewell(allies[id])
		allies[id].queue_free()
		allies.erase(id)
	_heard.erase(id)


func _dress(id: int) -> void:
	allies[id].label = Party.members[id]["name"]
	allies[id].learn(Build.from_wire(Party.members[id]["build"]))
	var styles: Array = Party.members[id]["styles"]
	for i: int in styles.size():
		if allies[id].styles[i]["id"] != styles[i]:
			allies[id].arm(i, styles[i])
	allies[id].wear(Arena.LOOKS[Party.members[id]["look"] % Arena.LOOKS.size()])


func _hand_over() -> void:
	for dummy: Dummy in _arena.dummies:
		dummy.hand_to(keeps())


func _take_over() -> void:
	term += 1
	keeper = Party.me
	_hand_over()
	Party.send("keep", [term])
	_next_snap = 0.0
	var open: Dictionary[int, Dictionary] = _claims.duplicate()
	_claims.clear()
	for number: int in open:
		_settle(Party.me, number, open[number], _arena.hero)


## Follows `from` if their claim to the enemies is newer than what this game knows. False if it is outdated.
func _follow(from: int, their_term: int) -> bool:
	if their_term < term or their_term == term and keeper != 0 and from > keeper:
		return false
	if their_term > term or from != keeper:
		term = their_term
		keeper = from
		_heard.erase(0)
		_hand_over()
		# The new keeper may never have heard of these. It knows which ones were settled.
		for number: int in _claims:
			_send_claim(number, _claims[number])
	_silent = 0.0
	return true


# --- Every frame, after everybody has moved

func tick(delta: float) -> void:
	if not Party.together():
		return
	_next_move -= delta
	if _next_move <= 0.0:
		_next_move = MOVE_EVERY
		_send_move()
	_help(delta)
	if keeps():
		_next_snap -= delta
		if _next_snap <= 0.0:
			_next_snap = SNAP_EVERY
			_send_snap()
		_watch_for_the_end(delta)
		return
	for number: int in _claims.keys():
		_claims[number]["age"] += delta
		if _claims[number]["age"] > 5.0:
			_claims.erase(number)
	_silent += delta
	var order: Array[int] = Party.members.keys()
	order.erase(keeper)
	order.sort()
	var gone: bool = keeper != 0 and not Party.members.has(keeper)
	# Somebody who has just come does not know the enemies yet and lets the others go first.
	if _silent > (0.0 if gone else SILENCE) + order.find(Party.me) * RANK + (3.0 if term == 0 else 0.0):
		_take_over()


func _send_move() -> void:
	var hero: Fighter = _arena.hero
	var pace: Vector3 = hero.wish.limit_length(1.0) * Fighter.SPEED if hero.state == Fighter.Kind.FREE else Vector3.ZERO
	var way: Vector3 = hero.facing()
	_sent += 1
	Party.send("move", [_sent, PackedFloat32Array([hero.position.x, hero.position.z, way.x, way.z, pace.x, pace.z, hero.health,
		float(not hero.alive()), hero.slot, help])])


func _send_snap() -> void:
	var all: PackedFloat32Array = []
	for foe: Dummy in _arena.dummies:
		var pace: Vector3 = foe.wish.limit_length(1.0) * Fighter.SPEED if foe.state == Fighter.Kind.FREE else Vector3.ZERO
		var way: Vector3 = foe.facing()
		all.append_array([foe.position.x, foe.position.z, way.x, way.z, pace.x, pace.z, foe.health, foe.posture.value, foe.state, foe.life, foe.chill])
	_sent += 1
	Party.send("snap", [term, _sent, _arena.attacks, all])


## A friend who stands close helps this hero up.
func _help(delta: float) -> void:
	if _arena.hero.alive():
		help = 0.0
		return
	var near: bool = allies.values().any(func(ally: Ally) -> bool:
		return ally.alive() and ally.position.distance_to(_arena.hero.position) < HELP_REACH)
	help = maxf(help + (delta if near else -delta) / HELP_TIME, 0.0)
	if help >= 1.0:
		help = 0.0
		_arena.hero.rise(0.5)


func _watch_for_the_end(delta: float) -> void:
	var stands: bool = _arena.hero.alive() or allies.values().any(func(ally: Ally) -> bool: return ally.alive())
	_all_down = 0.0 if stands else _all_down + delta
	if _all_down > RESET_AFTER:
		_all_down = 0.0
		Party.send("reset", [term])
		for foe: Dummy in _arena.dummies:
			foe.rise()
		_start_again()


func _start_again() -> void:
	_arena.hero.position = STARTS[(Party.me - 1) % STARTS.size()]
	_arena.hero.rise()


# --- Saying what happens here

func _on_hero_acted(what: String, id: String, dash: float) -> void:
	var hero: Fighter = _arena.hero
	Party.send("act", [what, id, Fighter.flat(hero.position), Fighter.flat(hero.facing()), hero.slot, dash])


func _on_foe_acted(what: String, id: String, dash: float, foe: int) -> void:
	if what == "move" and keeps() and Party.together():
		var who: Dummy = _arena.dummies[foe]
		Party.send("foe", [term, foe, who.life, id, Fighter.flat(who.position), Fighter.flat(who.facing()), dash])


func set_attacks(on: bool) -> void:
	Party.send("attacks", [on])


## Hears from HitResolver what touched whom in this game: this hero's hits, and blows this hero parried.
func report(hit: Dictionary) -> void:
	if not Party.together():
		return
	var claim: Dictionary = {"age": 0.0, "direction": Fighter.flat(hit["direction"])}
	if hit["attacker"] == _arena.hero:
		claim.merge({"foe": _arena.dummies.find(hit["target"]), "id": hit["id"], "window": hit["window"], "damage": hit["damage"], "power": (hit["power"] as Power).pack()})
	elif hit["result"] == "parry":
		claim.merge({"foe": _arena.dummies.find(hit["attacker"]), "id": "parry:" + _arena.hero.family(), "window": 0, "damage": 0.0, "power": PackedFloat32Array()})
	else:
		return
	_claim += 1
	claim["life"] = _arena.dummies[claim["foe"]].life
	_send_claim(_claim, claim)
	if keeps():
		var broke: bool = hit.get("broke", false)
		_answer(Party.me, _claim, claim["foe"], "break" if broke else str(hit["result"]))
	else:
		_claims[_claim] = claim
		_show_health(claim["foe"])


func _send_claim(number: int, claim: Dictionary) -> void:
	Party.send("hit", [number, claim["foe"], claim["life"], claim["id"], claim["window"], claim["direction"], claim["power"]])


func _answer(from: int, number: int, foe: int, what: String) -> void:
	var who: Dummy = _arena.dummies[foe]
	_settled["%d:%d" % [from, number]] = true
	if what in ["fell", "finish"]:
		_note_death(foe, who.life)
	Party.send("result", [term, from, number, foe, who.life, what, who.health, who.posture.value])


## The keeper decides about a claim. In every other game this only shows it.
func _settle(from: int, number: int, claim: Dictionary, attacker: Fighter) -> void:
	if _settled.has("%d:%d" % [from, number]):
		return
	var foe: Dummy = _arena.dummies[claim["foe"]]
	if foe.life != claim["life"] or not foe.alive():
		if keeps():
			_answer(from, number, claim["foe"], "late")
		return
	var what: String = "hit"
	if str(claim["id"]).begins_with("parry:"):
		if HitResolver.parry(foe, attacker, {}, str(claim["id"]).trim_prefix("parry:")):
			what = "break"
	else:
		var move: Dictionary = StyleData.find_move(claim["id"])
		var last: bool = false
		if move.has("hitWindowsMs"):
			var windows: Array[Dictionary] = FormClock.new(move).windows
			last = claim["window"] == windows.size() - 1
			move = windows[claim["window"]]["move"]
		var way: Vector3 = Vector3(claim["direction"].x, 0, claim["direction"].y).normalized()
		what = HitResolver.settle(attacker, foe, move, way, last, Power.unpack(claim["power"]))["result"]
	if keeps():
		_answer(from, number, claim["foe"], what)


func _show_health(foe: int) -> void:
	var left: float = _health[foe]
	for number: int in _claims:
		if _claims[number]["foe"] == foe and _claims[number]["life"] == _arena.dummies[foe].life:
			left -= _claims[number]["damage"]
	_arena.dummies[foe].health = maxf(left, 1.0 if _health[foe] > 0.0 else 0.0)


func _note_death(foe: int, life: int) -> void:
	deaths["%d:%d" % [foe, life]] = true


# --- Hearing from the others

static func _knows(id: String, window: int) -> bool:
	if id.begins_with("parry:"):
		return window == 0 and StyleData.families().has(id.trim_prefix("parry:"))
	var owner: String = id.get_slice(".", 0)
	if not StyleData.player_styles().has(owner) and not StyleData.inners().has(owner):
		return false
	var move: Dictionary = StyleData.find_move(id)
	return not move.is_empty() and window >= 0 and window < move.get("hitWindowsMs", [0]).size()


func _on_heard(from: int, message: Array) -> void:
	if not allies.has(from):
		return
	var ally: Ally = allies[from]
	match str(message[0]):
		"who":
			_dress(from)
		"move":
			if message[1] > _heard.get(from, 0):
				_heard[from] = message[1]
				var at: PackedFloat32Array = message[2]
				ally.help = clampf(at[9], 0.0, 1.0)
				ally.hear_move(Wire.place(at, 0), Wire.place(at, 2), Wire.place(at, 4), at[6], at[7] > 0.5, int(at[8]))
		"act":
			ally.hear_act(message[1], message[2], _deep(message[3]), _deep(message[4]), message[5], message[6])
		"art":
			Events.art_shown.emit(ally, message[1], _deep(message[2]), _deep(message[3]), clampf(message[4], 0.0, 4.0))
		"hit":
			if message[2] in range(_arena.dummies.size()) and _knows(message[4], message[5]):
				_settle(from, message[1], {"foe": message[2], "life": message[3], "id": message[4], "window": message[5], "direction": message[6], "power": message[7]}, ally)
		"result":
			_hear_result(from, message)
		"foe":
			_hear_foe(from, message)
		"snap":
			_hear_snap(from, message)
		"keep":
			_follow(from, message[1])
		"attacks":
			_arena.show_attacks(message[1])
		"reset":
			if _follow(from, message[1]):
				_start_again()


static func _deep(flat: Vector2) -> Vector3:
	return Vector3(flat.x, 0, flat.y)


func _hear_result(from: int, message: Array) -> void:
	var foe: int = message[4]
	_settled["%d:%d" % [message[2], message[3]]] = true
	if message[2] == Party.me:
		_claims.erase(message[3])
	if not foe in range(_arena.dummies.size()):
		return
	var what: String = message[6]
	if what in ["fell", "finish"]:
		_note_death(foe, message[5])
	if not _follow(from, message[1]):
		return
	var who: Dummy = _arena.dummies[foe]
	if who.life != message[5]:
		return
	_health[foe] = message[7]
	who.posture.value = message[8]
	_show_health(foe)
	if not who.alive():
		return
	match what:
		"break":
			if who.state != Fighter.Kind.BROKEN:
				who.break_open()
				Events.posture_broken.emit(who)
		"fell", "finish":
			who.fall()
			Events.felled.emit(who)


func _hear_foe(from: int, message: Array) -> void:
	if not _follow(from, message[1]) or not message[2] in range(_arena.dummies.size()):
		return
	var who: Dummy = _arena.dummies[message[2]]
	if who.life != message[3] or not who.alive() or not who.style()["moves"].has(message[4]):
		return
	# This game has just hit it. The keeper will hear of that and stop the attack too.
	if _claims.values().any(func(claim: Dictionary) -> bool: return claim["foe"] == message[2] and claim["damage"] > 0.0):
		return
	who.guide.hear(_deep(message[5]), _deep(message[6]), Vector3.ZERO)
	who.start(message[4], _deep(message[6]), clampf(message[7], 0.0, 6.0))


func _hear_snap(from: int, message: Array) -> void:
	var all: PackedFloat32Array = message[4]
	if not _follow(from, message[1]) or message[2] <= _heard.get(0, 0) or all.size() != _arena.dummies.size() * Wire.FOE:
		return
	_heard[0] = message[2]
	_arena.show_attacks(message[3])
	for i: int in _arena.dummies.size():
		var at: int = i * Wire.FOE
		var who: Dummy = _arena.dummies[i]
		var state: FightState.Kind = clampi(int(all[at + 8]), 0, FightState.Kind.HELD) as FightState.Kind
		if all[at + 9] > who.life and who.life > 0 and _heard.has(-1):
			_note_death(i, int(all[at + 9]) - 1)
		if state == FightState.Kind.DOWN:
			_note_death(i, int(all[at + 9]))
		who.hear(Wire.place(all, at), Wire.place(all, at + 2), Wire.place(all, at + 4), state, int(all[at + 9]))
		_health[i] = all[at + 6]
		who.chill = clampf(all[at + 10], 0.0, 9.0)
		who.posture.value = clampf(all[at + 7], 0.0, who.posture.most)
		_show_health(i)
	_heard[-1] = 1  # from now on this game would notice a new life
