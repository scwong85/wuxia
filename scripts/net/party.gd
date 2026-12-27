extends Node
## Friends playing together: who is in the room, and the messages between their games. What they do together is
## looked after by SharedFight. Brought over from Aurora Wood, whose relay server this game shares.

signal began
signal ended(why: String)
signal changed
signal came(id: int)
signal left(id: int)
signal heard(from: int, message: Array)

enum State { ALONE, CONNECTING, TOGETHER }

const PLAYERS: int = 4
const PATIENCE: float = 90.0  ## a sleeping server needs up to a minute to wake

var state: State = State.ALONE
var me: int = 0
var room: String = ""
var members: Dictionary[int, Dictionary] = {}  ## number -> {name, look, direct}
var delays: Dictionary[int, int] = {}  ## number -> ms there and back
var address: String = ""  ## a relay to use instead of the usual one
var look: int = 0  ## this player's character
var about_me: Dictionary = {}  ## what else the friends should know: build and styles
var lag: float = 0.0  ## seconds that every message is held back, for tests
var loss: float = 0.0  ## share of messages that get lost, for tests
var no_direct: bool = false  ## for tests
var wire: Callable = Callable()  ## takes what would be sent, for tests: func(message, target)
var _net: Dictionary = {}
var _link: NetLink = null
var _direct: DirectLinks = null
var _ping: float = 0.0
var _slow: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_net = StyleData.read("res://data/net.json")


func together() -> bool:
	return state == State.TOGETHER


func friends() -> Array[int]:
	var others: Array[int] = members.keys()
	others.erase(me)
	return others


func waited() -> float:
	return _link.waited if _link != null else 0.0


# --- Coming together

func open_room() -> void:
	_call("")


func join(code: String) -> void:
	_call(code.strip_edges())


func _call(code: String) -> void:
	leave()
	state = State.CONNECTING
	_link = NetLink.new()
	_link.patience = PATIENCE
	_link.joined.connect(_on_joined)
	_link.peer_joined.connect(_on_peer_joined)
	_link.peer_left.connect(_on_peer_left)
	_link.received.connect(_on_received)
	_link.closed.connect(func(why: String) -> void:
		leave()
		ended.emit(why))
	add_child(_link)
	var url: String = address if address != "" else str(_net["relay"])
	_link.open(url.replace("https://", "wss://").replace("http://", "ws://"), code)
	changed.emit()


func leave() -> void:
	if _direct != null:
		remove_child(_direct)  # says goodbye
		_direct.queue_free()
		_direct = null
	if _link != null:
		_link.hang_up()
		_link.queue_free()
		_link = null
	var were: bool = state == State.TOGETHER
	state = State.ALONE
	me = 0
	room = ""
	members.clear()
	delays.clear()
	_slow.clear()
	if were:
		ended.emit("")
	changed.emit()


func _on_joined(id: int, code: String, peers: Array, _leader: int) -> void:
	me = id
	room = code
	members = {me: _myself()}
	for peer: Variant in peers:
		if peer is float and int(peer) in range(1, PLAYERS + 1) and int(peer) != me:
			members[int(peer)] = tidy({})
	state = State.TOGETHER
	if DirectLinks.possible():
		_direct = DirectLinks.new()
		_direct.me = me
		_direct.servers = _net["stun"]
		_direct.relay = func(kind: String, parts: Array, target: int) -> void:
			if _link != null:
				_link.send(target, [kind] + parts)
		_direct.received.connect(_on_received)
		_direct.changed.connect(changed.emit)
		add_child(_direct)
	introduce()
	began.emit()
	changed.emit()


func _on_peer_joined(id: int) -> void:
	if not id in range(1, PLAYERS + 1) or id == me:
		return
	members[id] = tidy({})
	introduce(id)
	came.emit(id)
	changed.emit()


func _on_peer_left(id: int) -> void:
	if id == me or not members.has(id):
		return
	members.erase(id)
	delays.erase(id)
	if _direct != null:
		_direct.forget(id)
	left.emit(id)
	changed.emit()


# --- Who is who

func _myself() -> Dictionary:
	return tidy({"name": Settings.kept("name", ""), "look": look, "direct": wants_direct()}, me)


## Tells the others about a new name, look or wish for direct lines.
func introduce(target: int = 0) -> void:
	if together():
		members[me] = _myself()
		send("who", [members[me]], target)
		_choose_lines()
		changed.emit()


