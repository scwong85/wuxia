class_name Encounter
extends RefCounted
## Who comes in a fight, in which waves, and whose turn it is to attack. Every game of a party builds the same enemies
## from the same plan; only the keeper lets them come and think.

const HIGH: float = 1.3  ## metres; blows from the ground reach a little higher
const LEVELS: PackedInt32Array = [0, 1, 3, 7, 12]  ## how much stronger enemies are at each of the five difficulties
const BEAT: float = 3.3
const DRUM: float = 0.75  ## seconds that a drummer begins before the others, so that the drum is heard just before the blow
const TURNS: int = 2  ## how many fodder attack at once against one hero

var foes: Array[Foe] = []
var waves: int = 0
var players: int = 1
var bolder: int = 0  ## so many more than usual strike at once
var tier: int = 1  ## harder dungeons let more strike at once, and sooner
var _breath: float = 0.0
var _beat: float = 1.6  ## seconds until the chorus strikes, see "chorus" in data/enemies.json
var _drummed: bool = false  ## for this beat


## `waves` is a list of {enemy id: how many}. Fodder grows with the party. `spots` are places to stand, nearest first.
static func plan(waves_of: Array, seed_of_it: int, players_now: int, level: int = 0, centre: Vector3 = Vector3.ZERO, spots: PackedVector3Array = []) -> Encounter:
	var made: Encounter = Encounter.new()
	made.players = players_now
	made.waves = waves_of.size()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_of_it
	for number: int in waves_of.size():
		var kinds: PackedStringArray = []
		for kind: String in waves_of[number]:
			var count: int = int(waves_of[number][kind])
			if StyleData.enemies()[kind]["rank"] == "fodder":
				count = roundi(count * (1.0 + 0.5 * (players_now - 1)))
			for i: int in count:
				kinds.append(kind)
		var start: float = rng.randf() * TAU
		var taken: Array[int] = []
		for i: int in kinds.size():
			var foe: Foe = Foe.make(kinds[i], players_now, level)
			foe.wave = number + 1
			var turn: float = start + TAU * i / kinds.size() + rng.randf_range(-0.2, 0.2)
			var far: float = rng.randf_range(5.0, 7.0) if kinds.size() > 1 else 5.0
			foe.home = centre + Vector3(sin(turn), 0, cos(turn)) * far
			if not spots.is_empty():
				foe.home = _spot_for(foe, spots, i + number * 3, taken)
			foe.home = Fighter.land.footing(Fighter.flat(foe.home), foe.home.y)
			foe.position = foe.home
			foe.wait()
			made.foes.append(foe)
			foe.friends = made.foes
	return made


## The next free place. Heights are for archers and for those who can leap down again; anybody else up there is out of
## reach for a hero who does not know 轻功 yet.
static func _spot_for(foe: Foe, spots: PackedVector3Array, from: int, taken: Array[int]) -> Vector3:
	var climbs: bool = foe.about.get("perches", false) or foe.about.get("leaps", false)
	if taken.size() >= spots.size():
		taken.clear()
	for pass_of_it: int in 2:  # the second time a place may be shared
		for i: int in spots.size():
			var at: int = (from + i) % spots.size()
			if (pass_of_it == 1 or not taken.has(at)) and (climbs or spots[at].y <= HIGH):
				taken.append(at)
				return spots[at]
	return spots[from % spots.size()]


## The next wave comes when nobody of the last one is left. Returns the wave that should be here now;
## `waves` + 1 means that all is won.
func watch(delta: float, tide: int) -> int:
	if tide > waves or tide < 0:
		return tide
	if foes.any(func(foe: Foe) -> bool: return foe.wave == tide and foe.alive()):
		_breath = 0.0
		return tide
	_breath += delta
	return tide + 1 if _breath > (0.6 if tide == 0 else 1.1) else tide


func let_in(tide: int) -> void:
	_breath = 0.0
	for foe: Foe in foes:
		if foe.waiting and foe.wave <= tide:
			foe.enter()


## `nearest` finds the hero that an enemy goes for.
func think(delta: float, nearest: Callable) -> void:
	var left: int = TURNS + players - 1 + int(tier >= 2) + int(tier >= 4) + bolder
	var asking: Array[Foe] = []
	for foe: Foe in foes:
		if not foe.alive():
			continue
		if foe.mind.granted or foe.mind.busy():
			left -= foe.mind.cost()
		elif foe.mind.wants_turn() and not foe.hushed:
			asking.append(foe)
	# Whoever has waited longest goes first. Someone important never waits for fodder.
	asking.sort_custom(func(a: Foe, b: Foe) -> bool: return a.mind.rest - a.mind.cost() < b.mind.rest - b.mind.cost())
	for foe: Foe in asking:
		if left >= foe.mind.cost() or foe.rank() == "boss":
			foe.mind.granted = true
			left -= foe.mind.cost()
	for foe: Foe in foes:
		if foe.alive():
			foe.mind.haste = 1.0 - 0.07 * (tier - 1)
			foe.mind.think(delta, nearest.call(foe))
	_sing(delta, nearest)


## Those who speak with one voice strike in one breath, so one dash answers them all. Where one of them "drums", the beat is steady
## and can be heard. Someone important among them strikes in the same beat, in their own way.
func _sing(delta: float, nearest: Callable) -> void:
	var voices: Array[Foe] = foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.about.get("chorus", false))
	_beat -= delta
	var drummers: Array[Foe] = foes.filter(func(foe: Foe) -> bool: return foe.alive() and foe.about.get("drums", false))
	if not drummers.is_empty() and _beat < DRUM and not _drummed:
		_drummed = true
		if drummers[0].state == Fighter.Kind.FREE:
			drummers[0].begin("foe_drum.beat", drummers[0].facing())
	if voices.is_empty() or _beat > 0.0:
		return
	_drummed = false
	var singers: Array[Foe] = voices.filter(func(foe: Foe) -> bool: return foe.rank() == "fodder")
	var attacks: Array = (singers[0] if not singers.is_empty() else voices[0]).about["attacks"]
	var next: Dictionary = attacks[randi() % attacks.size()]
	if drummers.is_empty() and not voices.any(func(foe: Foe) -> bool: return foe.state == Fighter.Kind.FREE and foe.position.distance_to(nearest.call(foe).position) < float(next["reach"][1])):
		return
	_beat = BEAT
	for foe: Foe in voices:
		if foe.state == Fighter.Kind.FREE and not foe.hushed:
			var own: Dictionary = next if foe.rank() == "fodder" else foe.mind.fitting(nearest.call(foe))
			if not own.is_empty():
				foe.mind.join_in(own, nearest.call(foe))
