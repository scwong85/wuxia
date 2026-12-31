class_name JumpingLead
extends SetPiece
## The fight at the Three Star Inn. All of them speak with one voice, and one begins. When that one falls, another begins.
## Aunt Jiu hears who it is and throws a chopstick, and the golden mark of LeadMark stands over that one. Whoever is not struck
## down soon passes it on, and then it does not count. The others feel little; when the right one falls, all of them reel.
##   "times": how many have to be struck down   "who": the one who marks them   "holds": seconds until it passes on by itself

const MARKED_AFTER: float = 1.0  ## seconds until she knows
const PAUSE: float = 0.9  ## nobody begins for so long
const FLIES: float = 0.22  ## seconds that a chopstick is in the air
const SHOWN: float = 5.0  ## the first time, nobody strikes for so long after the mark is there
const DULL: float = 0.15  ## what the others feel of a blow while somebody leads
const HIDES: Array = [5.5, 7.5]  ## metres that whoever leads keeps away
const REELS_MS: float = 2200.0
const HEART: float = 0.08  ## the share of the health that it gives the hero back when the right one is down
const SEATS: int = 32  ## more than there are in any band

var over: bool = false
var count: int = 0  ## how many have been struck down while they led
var lead: int = -1  ## the place of the present one among them
var held: float = 0.0
var _first: bool = true  ## nobody has led before in this fight
var _quiet: float = 0.0  ## seconds without one
var _stick: MeshInstance3D = null
var _flown: float = 0.0
var _gold: LeadMark = null


func tick(delta: float) -> void:
	if over:
		return
	var all: Band = band()
	if not fights():
		if count > 0 or lead >= 0 or _tide > 0:
			_begin_anew()
		return
	if _game.tide != _tide:
		_follow(_game.tide)
	held += delta
	for foe: Foe in all.foes:
		foe.sung = true
		foe.dull = DULL if lead >= 0 and foe != leader() else 1.0
		foe.hushed = count == 0 and _first and (lead < 0 or held < MARKED_AFTER + SHOWN)
	if fallen() > 0:
		_say("plain", _about.get("who", ""), trick())
	_mark(delta)
	if _game.shared.keeps():
		_keep(all, delta)


func busy() -> bool:
	return lead >= 0 or count > 0


func times() -> int:
	return int(_about["times"])


## The later ones are quicker to pass it on.
func _holds() -> float:
	return float(_about["holds"]) - count


func status() -> String:
	if not busy():
		return ""
	var done: String = Words.say("Struck down while they led: %d of %d") % [count, times()]
	if lead < 0:
		return done
	return "%s   ·   %s" % [done, Words.say("It jumps on in %d") % maxi(ceili(_holds() - held), 0) if held > MARKED_AFTER else Words.say("Who begins?")]


func signs() -> Array[Dictionary]:
	var foe: Foe = leader()
	if foe == null or held < MARKED_AFTER + FLIES or not foe.alive():
		return []
	return [LeadMark.sign_over(foe.position + Vector3(0, 2.7, 0))]


func trick() -> String:
	return "Strike only the one under the gold. The others don't count, and they get up again."


func leader() -> Foe:
	return _member(lead)


func _member(i: int) -> Foe:
	for foe: Foe in band().foes:
		if foe.number == band().first + i:
			return foe
	return null


# --- What the keeper decides

func _keep(all: Band, delta: float) -> void:
	var foe: Foe = leader()
	if foe != null and foe.alive() and held < _holds():
		return
	if foe != null:
		if foe.alive():
			_pass_on(all, count)
		elif count + 1 >= times():
			_go_to(_code(times(), -1))
		else:
			_go_to(_code(count + 1, -1))
			_quiet = 0.0
		return
	_quiet += delta
	if _quiet > (PAUSE if count > 0 else 0.0):
		_pass_on(all, count)


## To somebody who stands, not the same one again, and rather not right beside the hero.
func _pass_on(all: Band, now_count: int) -> void:
	var may: Array[Foe] = all.foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.about.get("chorus", false) and foe.rank() == "fodder")
	if may.is_empty():
		return
	may.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_to(_game.hero.position) < b.position.distance_to(_game.hero.position))
	var pick: Foe = may[randi_range(mini(may.size() / 3, may.size() - 1), may.size() - 1)]
	_quiet = 0.0
	_go_to(_code(now_count, pick.number - all.first))


static func _code(now_count: int, who: int) -> int:
	return 1 + now_count * SEATS + who + 1


static func _come_out(foe: Foe) -> void:
	if foe.about.get("keep") == HIDES:
		foe.about["keep"] = StyleData.enemies()[foe.about["id"]]["keep"]


