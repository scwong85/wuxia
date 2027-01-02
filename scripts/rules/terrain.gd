class_name Terrain
extends RefCounted
## The shape of a place as plain numbers: solids to stand on, water that only a leap crosses, and where the ground ends.
## Heights are metres; ground is 0. Built from a layout in data/places (see PLAN.md, "Places").

const STEP: float = 0.5  ## a height that people simply walk up
const NOTHING: float = -1000.0  ## there is no ground here
const DEEP: float = -9.0  ## falling below this height ends in the abyss
const TALL: float = 1.8
const BANK: float = 0.1  ## metres that everybody on foot keeps away from water
const AHEAD: float = 0.2  ## and as much again in front of their feet
const THIN: float = 0.6  ## a trunk or a post up to this half width is in nobody's way
const HIGH: float = 1.1  ## what is this much above the feet hides whoever stands behind it
const HIGHEST_ARC: float = 4.5
const MANY: int = 40  ## solids and waters from which on it pays to look only at those nearby
const NONE: Array[Dictionary] = []
const CELL: float = 5.0
const MARGIN: float = 1.7  ## no question here reaches further beyond a spot than this
const CANE: float = 1.25  ## metres of a cell of a thicket, see `canes`
const CANE_HIGH: float = 3.4  ## whoever stands this high walks over it
const ALONG: PackedFloat32Array = [0.35, 0.7, 1.05, 1.4]  ## radians by which a step turns aside at the edge of water

## Each: at (Vector2), half (Vector2), turn (radians), round, base, top, and ridge for a roof whose top is at the middle. A "level" is
## the lie of the land itself: whatever stands within it stands that much higher ("lift"), and there is nothing under it.
var solids: Array[Dictionary] = []
var waters: Array[Dictionary] = []
var levels: Array[Dictionary] = []  ## those solids that are the land itself
var floors: Array[Dictionary] = []  ## with an abyss: the only places that have ground
var abyss: bool = false
var low: float = 0.6  ## where somebody is set down it is on the highest thing up to here; on the roofs in the rain that is a roof
var half: Vector2 = Vector2(INF, INF)  ## nobody leaves this rectangle
var picture: Image  ## the ground of a zone as its map shows it, see ZonePaint; a small place is drawn from its shapes
var canes: Dictionary[Vector2i, bool] = {}  ## where bamboo stands so close that nobody gets through before it is cut, see Stalks
var _cells: Dictionary[Vector2i, Array] = {}  ## which solids lie near each cell; only a place with many needs it
var _wet_cells: Dictionary[Vector2i, Array] = {}
var _sorted: int = -1  ## how many solids were there when the cells were made


static func from_layout(layout: Dictionary) -> Terrain:
	var made: Terrain = Terrain.new()
	made.half = pair(layout["half"]) if layout.has("half") else Vector2(INF, INF)
	made.abyss = layout.get("abyss", false)
	made.low = float(layout.get("aloft", 0.6))
	for one: Dictionary in layout.get("solids", []):
		if one["kind"] == "level":
			var level: Dictionary = _shape(one)
			level["top"] = float(one["top"])
			made.levels.append(level)
	for one: Dictionary in layout.get("solids", []):
		made.solids.append(made._solid(one))
	for one: Dictionary in layout.get("water", []):
		made.waters.append(_shape(one))
		made.waters[-1]["swift"] = one.get("swift", false)
		made.waters[-1]["gorge"] = one.get("gorge", false)
	for one: Dictionary in layout.get("plants", []):
		if one["kind"] == "Cane" and one.has("spots"):
			for at: Vector2 in one["spots"]:
				made.canes[cane_cell(at)] = true
	for one: Dictionary in layout.get("floors", []):
		made.floors.append(_shape(one))
	return made


## Something more to stand on, after everything else is there: a bridge that is laid again.
func add(one: Dictionary) -> Dictionary:
	var solid: Dictionary = _solid(one)
	solids.append(solid)
	return solid


