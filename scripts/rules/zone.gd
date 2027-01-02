class_name Zone
## A stretch of land that is large enough to get lost in, from data/zones.json. Its borders, roads, ridges and landmarks are laid
## by hand and never change; everything else is filled in by rule from a seed: rocks, wrecks, groups of enemies, and at some
## of the open spots one of the "pieces" (a robbers' camp, a shrine, somebody in need). Every game of a party makes the same from the
## same seed. What comes out is a layout like those in data/places, with these besides:
##   "gorges": rifts in the land, which are also swift "water"     "crossings": where old stalks can be laid across, see Stalks
##   "paint": what the ground is, for ZonePaint          "bands": the enemies, as in an area of data/world.json
##   "spots": [{piece, at, act: {kind, at, ...}, bands: [index]}]     "marks": places to wake up at and to travel between
## A spot with "opens" has something that is only there once its bands are beaten, such as a bridge.
## A plan names it "zone/<id>/<seed>".

const PREFIX: String = "zone/"
const TRIES: int = 26
const OLD_FROM_RIM: float = 1.4  ## metres of the old stalks from the edge of a gorge

var _about: Dictionary
var _people: Array[Vector2] = []  ## where somebody stands or arrives: no group by chance comes near enough to notice them
var _made: Dictionary
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _taken: Array[Vector3] = []  ## x, z and radius of what stands there
var _foes: int = 0
var _ground: Array[Dictionary] = []  ## with an abyss around it: what there is to stand on


static func about(id: String) -> Dictionary:
	return StyleData.zones()["zones"].get(id, {})


static func piece(id: String) -> Dictionary:
	return StyleData.zones()["pieces"][id]


static func blessing(id: String) -> Dictionary:
	return StyleData.zones()["blessings"].get(id, {})


static func trait_of(id: String) -> Dictionary:
	return StyleData.zones()["traits"].get(id, {})


static func place_name(id: String, zone_seed: int) -> String:
	return "%s%s/%d" % [PREFIX, id, zone_seed]


## The layout for a name as place_name() gives it.
static func from_name(place: String) -> Dictionary:
	return Zone.new().make(place.get_slice("/", 1), int(place.get_slice("/", 2)))


func make(id: String, zone_seed: int) -> Dictionary:
	_about = about(id)
	_find_people(id)
	_rng.seed = hash([id, zone_seed])
	_made = {"half": _about["half"], "start": _about["start"], "solids": _about.get("solids", []).duplicate(), "water": _about.get("water", []).duplicate(),
		"props": _about.get("props", []).duplicate(), "plants": _about.get("plants", []).duplicate(), "paint": [], "bands": [], "spots": [], "marks": _about["marks"], "green": _about.get("green", false)}
	if _about.has("aloft"):
		_made["aloft"] = _about["aloft"]
	if _about.get("abyss", false):
		_made["abyss"] = true
		_made["floors"] = _about["floors"]
		for one: Dictionary in _made["floors"]:
			_ground.append(Terrain._shape(one))
	if _about.has("gorges"):
		_open_gorges()
	for one: Dictionary in _made["solids"]:
		if not one["kind"] in ["level", "stakes"]:  # the land itself, and what runs all around a part of it
			_take(one["at"], maxf(one["size"][0], one["size"][1]) * 0.5)
	for one: Dictionary in _about["ridges"]:
		_ridge(one)
	for one: Dictionary in _about["roads"]:
		_made["paint"].append({"what": "path", "points": one["points"], "wide": one["wide"]})
	for one: Dictionary in _about.get("paint", []):
		_made["paint"].append(one)
	for one: Dictionary in _about.get("fixed", []):
		_put_piece(one["piece"], Terrain.pair(one["at"]), false)
	var open: Array = _about["open"].duplicate()
	_shuffle(open)
	var pool: Array = _about["pool"].duplicate()
	_shuffle(pool)
	pool = _about.get("always", []) + pool  # what this land is never without
	for i: int in int(_about["filled"]):
		_put_piece(pool[i], Terrain.pair(open[i]), _rng.randf() < 0.5)
	for mark: Dictionary in _made["marks"]:
		_take(mark["at"], 5.0)
	_leave_room_for_people(id)
	_scatter()
	_hide_the_stone()
	_groups()
	_fill()
	if _about.has("reeds"):
		_grow_reeds(_about["reeds"])
	if _about.has("canes"):
		_grow_reeds(_about["canes"].merged({"apart": Terrain.CANE}), "Cane")
	return _made


