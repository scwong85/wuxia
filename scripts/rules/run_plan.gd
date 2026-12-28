class_name RunPlan
## A run: a chain of rooms from a seed, two doors after each, a duel boss at the end. Every game of a party works out the
## same rooms from the same seed and the doors taken so far, so only those have to be sent.

const ROOMS: int = 7  ## before the boss
const WILD: float = 0.25  ## how often a wave of a horde is one of the "packs" of animals
const MOST: Dictionary[String, int] = {"archer": 2, "crossbowman": 1, "shieldman": 2, "drummer": 1, "healer": 1}  ## in one wave
const REWARDS: Dictionary[String, String] = {"gear": "器", "epiphany": "顿", "page": "籍", "silver": "财", "insight": "悟", "standing": "名", "rest": "息"}
const HINTS: Dictionary[String, String] = {"gear": "Equipment", "epiphany": "顿悟", "page": "秘籍 page", "silver": "Silver", "insight": "Practice", "standing": "贡献", "rest": "Rest"}
const KINDS: Dictionary[String, String] = {"horde": "Horde", "elite": "Elite", "crossing": "轻功 crossing", "treasure": "Treasure", "rest": "Rest", "boss": "Duel"}


## A generator of its own for each part of a run, so one choice never changes another.
static func dice(run_seed: int, step: int, salt: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, step, salt])
	return rng


## The first room, before any door.
static func first(run_seed: int, dungeon: Dictionary) -> Dictionary:
	return {"kind": "horde", "reward": "epiphany", "room": _room(dice(run_seed, 0, 1), dungeon, "horde", [])}


## The two doors behind a room. `past` holds the rooms taken so far, the present one last. After the last room there is one door, to the boss.
static func doors(run_seed: int, dungeon: Dictionary, past: Array) -> Array[Dictionary]:
	var step: int = past.size()
	if step >= int(dungeon.get("rooms", ROOMS)):
		return [{"kind": "boss", "reward": "gear", "room": dungeon["boss_room"]}]
	var rng: RandomNumberGenerator = dice(run_seed, step, 1)
	var kinds: Array[String] = []
	var bag: Array[String] = _allowed(past, int(dungeon.get("rooms", ROOMS)))
	for i: int in 2:
		var pick: String = bag[rng.randi() % bag.size()]
		kinds.append(pick)
		if bag.any(func(kind: String) -> bool: return kind != pick):
			bag = bag.filter(func(kind: String) -> bool: return kind != pick or kind == "horde" and bag.size() > 2)
	var made: Array[Dictionary] = []
	var used: Array = past.map(func(one: Dictionary) -> String: return one["room"])
	for kind: String in kinds:
		var reward: String = _reward(rng, kind, made)
		var room: String = _room(rng, dungeon, kind, used, past[-1]["room"])
		used.append(room)
		made.append({"kind": kind, "reward": reward, "room": room})
	return made


## What may come next, with repeats as weights.
static func _allowed(past: Array, rooms: int) -> Array[String]:
	var kinds: Array = past.map(func(one: Dictionary) -> String: return one["kind"])
	var step: int = past.size()
	var bag: Array[String] = ["horde", "horde", "horde"]
	if kinds[-1] != "crossing":
		bag.append_array(["crossing", "crossing"])
	if step >= 2 and kinds[-1] != "elite":
		bag.append_array(["elite", "elite"])
	if step >= 2 and kinds.count("treasure") < 1:
		bag.append("treasure")
	if step >= 3 and not kinds.has("rest"):
		bag.append_array(["rest", "rest"])
	# Nobody meets the boss without the chance to rest, or without having fought an elite.
	if step == rooms - 1 and not kinds.has("rest"):
		bag = ["rest", "elite" if kinds[-1] != "elite" else "horde"]
	elif kinds.slice(-2) == ["horde", "horde"]:
		bag = bag.filter(func(kind: String) -> bool: return kind != "horde")
	return bag


static func _reward(rng: RandomNumberGenerator, kind: String, others: Array[Dictionary]) -> String:
	match kind:
		"rest":
			return "rest"
		"elite":
			return ["gear", "page", "epiphany"][rng.randi() % 3]
	var bag: Array[String] = ["gear", "gear", "epiphany", "epiphany", "epiphany", "page", "silver", "insight", "standing"]
	if kind == "treasure":
		bag = ["gear", "page"]
	bag = bag.filter(func(one: String) -> bool: return others.all(func(other: Dictionary) -> bool: return other["reward"] != one))
	return bag[rng.randi() % bag.size()]


static func _room(rng: RandomNumberGenerator, dungeon: Dictionary, kind: String, used: Array, last: String = "") -> String:
	var all: Array = dungeon["rooms_of"][kind]
	var fresh: Array = all.filter(func(id: String) -> bool: return not used.has(id))
	if fresh.is_empty():
		# A room comes again only when every other one was used; never twice in a row.
		fresh = all.filter(func(id: String) -> bool: return id != last)
	return (fresh if not fresh.is_empty() else all)[rng.randi() % (fresh if not fresh.is_empty() else all).size()]


## Who waits in a room: a list of waves for Encounter.
static func waves(run_seed: int, step: int, dungeon: Dictionary, kind: String, tier: int) -> Array:
	var rng: RandomNumberGenerator = dice(run_seed, step, 2)
	var small: Array = dungeon["fodder"]
	match kind:
		"horde":
			var made: Array = []
			for i: int in (2 if step < 3 else 3):
				if dungeon.has("packs") and rng.randf() < WILD:
					made.append((dungeon["packs"][rng.randi() % dungeon["packs"].size()] as Dictionary).duplicate())
				else:
					made.append(_pack(rng, small, 4 + mini(step / 2, 2)))
			if tier >= 2 and step >= 3:
				made[-1] = _pack(rng, small, 2)
				made[-1][dungeon["elites"][rng.randi() % dungeon["elites"].size()]] = 1
			return made
		"elite":
			var elite: String = dungeon["elites"][rng.randi() % dungeon["elites"].size()]
			if dungeon.get("lone", []).has(elite):  # a great animal hunts by itself; what lives near it comes first
				return [(dungeon["packs"][rng.randi() % dungeon["packs"].size()] as Dictionary).duplicate(), {elite: 1 if tier < 4 else 2}]
			var last: Dictionary = _pack(rng, small, 1 + tier / 2)
			last[elite] = 1
			if tier >= 4:
				last[dungeon["elites"][rng.randi() % dungeon["elites"].size()]] = 1
			return [_pack(rng, small, 3), last]
		"crossing":
			return [_pack(rng, dungeon.get("guards", small), 2 + tier / 2)]
		"boss":
			return [{dungeon["boss"]: 1}]
	return []


static func _pack(rng: RandomNumberGenerator, from: Array, count: int) -> Dictionary:
	var made: Dictionary = {}
	for i: int in count:
		var kind: String = from[rng.randi() % from.size()]
		if made.get(kind, 0) >= MOST.get(kind, count):
			kind = from[0]
		made[kind] = made.get(kind, 0) + 1
	return made
