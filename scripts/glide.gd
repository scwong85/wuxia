class_name Glide
extends Leap
## A flight under an umbrella: forward all the time, slowly down, and wherever the hero steers. It ends on whatever comes up from below.

const PACE: float = 8.6
const SINKS: float = 1.55
const TURNS: float = 1.5  ## radians a second

var who: Fighter
var here: Vector3
var way: Vector3
var down: bool = false


static func begin(hero: Fighter) -> Glide:
	var made: Glide = Glide.new()
	made.who = hero
	made.from = hero.position
	made.here = hero.position + Vector3(0, 0.6, 0)
	made.way = hero.facing()
	made.to = hero.position + made.way * 3.0
	made.seconds = 60.0
	made.high = 0.5
	return made


func advance(delta: float) -> Vector3:
	time += delta
	if who.wish.length() > 0.2:
		way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(who.wish, Vector3.UP), -TURNS * delta, TURNS * delta))
		who.face(way)
	here += way * PACE * delta - Vector3(0, SINKS * delta, 0)
	var land: Terrain = Fighter.land
	var p: Vector2 = Vector2(here.x, here.z).clamp(-land.half + Vector2(1.5, 1.5), land.half - Vector2(1.5, 1.5))
	here = Vector3(p.x, here.y, p.y)
	var ground: float = land.surface(p, here.y + 0.4)
	if time > 0.5 and here.y <= ground + 0.15:
		down = true
		var firm: Vector2 = land.push_out(p, ground, 0.5)
		here = Vector3(firm.x, land.surface(firm, ground), firm.y)
	to = here
	return here


func at(_moment: float) -> Vector3:
	return here


func over() -> bool:
	return down or time > seconds


func share() -> float:
	return 0.3