## No rock where somebody stands, nor in a way out.
func _leave_room_for_people(id: String) -> void:
	for area: String in StyleData.world()["areas"]:
		if StyleData.world()["areas"][area].get("zone", "") != id:
			continue
		for way: Dictionary in StyleData.world()["areas"][area].get("exits", []):
			_take(way["at"], 3.0)
		for one: Dictionary in StyleData.world()["people"].values():
			if one["area"] == area:
				_take(one["at"], 2.0)


func _take(at: Array, radius: float) -> void:
	_taken.append(Vector3(at[0], at[1], radius))


## Metres from here to the nearest thing that stands somewhere already.
func _room(at: Vector2) -> float:
	var least: float = INF
	if not _ground.is_empty() and not _ground.any(func(one: Dictionary) -> bool: return Terrain.covers(one, at, -1.6)):
		return -1.0
	for one: Vector3 in _taken:
		least = minf(least, Vector2(one.x, one.y).distance_to(at) - one.z)
	for water: Dictionary in _about.get("water", []):
		if water.get("swift", false):
			var off: Vector2 = (at - Terrain.pair(water["at"])).abs() - Terrain.pair(water["size"]) * 0.5
			least = minf(least, off.max(Vector2.ZERO).length() - 1.5 if maxf(off.x, off.y) > 0.0 else -1.0)
	for bed: Dictionary in _about.get("sluices", {}).get("channels", []):  # now dry and now not, so nothing stands there
		for i: int in bed["points"].size() - 1:
			var there: Vector2 = Geometry2D.get_closest_point_to_segment(at, Terrain.pair(bed["points"][i]), Terrain.pair(bed["points"][i + 1]))
			least = minf(least, there.distance_to(at) - float(_about["sluices"]["wide"]) * 0.5 - 1.5)
	for one: Dictionary in _about.get("gorges", []):
		least = minf(least, _from_line(at, one["points"]) - float(one["wide"]) * 0.5 - 2.5)
	if _about.has("winds"):  # not on the edge of a ledge, nor under the rock behind it
		for one: Dictionary in _about["solids"]:
			if one["kind"] == "level":
				var out: Vector2 = (at - Terrain.pair(one["at"])).abs() - Terrain.pair(one["size"]) * 0.5
				least = minf(least, maxf(out.x, out.y) - 1.6 if maxf(out.x, out.y) > 0.0 else -maxf(out.x, out.y) - 2.2)
		for one: Dictionary in _about["winds"]:
			least = minf(least, minf(Terrain.pair(one["at"]).distance_to(at), Terrain.pair(one["to"]).distance_to(at)) - 2.0)
	return least


func _from_road(at: Vector2) -> float:
	var least: float = INF
	for road: Dictionary in _about["roads"]:
		least = minf(least, _from_line(at, road["points"]) - float(road["wide"]) * 0.5)
	return least


static func _from_line(at: Vector2, points: Array) -> float:
	var least: float = INF
	for i: int in points.size() - 1:
		least = minf(least, Geometry2D.get_closest_point_to_segment(at, Terrain.pair(points[i]), Terrain.pair(points[i + 1])).distance_to(at))
	return least