func _solid(one: Dictionary) -> Dictionary:
	var solid: Dictionary = _shape(one)
	var level: bool = one.get("kind", "") == "level"
	var lift: float = float(one.get("lift", 0.0 if level or levels.is_empty() else relief(solid["at"])))
	solid["top"] = float(one["top"]) + lift
	solid["base"] = float(one["base"]) + lift if one.has("base") else NOTHING
	if level:
		solid["level"] = true
	if lift != 0.0:
		solid["lift"] = lift
	if one.has("ridge"):
		solid["ridge"] = float(one["ridge"]) + lift
	if one.has("climb"):
		solid["climb"] = one["climb"]
	return solid


## How high the land lies here, without anything that stands on it.
func relief(p: Vector2) -> float:
	var best: float = 0.0
	for one: Dictionary in levels:
		if covers(one, p):
			best = maxf(best, one["top"])
	return best


## After something was changed that lies in the cells.
func sort_again() -> void:
	_sorted = -1


## And something that is gone again, such as ice.
func remove(solid: Dictionary) -> void:
	solids.erase(solid)
	_sorted = -1


## The solids that matter at a spot, in their order.
func near(p: Vector2) -> Array[Dictionary]:
	if solids.size() + waters.size() < MANY:
		return solids
	_sort()
	return _cells.get(_cell(p), NONE)


func _waters_near(p: Vector2) -> Array[Dictionary]:
	if solids.size() + waters.size() < MANY:
		return waters
	_sort()
	return _wet_cells.get(_cell(p), NONE)


func _sort() -> void:
	if _sorted == solids.size() + waters.size():
		return
	_sorted = solids.size() + waters.size()
	_put_in_cells(solids, _cells)
	_put_in_cells(waters, _wet_cells)


static func _put_in_cells(shapes: Array[Dictionary], cells: Dictionary[Vector2i, Array]) -> void:
	cells.clear()
	for one: Dictionary in shapes:
		var middle: Vector2 = one["at"]
		var size: Vector2 = one["half"]
		if one.has("within"):  # it moves or grows, and never leaves this Rect2
			var whole: Rect2 = one["within"]
			middle = whole.get_center()
			size = whole.size * 0.5
		elif one["round"]:
			size = Vector2(size.x, size.x)
		else:
			var turn: float = one["turn"]
			size = Vector2(absf(cos(turn)) * size.x + absf(sin(turn)) * size.y, absf(sin(turn)) * size.x + absf(cos(turn)) * size.y)
		size += Vector2(MARGIN, MARGIN)
		var from: Vector2i = _cell(middle - size)
		var to: Vector2i = _cell(middle + size)
		for x: int in range(from.x, to.x + 1):
			for y: int in range(from.y, to.y + 1):
				if not cells.has(Vector2i(x, y)):
					cells[Vector2i(x, y)] = [] as Array[Dictionary]
				cells[Vector2i(x, y)].append(one)


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor()) if p.is_finite() else Vector2i.ZERO


static func pair(list: Array) -> Vector2:
	return Vector2(float(list[0]), float(list[1]))


static func _shape(one: Dictionary) -> Dictionary:
	return {"at": pair(one["at"]), "half": pair(one["size"]) * 0.5, "turn": deg_to_rad(float(one.get("turn", 0.0))), "round": one.get("round", false)}


static func _local(shape: Dictionary, p: Vector2) -> Vector2:
	return (p - (shape["at"] as Vector2)).rotated(shape["turn"])


static func _world(shape: Dictionary, p: Vector2) -> Vector2:
	return p.rotated(-float(shape["turn"])) + (shape["at"] as Vector2)


static func covers(shape: Dictionary, p: Vector2, more: float = 0.0) -> bool:
	var at: Vector2 = _local(shape, p)
	var size: Vector2 = shape["half"]
	if shape["round"]:
		return at.length() <= size.x + more
	return absf(at.x) <= size.x + more and absf(at.y) <= size.y + more


