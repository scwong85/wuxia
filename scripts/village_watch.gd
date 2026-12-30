class_name VillageWatch
extends SetPiece
## The street of the Eastern Hamlet. The people sit there and do not lift a hand, and wolves come in from both ends.
## Elder Shi holds one end, and the other is the hero's. Whoever is bitten too often is out of it, but nobody dies; how many are
## left at the end is counted. The bands of the piece come one after the other, by their "wave".
##   "who": the one who holds the other end   "post": where   "sitters": [[x, z, turn, look, size], ...]   "ends": effects, see Story
##   "all", "most": flags for how many were saved

const LIFE: float = 58.0  ## of each of them, about five bites
const REST: float = 2.2  ## seconds between two waves
const LONG: float = 34.0  ## then the next one comes whatever is left of the last
const HEEDS: float = 3.4  ## a wolf goes for a hero who is this near
const KEPT_BY: float = 6.5  ## and for Elder Shi when he is
const DONE: int = 15
const WAVES: int = 16  ## in the tide, the people who are out of it come after that

var wave: int = 0
var sitters: Array[Follower] = []
var _since: float = 0.0
var _calm: float = 0.0
var _out: int = 0  ## one bit for each who is out of it
var _come: Dictionary[int, bool] = {}
var _over: bool = false


func on() -> bool:
	return not _over and Story.all_hold(_about.get("if", []), _game.record)


func busy() -> bool:
	return wave > 0 and not _over


func last() -> int:
	var most: int = 0
	for i: int in bands():
		most = maxi(most, int(band(i).about["wave"]))
	return most


func unhurt() -> int:
	var count: int = 0
	for i: int in _about["sitters"].size():
		count += int(_out & (1 << i) == 0)
	return count


func status() -> String:
	return Words.say("Wave %d of %d   ·   %d of %d unhurt") % [mini(wave, last()), last(), unhurt(), sitters.size()] if busy() else ""


func signs() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	if busy():
		for one: Follower in sitters:
			if one.alive() and one.health < one.most_health:
				made.append({"at": one.position + Vector3(0, 2.2, 0), "seal": "救", "ink": PaperTheme.SEAL, "text": "%d%%" % roundi(one.health / one.most_health * 100.0), "always": true})
	return made


func tick(delta: float) -> void:
	_hold_back()
	if not on():
		return
	if sitters.is_empty():
		_sit_down()
	if _game.tide != _tide:
		_follow(_game.tide)
	var shi: Follower = companion(_about["who"])
	if shi != null:
		shi.post = Fighter.land.footing(Terrain.pair(_about["post"]), 0.6)
		shi.guards = maxf(shi.guards, 0.5)
	_since += delta
	_sit(delta)
	if _game.shared.keeps():
		_keep(delta)


## Nobody comes before their turn.
func _hold_back() -> void:
	for i: int in bands():
		var it: Band = band(i)
		if it.here or it.paid:
			continue
		var due: bool = on() and int(it.about["wave"]) <= wave
		if due and not _come.has(i):
			_come[i] = true
			it.gone = false
		elif not due:
			it.gone = true


func _keep(delta: float) -> void:
	var out: int = _out
	for i: int in sitters.size():
		if not sitters[i].alive():
			out |= 1 << i
	if wave == 0:
		_go_to(_code(1, out))
		return
	if out != _out:
		_go_to(_code(wave, out))
	var left: bool = false
	for i: int in bands():
		left = left or int(band(i).about["wave"]) <= wave and not band(i).paid and not band(i).gone and (not band(i).here or band(i).up())
	_calm = 0.0 if left else _calm + delta
	if _calm > REST or _since > LONG and wave < last():
		_go_to(_code(DONE if wave == last() else wave + 1, _out))


static func _code(which: int, out: int) -> int:
	return which + WAVES * out


func _follow(tide: int) -> void:
	super(tide)
	var next: int = tide % WAVES
	_out = tide / WAVES
	for i: int in sitters.size():
		if _out & (1 << i) != 0 and sitters[i].alive():
			sitters[i].fall()
	if next == wave:
		return
	wave = next
	_since = 0.0
	_calm = 0.0
	if wave == DONE:
		_end()
	elif wave > 0:
		_game.hud.announce(Words.say("Wave %d of %d") % [wave, last()], ["They come in from the west. Let none of them get to the people.", "More of them, and from both ends.", "They've found the gap between the houses, too.", "The big one."][clampi(wave - 1, 0, 3)] if wave < last() else "The big one.")
		_game.impact.sound.play("body_heavy", 0.0, 0.6)
		_say("wave%d" % wave, _about["who"], ["I've got this end! You take the other!", "Shoo! Go on! There's nothing here for you!", "Between the houses! On your side!", "Good heavens. That one's had breakfast."][clampi(wave - 1, 0, 3)])


func _end() -> void:
	_over = true
	var shi: Follower = companion(_about["who"])
	if shi != null:
		shi.post = Vector3.INF
	var effects: Array = _about["ends"].duplicate()
	if unhurt() == sitters.size():
		effects.push_front("flag:" + str(_about["all"]))
	if unhurt() * 3 >= sitters.size() * 2:
		effects.push_front("flag:" + str(_about["most"]))
	leave()
	_game._after_talk(_game.record.story.act(effects, _game.record))


# --- The people

func _sit_down() -> void:
	for one: Array in _about["sitters"]:
		var who: Follower = Follower.new("villager", LIFE)
		_game.add_child(who)
		who.dress_up(Appearance.stranger(int(one[3])), {})
		who.scale = Vector3.ONE * float(one[4] if one.size() > 4 else 1.0)
		who.kneels = Fighter.land.footing(Terrain.pair(one), 0.6)
		who.position = who.kneels
		who.rotation.y = deg_to_rad(float(one[2]))
		sitters.append(who)
		_game.everyone.append(who)


func _sit(delta: float) -> void:
	for one: Follower in sitters:
		one.posture.value = 0.0
		one.push = Vector3.ZERO
		if one.alive():
			one.position = one.kneels
			if not _game.shared.keeps():
				one.health = one.most_health
		one.advance(delta, _game.now, _game.camera.basis.z)
	for i: int in (bands() if not sitters.is_empty() else 0):
		for foe: Foe in band(i).foes:
			if not foe.foes.has(sitters[0]):
				foe.foes.append_array(sitters)


## A wolf takes whoever does not fight back.
func wanted(foe: Foe) -> Fighter:
	if not busy() or not foe.about.get("wolf", false):
		return null
	var shi: Follower = companion(_about["who"])
	if shi != null and shi.position.distance_to(foe.position) < KEPT_BY:
		return shi
	for one: Fighter in _heroes():
		if one.position.distance_to(foe.position) < (HEEDS if foe.health >= foe.most_health else HEEDS * 2.2):
			return null
	var found: Follower = null
	for one: Follower in sitters:
		if one.alive() and (found == null or one.position.distance_to(foe.position) < found.position.distance_to(foe.position)):
			found = one
	return found


func in_the_way() -> Array[Fighter]:
	var made: Array[Fighter] = []
	made.append_array(sitters)
	return made


func leave() -> void:
	for one: Follower in sitters:
		_game.everyone.erase(one)
		one.queue_free()
	for i: int in (bands() if not sitters.is_empty() else 0):
		for foe: Foe in band(i).foes:
			for one: Follower in sitters:
				foe.foes.erase(one)
	sitters.clear()