## {points, wide}: a rift that no leap crosses. At each of the "crossings" [{gorge, at}] three old stalks stand on either side, long enough to reach over.
func _open_gorges() -> void:
	_made["gorges"] = _about["gorges"]
	for one: Dictionary in _about["gorges"]:
		var points: Array = one["points"]
		for i: int in points.size() - 1:
			var from: Vector2 = Terrain.pair(points[i])
			var to: Vector2 = Terrain.pair(points[i + 1])
			var at: Vector2 = (from + to) * 0.5
			_made["water"].append({"at": [at.x, at.y], "size": [from.distance_to(to), one["wide"]], "turn": -rad_to_deg((to - from).angle()), "swift": true, "gorge": true})
			if i > 0:
				_made["water"].append({"at": points[i], "size": [one["wide"], one["wide"]], "round": true, "swift": true, "gorge": true})
	_made["crossings"] = []
	for one: Dictionary in _about.get("crossings", []):
		var gorge: Dictionary = _about["gorges"][int(one["gorge"])]
		var near: Vector2 = Vector2.INF
		var along: Vector2 = Vector2.RIGHT
		for i: int in gorge["points"].size() - 1:
			var from: Vector2 = Terrain.pair(gorge["points"][i])
			var to: Vector2 = Terrain.pair(gorge["points"][i + 1])
			var there: Vector2 = Geometry2D.get_closest_point_to_segment(Terrain.pair(one["at"]), from, to)
			if there.distance_to(Terrain.pair(one["at"])) < near.distance_to(Terrain.pair(one["at"])):
				near = there
				along = (to - from).normalized()
		var made: Dictionary = {"at": near, "along": along, "wide": float(gorge["wide"]), "stalks": []}
		for side: float in [-1.0, 1.0]:
			var out: Vector2 = along.orthogonal() * side
			for i: int in 3:
				var foot: Vector2 = near + out * (float(gorge["wide"]) * 0.5 + OLD_FROM_RIM) + along * (i - 1) * 3.2
				made["stalks"].append({"at": foot, "over": -out})
				_made["props"].append({"kind": "OldCane", "at": [foot.x, foot.y], "turn": rad_to_deg(atan2(-out.x, -out.y))})
			var clear: Vector2 = near + out * (float(gorge["wide"]) * 0.5 + 3.5)
			_take([clear.x, clear.y], 6.0)
		_made["crossings"].append(made)


func _anywhere(edge: float) -> Vector2:
	var half: Vector2 = Terrain.pair(_about["half"]) - Vector2(edge, edge)
	return Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y))


## Array.shuffle() would not follow the seed.
func _shuffle(list: Array) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept


## {points, wide, high}: rocks shoulder to shoulder along a line, so nobody walks through.
func _ridge(one: Dictionary) -> void:
	var wide: float = one["wide"]
	var points: Array = one["points"]
	for i: int in points.size() - 1:
		var from: Vector2 = Terrain.pair(points[i])
		var to: Vector2 = Terrain.pair(points[i + 1])
		var parts: int = maxi(ceili(from.distance_to(to) / (wide * 0.62)), 1)
		for j: int in parts + int(i == points.size() - 2):
			var at: Vector2 = from.lerp(to, float(j) / parts) + Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.4, 0.4))
			var size: float = wide * _rng.randf_range(0.86, 1.12)
			_rock(at, size, float(one["high"]) * _rng.randf_range(0.75, 1.2), one.get("bank", false))