## The height of a solid's top at this spot. Roofs rise towards the ridge, which runs along the local x axis, and curl at the eaves.
static func top_of(solid: Dictionary, p: Vector2) -> float:
	if not solid.has("ridge"):
		return solid["top"]
	var share: float = clampf(1.0 - absf(_local(solid, p).y) / (solid["half"] as Vector2).y, 0.0, 1.0)
	return lerpf(solid["top"], solid["ridge"], share ** 1.35)


func ground(p: Vector2) -> float:
	return 0.0 if not abyss or floors.any(func(one: Dictionary) -> bool: return covers(one, p)) else NOTHING


## What somebody at height `y` stands on, or would fall to.
func surface(p: Vector2, y: float = INF) -> float:
	var best: float = ground(p)
	for solid: Dictionary in near(p):
		if covers(solid, p):
			var top: float = top_of(solid, p)
			if top > best and (top <= y + STEP or solid.has("level")):
				best = top
	return best


## Water with a current that nobody can touch and leap on from.
func swift(p: Vector2, y: float) -> bool:
	return _waters_near(p).any(func(one: Dictionary) -> bool: return one["swift"] and covers(one, p)) and surface(p, y) <= 0.01


## True on open water, not on a bridge or a boat over it.
func wet(p: Vector2, y: float) -> bool:
	return y < 0.4 and over_water(p, y)


## The same at any height: whoever comes down from here falls into it.
func over_water(p: Vector2, y: float, more: float = 0.0) -> bool:
	return _waters_near(p).any(func(one: Dictionary) -> bool: return covers(one, p, more)) and surface(p, y) <= 0.01


## Where a step on foot from `from` to `to` ends: water stops it, or turns it along the bank or the side of a bridge.
func ashore(from: Vector2, to: Vector2, y: float) -> Vector2:
	if waters.is_empty() or from == to and not over_water(to, y, BANK):
		return to
	if over_water(from, y, BANK):  # pushed or landed there: out again if the bank is right here
		var out: Vector2 = push_out(to, minf(y, 0.0), 0.0)
		return out if out.distance_to(from) < 0.6 and not over_water(out, y) else to if not over_water(to, y, BANK) else from
	var step: Vector2 = to - from
	if not _enters(from, step, y):
		return to
	for turn: float in ALONG:
		for side: float in [1.0, -1.0]:
			var aside: Vector2 = step.rotated(turn * side) * cos(turn)
			if not _enters(from, aside, y):
				return from + aside
	return from


func _enters(from: Vector2, step: Vector2, y: float) -> bool:
	return over_water(from + step, y, BANK) or over_water(from + step + step.normalized() * AHEAD, y)


## Moves a point out of everything too high to walk up, out of water and back inside the bounds.
func push_out(p: Vector2, y: float, radius: float, dry: bool = true) -> Vector2:
	for turn: int in 2:
		for solid: Dictionary in near(p):
			if y + STEP < top_of(solid, p) and y + TALL > float(solid["base"]) and covers(solid, p, radius):
				p = _out_of(solid, p, radius)
	if y < CANE_HIGH and not canes.is_empty():
		p = _out_of_canes(p, radius)
	if dry and y < 0.4:
		for water: Dictionary in _waters_near(p):
			if covers(water, p, 0.1) and surface(p, y) <= 0.01:
				p = _out_of(water, p, 0.12)
	return p.clamp(-half, half)


static func cane_cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CANE).floor())