## The right one is down: for a moment nobody knows what to do, and that gives heart.
func _reel() -> void:
	_game.hero.heal(_game.hero.most_health * HEART)
	_game.impact.sound.play("parry", 2.0)
	_game.camera.kick(Vector3.DOWN, 0.8)
	for foe: Foe in band().foes:
		if foe.alive() and foe.mine and foe.state != Fighter.Kind.BROKEN:
			foe.reel(REELS_MS)


## The last one is down, and with it the voice.
func _wake(all: Band) -> void:
	_take_the_stick()
	over = true
	lead = -1
	for foe: Foe in all.foes:
		foe.sung = false
		foe.dull = 1.0
		foe.hushed = false
	for foe: Foe in all.foes:
		if foe.alive():
			foe.fall()
			foe.play("broken", 0.2)
	_game._on_band_beaten(all)


# --- What everybody works out

func _follow(tide: int) -> void:
	super(tide)
	if tide <= 0:
		_begin_anew()
		return
	var before: int = lead
	var felled: bool = (tide - 1) / SEATS > count
	count = (tide - 1) / SEATS
	lead = (tide - 1) % SEATS - 1
	held = 0.0
	_take_the_stick()
	var old: Foe = _member(before)
	if old != null:
		old.lead_on(false, felled)
		_come_out(old)
		_first = false
	if felled:
		_reel()
	if count >= times():
		_wake(band())
		return
	var next: Foe = leader()
	if next != null:
		next.lead_on(true)
		next.about["keep"] = HIDES  # behind the others; whoever only strikes what is near takes twice as long
	_tell(felled, before >= 0 and not felled)


func _tell(felled: bool, slipped: bool) -> void:
	var who: String = _about.get("who", "")
	if felled:
		_game.hud.announce("It jumps", "One of the others has it now. Look for the gold.")
		_say("down%d" % count, who, _lines(["Down! And there it goes. Next!", "That's two. He's under the table, leave him be.", "Three. My sticks are getting short.", "Four. I've got two left, so hold still, all of you.", "One more. Quick, before it finds a good one."], count - 1))
	elif slipped:
		_say("late", who, "Too slow. It's gone to somebody else.")


static func _lines(from: Array, i: int) -> String:
	return from[clampi(i, 0, from.size() - 1)]


func _begin_anew() -> void:
	_take_the_stick()
	count = 0
	lead = -1
	held = 0.0
	_quiet = 0.0
	_tide = 0
	for foe: Foe in band().foes:
		foe.lead_on(false)
		_come_out(foe)
		foe.sung = false
		foe.dull = 1.0
		foe.hushed = false
	if band().here:
		band().restore()
	if _game.shared.keeps() and _game.tide != 0:
		_game.set_tide(0)


# --- The mark

func _mark(delta: float) -> void:
	var foe: Foe = leader()
	if foe == null or held < MARKED_AFTER:
		return
	_point_at(foe, delta)
	if _gold == null and held >= MARKED_AFTER + FLIES:
		_gold = LeadMark.over(_game, foe)


## The chopstick.
func _point_at(foe: Foe, delta: float) -> void:
	if _stick == null:
		_stick = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.08, 0.95, 0.08)
		_stick.mesh = box
		var red: StandardMaterial3D = StandardMaterial3D.new()
		red.albedo_color = Color("#b3261e")
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stick.material_override = red
		_game.add_child(_stick)
		_flown = 0.0
		_say("first", _about.get("who", ""), "There! The one with my chopstick in the hat!")
	_flown += delta
	var from: Follower = companion(_about.get("who", ""))
	var there: Vector3 = foe.position + Vector3(0, foe.crown * foe.scale.y + 0.12, 0)
	var start: Vector3 = from.position + Vector3(0, 1.4, 0) if from != null else there + Vector3(0, 5, 0)
	var share: float = minf(_flown / FLIES, 1.0)
	_stick.position = start.lerp(there, share)
	_stick.rotation = Vector3(0, 0, 0.45) if share >= 1.0 else Vector3(1.3, atan2(there.x - start.x, there.z - start.z), 0)
	if _flown >= FLIES and _flown - delta < FLIES:
		_game.impact.sound.play("contact_iron")
		foe.show_art("perfect", foe.position, foe.facing(), 0.9)


func _take_the_stick() -> void:
	if _stick != null:
		_stick.queue_free()
		_stick = null
	if _gold != null:
		_gold.away()
		_gold = null


func leave() -> void:
	_take_the_stick()