## Takes only what fits from what a friend says about themselves.
static func tidy(about: Dictionary, number: int = 0) -> Dictionary:
	var clean: Dictionary = {"name": "", "look": 0, "direct": false}
	if about.get("name") is String:
		# The game's font holds few Chinese characters, and a browser has no other to fall back on.
		for letter: String in about["name"].strip_edges().left(14):
			if PaperTheme.font().has_char(letter.unicode_at(0)):
				clean["name"] += letter
	if clean["name"] == "":
		clean["name"] = Words.say("Player %d") % number if number > 0 else "Friend"
	if about.get("look") is int:
		clean["look"] = clampi(about["look"], 0, 9)
	clean["appearance"] = Appearance.tidy(about.get("appearance"), clean["look"])
	clean["shown"] = Appearance.tidy_shown(about.get("shown"))
	clean["direct"] = about.get("direct") is bool and about["direct"]
	clean["build"] = Build.from_wire(about["build"]).to_wire() if about.get("build") is Dictionary else {}
	clean["styles"] = []
	if about.get("styles") is Array:
		for id: Variant in about["styles"]:
			if id is String and StyleData.player_styles().has(id) and clean["styles"].size() < 2:
				clean["styles"].append(id)
	return clean


## A direct line shows friends each other's internet address, so both have to want it.
func wants_direct() -> bool:
	return not no_direct and DirectLinks.possible() and Settings.kept("direct", true)


func is_direct(id: int) -> bool:
	return _direct != null and _direct.is_open(id)


func _choose_lines() -> void:
	if _direct != null:
		_direct.want(friends().filter(func(id: int) -> bool: return wants_direct() and members[id]["direct"]))


## The address that brings a friend straight into this room.
func invitation() -> String:
	var page: String = str(_net["page"])
	if OS.has_feature("web"):
		page = str(JavaScriptBridge.eval("location.origin + location.pathname"))
	return page + "?" + ("scene=%s&" % Main.scene if Main.scene in ["arena", "trial"] else "") + "room=" + room


# --- Messages

func send(kind: String, parts: Array = [], target: int = 0) -> void:
	if not together() or members.size() < 2:
		return
	var message: Array = [kind] + parts
	if wire.is_valid():
		wire.call(message, target)
		return
	if _link == null:
		return
	var ids: Array[int] = friends()
	if target != 0:
		ids = [target]
	var rest: Array[int] = ids.filter(func(id: int) -> bool: return _direct == null or not _direct.send(id, message, Wire.LOSSY.has(kind)))
	if target == 0 and rest.size() == ids.size():
		_link.send(0, message)
		return
	for id: int in rest:
		_link.send(id, message)


func _process(delta: float) -> void:
	_ping -= delta
	if _ping <= 0.0 and together():
		_ping = 3.0
		_choose_lines()
		send("ping", [Time.get_ticks_msec()])
	var now: int = Time.get_ticks_msec()
	while not _slow.is_empty() and _slow[0]["due"] <= now:
		var late: Dictionary = _slow.pop_front()
		_hear(late["from"], late["message"])


## With `lag` and `loss` set, messages wait here first. A lost one that matters is sent again, so it only comes later,
## and holds up what follows it.
func _on_received(from: int, message: Array) -> void:
	if lag <= 0.0 and loss <= 0.0:
		_hear(from, message)
		return
	var lost: bool = randf() < loss
	if lost and not message.is_empty() and message[0] is String and Wire.LOSSY.has(message[0]):
		return
	var due: int = Time.get_ticks_msec() + roundi(lag * 1000.0) + (roundi(lag * 2000.0) if lost else 0)
	if not _slow.is_empty():
		due = maxi(due, _slow[-1]["due"])
	_slow.append({"due": due, "from": from, "message": message})


func _hear(from: int, message: Array) -> void:
	if not members.has(from) or from == me or not Wire.fits(message):
		return
	match str(message[0]):
		"who":
			members[from] = tidy(message[1], from)
			_choose_lines()
			heard.emit(from, message)
			changed.emit()
		"rtc":
			if _direct != null:
				_direct.hear(from, message[1], message[2], message[3])
		"late":
			if _direct != null and Wire.fits(message[3]) and not message[3][0] in ["rtc", "late"]:
				_direct.hear_late(from, message[1], message[2], message[3])
		"ping":
			send("pong", [message[1]], from)
		"pong":
			delays[from] = clampi(Time.get_ticks_msec() - message[1], 0, 9999)
		_:
			heard.emit(from, message)