## Whoever is between the stalks, or too near to them, is put beside them.
func _out_of_canes(p: Vector2, radius: float) -> Vector2:
	var here: Vector2i = cane_cell(p)
	if canes.has(here):
		var best: Vector2 = p
		var least: float = INF
		for ring: int in range(1, 9):
			for x: int in range(-ring, ring + 1):
				for y: int in range(-ring, ring + 1):
					if maxi(absi(x), absi(y)) != ring or canes.has(here + Vector2i(x, y)):
						continue
					var from: Vector2 = Vector2(here + Vector2i(x, y)) * CANE
					var there: Vector2 = p.clamp(from + Vector2(radius, radius), from + Vector2(CANE - radius, CANE - radius))
					if there.distance_to(p) < least:
						least = there.distance_to(p)
						best = there
			if least < INF:
				return best
		return p
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if canes.has(here + side):
			var from: Vector2 = Vector2(here + side) * CANE
			var off: Vector2 = p - p.clamp(from, from + Vector2(CANE, CANE))
			if off.length() < radius and off.length() > 0.0001:
				p += off.normalized() * (radius - off.length())
	return p


static func _out_of(shape: Dictionary, p: Vector2, radius: float) -> Vector2:
	var at: Vector2 = _local(shape, p)
	var size: Vector2 = shape["half"]
	if shape["round"]:
		return _world(shape, (at.normalized() if at != Vector2.ZERO else Vector2.RIGHT) * (size.x + radius))
	var left: Vector2 = size + Vector2(radius, radius) - at.abs()
	if left.x < left.y:
		at.x = (size.x + radius) * (1.0 if at.x >= 0.0 else -1.0)
	else:
		at.y = (size.y + radius) * (1.0 if at.y >= 0.0 else -1.0)
	return _world(shape, at)


## The wall that somebody at `p` runs against when moving `way`, or an empty dictionary: {"out": direction away from it, "solid"}.
func wall(p: Vector2, y: float, way: Vector2, radius: float) -> Dictionary:
	for solid: Dictionary in near(p):
		if y + STEP >= top_of(solid, p) or y + 0.6 < float(solid["base"]) or not covers(solid, p, radius + 0.12):
			continue
		var out: Vector2 = (p - _nearest_inside(solid, p))
		if out.length() < 0.001:
			continue
		out = out.normalized()
		if way.normalized().dot(-out) > 0.35:
			return {"out": out, "solid": solid}
	return {}


static func _nearest_inside(shape: Dictionary, p: Vector2) -> Vector2:
	var at: Vector2 = _local(shape, p)
	var size: Vector2 = shape["half"]
	if shape["round"]:
		return shape["at"]
	return _world(shape, at.clamp(-size, size))


## Where a line from the camera meets the place first: a roof, a branch or the ground.
func ray(from: Vector3, way: Vector3) -> Vector3:
	var best: Vector3 = from + way * (-from.y / way.y) if way.y < -0.001 else from
	# Walking down the line is exact enough for a marker, and works for curved roofs too.
	var at: Vector3 = from
	var step: Vector3 = way.normalized() * 0.25
	for i: int in 240:
		at += step
		if at.y <= 0.0:
			break
		var p: Vector2 = Vector2(at.x, at.z)
		for solid: Dictionary in near(p):
			if covers(solid, p):
				var top: float = top_of(solid, p)
				if at.y <= top and at.y - step.y >= top - 0.05:
					return Vector3(at.x, top, at.z)
	return best


## Where a leap towards `wanted` comes down: the spot itself or the nearest one that carries a person.
## Vector3.INF when there is none. `any_height` takes the highest place there instead of the height aimed at.
## A swift river carries nobody: what is too wide for one leap needs a bridge.
## Aimed at other water it goes on to the far bank, or to a bank nearby. It ends in the water only where no bank is within reach.
## A wall on the way is leapt over. What cannot be leapt over is landed on, or else the leap ends in front of it.
func landing(from: Vector3, wanted: Vector3, any_height: bool = false) -> Vector3:
	return _in_front(from, _goal(from, wanted, any_height))


## The leap to a place that landing() has named: high enough for the walls on the way, and low enough for a roof overhead.
func bound(from: Vector3, to: Vector3) -> Leap:
	var made: Leap = Leap.between(from, to)
	made.high = _arc(from, to, made.high)["high"]
	return made