func _rock(at: Vector2, size: float, top: float, bank: bool = false) -> void:
	_made["solids"].append({"kind": "rock", "at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(size, 0.01), snappedf(size, 0.01)], "top": snappedf(top, 0.01), "round": true})
	if bank:
		_made["solids"][-1]["bank"] = true
	_take([at.x, at.y], size * 0.5)


## Small finds all over the land: each goes to that one of several places which is furthest from every other thing to find.
func _scatter() -> void:
	var spots: PackedVector2Array = []
	for one: Dictionary in _made["spots"]:
		spots.append(Terrain.pair(one["at"]))
	var blessing: int = _rng.randi() % 97
	for rule: Dictionary in _about.get("scatter", []):
		var reach: float = float(piece(rule["piece"])["reach"])
		var fights: bool = piece(rule["piece"]).has("bands")
		var sees: float = 0.0
		for one: Dictionary in piece(rule["piece"]).get("bands", []):
			sees = maxf(sees, Terrain.pair(one["at"]).length() + _notices(one))
		for i: int in int(rule["count"]):
			var best: Vector2 = Vector2.INF
			var far: float = 12.0
			for j: int in TRIES * 2:
				var at: Vector2 = _anywhere(12.0)
				var gap: float = INF
				for other: Vector2 in spots:
					gap = minf(gap, other.distance_to(at))
				if gap > far and _room(at) > reach and _from_road(at) > float(rule["road"]) and at.distance_to(Terrain.pair(_about["start"])) > 22.0 and not (fights and (_is_quiet(at) or _disturbs(at, sees))) and not _is_neat(at):
					best = at
					far = gap
			if best == Vector2.INF:
				continue
			spots.append(best)
			_put_piece(rule["piece"], best.snapped(Vector2(0.01, 0.01)), _rng.randf() < 0.5)
			var spot: Dictionary = _made["spots"][-1]
			spot["small"] = true
			if spot["act"].has("any"):
				spot["act"]["blessing"] = spot["act"]["any"][blessing % spot["act"]["any"].size()]
				blessing += 1


## The "stone" of a zone lies in that chest on a rock which is furthest from where one comes in.
func _hide_the_stone() -> void:
	var best: Dictionary = {}
	var far: float = 0.0
	for one: Dictionary in _made["spots"]:
		var gap: float = Terrain.pair(one["at"]).distance_to(Terrain.pair(_about["start"]))
		if one["piece"] == "high" and gap > far:
			best = one
			far = gap
	if _about.has("stone") and not best.is_empty():
		best["act"] = best["act"].duplicate()
		best["act"]["gives"] = best["act"]["gives"] + ["stone:" + str(_about["stone"])]


## Sets a piece down, or its mirror image.
func _put_piece(id: String, at: Vector2, mirrored: bool) -> void:
	var it: Dictionary = piece(id)
	var side: float = -1.0 if mirrored else 1.0
	for kind: String in ["solids", "props", "plants", "paint"]:
		for one: Dictionary in it.get(kind, []):
			_made[kind].append(_moved(one, at, side))
	var spot: Dictionary = {"piece": id, "at": [at.x, at.y], "act": _moved(it["act"], at, side) if it.has("act") else {}, "bands": [], "side": side}
	if it.has("opens"):
		spot["opens"] = _moved(it["opens"], at, side)
	for kind: String in ["ice", "play"]:  # a fight with rules of its own, see FerryFight and SetPiece
		if it.has(kind):
			spot[kind] = it[kind]
	for one: Dictionary in it.get("bands", []):
		spot["bands"].append(_made["bands"].size())
		_band(_moved(one, at, side))
	_made["spots"].append(spot)
	_take([at.x, at.y], float(it["reach"]))


static func _moved(one: Dictionary, at: Vector2, side: float) -> Dictionary:
	var made: Dictionary = one.duplicate(true)
	made["at"] = [snappedf(float(one["at"][0]) * side + at.x, 0.01), snappedf(float(one["at"][1]) + at.y, 0.01)]
	if one.has("turn"):
		made["turn"] = float(one["turn"]) * side
	return made


## The land is harder the further one goes from its start.
func _tier(at: Vector2) -> int:
	return int(_about.get("tier", 1)) + int(at.distance_to(Terrain.pair(_about["start"])) > float(_about["harder"]))


func _band(one: Dictionary) -> void:
	if not one.has("tier"):
		one["tier"] = _tier(Terrain.pair(one["at"]))
	for kind: String in one["foes"]:
		_foes += int(one["foes"][kind]) * int(not World.is_extra(one))
	if _about.has("sterner") and not one.has("sterner"):  # as many levels stronger, see Foe; from 4 on one more of them strikes at once
		one["sterner"] = int(_about["sterner"])
	_made["bands"].append(one)


## How far from its place a group may notice somebody.
func _notices(band: Dictionary) -> float:
	return float(band.get("roam", 3.0)) + float(band.get("sight", Band.SIGHT)) + 0.5


func _disturbs(at: Vector2, reach: float) -> bool:
	return _people.any(func(who: Vector2) -> bool: return who.distance_to(at) < reach)


func _find_people(id: String) -> void:
	var world: Dictionary = StyleData.world()
	for area: String in world["areas"]:
		if world["areas"][area].get("zone", "") != id:
			continue
		for one: Dictionary in world["areas"][area]["exits"]:
			var at: Vector2 = Terrain.pair(one["at"])
			_people.append(at - at.normalized() * 3.2)  # see World.arrival
		for who: String in world["people"]:
			if world["people"][who]["area"] == area and not world["people"][who].has("here"):
				_people.append(Terrain.pair(world["people"][who]["at"]))


## Groups spread themselves out: each goes to that one of several places by chance which is furthest from all others.
func _groups() -> void:
	var rule: Dictionary = _about["groups"]
	var reach: float = 0.0
	for one: Dictionary in rule["usual"] + rule["strong"]:
		reach = maxf(reach, _notices(one))
	var spots: PackedVector2Array = []
	for one: Dictionary in _made["bands"]:
		spots.append(Terrain.pair(one["at"]))
	var strong: Array = rule["strong"].duplicate(true)
	_shuffle(strong)
	var traits: Array = StyleData.zones()["traits"].keys()
	_shuffle(traits)
	var count: int = 0
	var greats: int = 0
	while _foes < int(rule["foes"]) and count < 80:
		var great: bool = greats < int(rule["great"])
		var best: Vector2 = Vector2.INF
		var far: float = 0.0
		for i: int in TRIES:
			var at: Vector2 = _anywhere(10.0)
			var gap: float = INF
			for other: Vector2 in spots:
				gap = minf(gap, other.distance_to(at))
			if gap <= far or _room(at) < 3.2 or at.distance_to(Terrain.pair(_about["start"])) < float(rule["calm"]) * (2.4 if great else 1.0) or _is_quiet(at) or _disturbs(at, reach):
				continue
			if _made["marks"].any(func(mark: Dictionary) -> bool: return Terrain.pair(mark["at"]).distance_to(at) < 17.0):
				continue
			best = at
			far = gap
		count += 1
		if best == Vector2.INF or far < float(rule["apart"]):
			continue
		var pick: Dictionary = strong[count % strong.size()] if great else _weighed(rule["usual"])
		var band: Dictionary = pick.duplicate(true)
		band.erase("weight")
		band["at"] = [snappedf(best.x, 0.01), snappedf(best.y, 0.01)]
		if great:
			greats += 1
			band["trait"] = traits[count % traits.size()]
			band["gear"] = 1
		if not band.has("gives"):
			var worth: int = 0
			for kind: String in band["foes"]:
				worth += int(band["foes"][kind]) * 2
			band["gives"] = ["silver:%d" % (worth + (25 if great else 0))]
		spots.append(best)
		_band(band)


## Where people keep order nothing lies about.
func _is_neat(at: Vector2) -> bool:
	return _about.get("neat", []).any(func(one: Dictionary) -> bool: return Rect2(Terrain.pair(one["at"]) - Terrain.pair(one["size"]) * 0.5, Terrain.pair(one["size"])).has_point(at))


func _is_quiet(at: Vector2) -> bool:
	return _about.get("quiet", []).any(func(one: Dictionary) -> bool: return Rect2(Terrain.pair(one["at"]) - Terrain.pair(one["size"]) * 0.5, Terrain.pair(one["size"])).has_point(at))


func _weighed(list: Array) -> Dictionary:
	var sum: float = 0.0
	for one: Dictionary in list:
		sum += float(one["weight"])
	var pick: float = _rng.randf() * sum
	for one: Dictionary in list:
		pick -= float(one["weight"])
		if pick <= 0.0:
			return one
	return list[-1]


## Rocks, wrecks, heaps of cargo, plants, and what the water left on the ground.
func _fill() -> void:
	var rule: Dictionary = _about["fill"]
	for band: Dictionary in _made["bands"]:
		_take(band["at"], 3.0)
	for one: Dictionary in rule["rocks"]:
		for i: int in int(one["count"]):
			var at: Vector2 = _anywhere(6.0)
			var size: float = _rng.randf_range(one["size"][0], one["size"][1])
			if not _is_neat(at) and _room(at) > size * 0.5 + 2.6 and _from_road(at) > size * 0.5 + 1.0:
				_rock(at, size, _rng.randf_range(one["top"][0], one["top"][1]))
				if one.get("sand", false):
					_made["solids"][-1]["sand"] = true
	for i: int in int(rule["wrecks"]):
		var at: Vector2 = _anywhere(12.0)
		if _room(at) < 5.5 or _from_road(at) < 3.0:
			continue
		var size: float = _rng.randf_range(1.0, 1.7)
		_made["solids"].append({"kind": "boat", "at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "size": [snappedf(3.8 * size, 0.01), snappedf(1.25 * size, 0.01)], "top": snappedf(0.55 * size, 0.01),
			"turn": roundf(_rng.randf_range(0.0, 360.0)), "scale": snappedf(size, 0.01)})
		_made["paint"].append({"what": "mud", "at": [at.x, at.y], "size": [9.0 * size, 7.0 * size]})
		_take([at.x, at.y], 2.1 * size)
		_heap(at + Vector2(0, 2.6 * size))
	for i: int in int(rule["heaps"]):
		var at: Vector2 = _anywhere(9.0)
		if not _is_neat(at) and _room(at) > 2.0 and _from_road(at) > 0.5:
			_heap(at)
	for one: Dictionary in rule["ground"]:
		for i: int in int(one["count"]):
			var at: Vector2 = _anywhere(0.0)
			_made["paint"].append({"what": one["what"], "at": [at.x, at.y], "size": [_rng.randf_range(one["size"][0], one["size"][1]), _rng.randf_range(one["size"][0], one["size"][1]) * 0.6]})
	for one: Dictionary in rule["plants"]:
		for i: int in int(one["patches"]):
			var at: Vector2 = _anywhere(4.0)
			if not (one.has("room") and _is_neat(at)) and _room(at) > float(one.get("room", 0.0)) and _from_road(at) > 1.0:
				_made["plants"].append({"kind": one["kind"], "at": [at.x, at.y], "size": one["size"], "count": one["count"], "clump": one.get("clump", false)})


## {apart, share, wide}: reeds all over the land, `apart` metres from each other, thick in some parts and open in others. `share` is how
## much of it they cover, and `wide` how large those parts are. Nothing grows on a road ("trails" are narrow ones that no map shows) or where something stands.
## It stands tight along the lines of "full".
## Bamboo ("canes") stands one stalk to a cell of Terrain.canes, and leaves more room around the enemies and along the rifts.
func _grow_reeds(rule: Dictionary, kind: String = "Rushes") -> void:
	var apart: float = rule["apart"]
	var half: Vector2 = Terrain.pair(_about["half"])
	var size: Vector2i = Vector2i((half * 2.0 / apart).floor())
	var free: PackedByteArray = []
	free.resize(size.x * size.y)
	free.fill(1)
	for one: Vector3 in _taken:
		_mow(free, size, Vector2(one.x, one.y), Vector2(one.x, one.y), one.z + 0.5, apart)
	for road: Dictionary in _about["roads"] + rule.get("trails", []):
		for i: int in road["points"].size() - 1:
			_mow(free, size, Terrain.pair(road["points"][i]), Terrain.pair(road["points"][i + 1]), float(road["wide"]) * 0.5 + 0.5, apart)
	if kind == "Cane":
		for one: Dictionary in _made["bands"]:
			_mow(free, size, Terrain.pair(one["at"]), Terrain.pair(one["at"]), float(rule["bands"]), apart)
		for one: Dictionary in _about.get("gorges", []):
			for i: int in one["points"].size() - 1:
				_mow(free, size, Terrain.pair(one["points"][i]), Terrain.pair(one["points"][i + 1]), float(one["wide"]) * 0.5 + 1.6, apart)
		for one: Array in rule.get("bare", []):
			_mow(free, size, Vector2(one[0], one[1]), Vector2(one[0], one[1]), one[2], apart)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = _rng.randi() % 100000
	noise.frequency = 1.0 / float(rule["wide"])
	var levels: PackedFloat32Array = []
	levels.resize(free.size())
	for i: int in free.size():
		levels[i] = noise.get_noise_2d(i % size.x, i / size.x)
	var full: PackedByteArray = []  # where it stands tight whatever the noise says
	full.resize(free.size())
	full.fill(1)
	for one: Array in rule.get("full", []):
		_mow(full, size, Vector2(one[0], one[1]), Vector2(one[2], one[3]), one[4], apart)
	var sorted: PackedFloat32Array = levels.duplicate()
	sorted.sort()
	var least: float = sorted[int((1.0 - float(rule["share"])) * (sorted.size() - 1))]
	var spots: PackedVector2Array = []
	for i: int in free.size():
		if free[i] == 1 and (levels[i] >= least or full[i] == 0):
			spots.append(Vector2((i % size.x + 0.5) * apart, (i / size.x + 0.5) * apart) - half + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)) * apart)
	_made["plants"].append({"kind": kind, "spots": spots})


## Nothing grows this near to a line.
func _mow(free: PackedByteArray, size: Vector2i, from: Vector2, to: Vector2, wide: float, apart: float) -> void:
	var half: Vector2 = Terrain.pair(_about["half"])
	var a: Vector2i = Vector2i(((from.min(to) - Vector2(wide, wide) + half) / apart).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var b: Vector2i = Vector2i(((from.max(to) + Vector2(wide, wide) + half) / apart).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	for y: int in range(a.y, b.y + 1):
		for x: int in range(a.x, b.x + 1):
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) * apart - half
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to)) < wide:
				free[y * size.x + x] = 0


func _heap(at: Vector2) -> void:
	for i: int in _rng.randi_range(2, 5):
		var there: Vector2 = at + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0))
		_made["props"].append({"kind": "Jar" if _rng.randf() < 0.55 else "Crate", "at": [snappedf(there.x, 0.01), snappedf(there.y, 0.01)], "turn": roundf(_rng.randf_range(0.0, 90.0)), "size": snappedf(_rng.randf_range(0.85, 1.15), 0.01)})