## {high, by}: how high the arc has to be, and the first solid that stops it at any height, or {}.
func _arc(from: Vector3, to: Vector3, usual: float) -> Dictionary:
	var start: Vector2 = Vector2(from.x, from.z)
	var end: Vector2 = Vector2(to.x, to.z)
	var steps: int = ceili(start.distance_to(end) / 0.25)
	var least: float = 0.0
	var most: float = HIGHEST_ARC
	var walls: Array[Dictionary] = []
	for i: int in range(1, steps):
		var t: float = float(i) / steps
		var p: Vector2 = start.lerp(end, t)
		var level: float = lerpf(from.y, to.y, t)
		var lift: float = 4.0 * t * (1.0 - t)
		for solid: Dictionary in near(p):
			if not _is_wide(solid) or not covers(solid, p, 0.2):
				continue
			var top: float = top_of(solid, p)
			if covers(solid, end) and absf(top_of(solid, end) - to.y) < 0.1 or covers(solid, start) and top_of(solid, start) <= from.y + STEP:
				continue  # what it takes off from, or comes down on
			if float(solid["base"]) > NOTHING:
				if solid.has("ridge") and level < float(solid["base"]):  # a roof overhead; branches give way
					most = minf(most, maxf((float(solid["base"]) - TALL - level) / lift, 0.2))
				continue
			if top - STEP * 0.5 > level:
				walls.append({"solid": solid, "need": (top - STEP * 0.5 - level) / lift, "at": p})
	for one: Dictionary in walls:
		if one["need"] > most:
			return {"high": minf(usual, most), "by": one}
		least = maxf(least, one["need"])
	return {"high": clampf(usual, least, most), "by": {}}


func _in_front(from: Vector3, goal: Vector3) -> Vector3:
	if goal == Vector3.INF:
		return goal
	var start: Vector2 = Vector2(from.x, from.z)
	var end: Vector2 = Vector2(goal.x, goal.z)
	var highest: float = from.y + Leap.CLIMB
	for solid: Dictionary in near(start):  # not up through the roof over one's head
		if solid.has("ridge") and float(solid["base"]) > from.y and covers(solid, start):
			highest = minf(highest, solid["base"])
			if covers(solid, end) and goal.y > float(solid["base"]):
				goal = _landing_at(end, from.y + STEP)
				if goal == Vector3.INF:
					goal = Vector3(end.x, from.y, end.y)  # in a wall there: the way to it is cut short below
	var by: Dictionary = _arc(from, goal, 1.0)["by"]
	if by.is_empty():
		if push_out(end, goal.y, 0.3, false).distance_to(end) < 0.05:
			return goal
		by = {"solid": {"climb": false}, "at": end}
	var step: Vector2 = (end - start).normalized() * 0.25
	var p: Vector2 = by["at"]
	if by["solid"].get("climb", true) != false:
		for i: int in 6:
			var on: Vector3 = _landing_at(p + step * i, highest)
			if on != Vector3.INF and covers(by["solid"], p + step * i) and _arc(from, on, 1.0)["by"].is_empty():
				return on
	while (p - start).dot(step) > 0.0:
		p -= step
		var there: Vector3 = _landing_at(p, from.y + STEP * 2.0)
		if there != Vector3.INF and not over_water(p, there.y, BANK):
			return there
	return from


static func _is_wide(solid: Dictionary) -> bool:
	var size: Vector2 = solid["half"]
	return (size.x if solid["round"] else maxf(size.x, size.y)) > THIN


## Whether a wall, a house or a big rock stands between two people, so that no blow gets from one to the other.
func parts(from: Vector3, to: Vector3) -> bool:
	if solids.is_empty():
		return false
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	var steps: int = ceili(a.distance_to(b) / 0.15)
	var level: float = maxf(from.y, to.y) + HIGH
	for i: int in range(1, steps):
		var p: Vector2 = a.lerp(b, float(i) / steps)
		for solid: Dictionary in near(p):
			if covers(solid, p) and _is_wide(solid) and top_of(solid, p) > level and float(solid["base"]) < level and not covers(solid, a) and not covers(solid, b):
				return true
	return false


func _goal(from: Vector3, wanted: Vector3, any_height: bool) -> Vector3:
	var start: Vector2 = Vector2(from.x, from.z)
	var aim: Vector2 = start + (Vector2(wanted.x, wanted.z) - start).limit_length(Leap.REACH)
	var highest: float = from.y + Leap.CLIMB
	if not any_height:
		highest = minf(highest, wanted.y + STEP * 0.5)
	var way: Vector2 = (aim - start).normalized() * 0.4
	if way != Vector2.ZERO and over_water(aim, highest - STEP):
		var on: Vector2 = aim + way
		while start.distance_to(on) <= Leap.REACH:
			var there: Vector3 = _landing_at(on, highest)
			if there != Vector3.INF and not over_water(on, there.y, BANK):
				return there
			on += way
		if swift(aim, highest - STEP):  # nobody finds a foothold on that: back to where it is dry
			while way.dot(aim - start) > 0.0 and over_water(aim, highest - STEP, BANK):
				aim -= way
	var last: Vector3 = Vector3.INF
	for ring: int in 6:
		for i: int in (1 if ring == 0 else 10):
			var p: Vector2 = aim + Vector2.RIGHT.rotated(TAU * i / 10.0) * ring * 0.45
			var there: Vector3 = _landing_at(p, highest) if start.distance_to(p) <= Leap.REACH + 0.5 else Vector3.INF
			if there == Vector3.INF:
				continue
			if not over_water(p, there.y, BANK):
				return there
			if last == Vector3.INF and not swift(p, there.y):
				last = there
	return last


func _landing_at(p: Vector2, highest: float) -> Vector3:
	var height: float = surface(p, highest - STEP)
	return Vector3(p.x, height, p.y) if height > NOTHING and height <= highest and push_out(p, height, 0.3, false).distance_to(p) < 0.02 else Vector3.INF


## Whether something solid is at this point, so a missile stops there.
func blocks(at: Vector3) -> bool:
	var p: Vector2 = Vector2(at.x, at.z)
	return near(p).any(func(one: Dictionary) -> bool: return at.y > float(one["base"]) and covers(one, p, -0.1) and at.y < top_of(one, p) - 0.1)


## Whether one step this way stays on the level and dry.
func open(p: Vector2, step: Vector2, y: float) -> bool:
	var there: Vector2 = p + step
	return absf(surface(there, y) - y) <= STEP and not wet(there, y) and push_out(there, y, 0.35).distance_to(there) < 0.05


## Whether somebody can walk straight from one spot to another at this height.
func clear(from: Vector2, to: Vector2, y: float) -> bool:
	var way: Vector2 = to - from
	var steps: int = ceili(way.length() / 0.5)
	var level: float = y
	for i: int in range(1, steps + 1):
		var p: Vector2 = from + way * i / steps
		var next: float = surface(p, level)
		if absf(next - level) > STEP or wet(p, level):
			return false
		if level < CANE_HIGH and canes.has(cane_cell(p)):
			return false
		for solid: Dictionary in near(p):
			if covers(solid, p, 0.3) and top_of(solid, p) > level + STEP and float(solid["base"]) < level + TALL:
				return false
		level = next
	return true


## A dry spot near `p` where somebody can stand, preferring the same height.
func footing(p: Vector2, y: float) -> Vector3:
	for ring: int in 6:
		for i: int in 8:
			var there: Vector2 = p + Vector2.RIGHT.rotated(TAU * i / 8.0) * ring * 0.7
			var height: float = surface(there, y + 0.6)
			if height > NOTHING and not wet(there, height) and push_out(there, height, 0.35) == there:
				return Vector3(there.x, height, there.y)
			if ring == 0:
				break
	return Vector3(p.x, maxf(surface(p, y), 0.0), p.y)
