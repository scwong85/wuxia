class_name SetPiece
extends RefCounted
## A fight with rules of its own at one spot of a zone, from "play" of a piece in data/zones.json. Roaming ticks it.
## The keeper of a party decides what comes next and says so with the tide of the place; everybody works out the rest from it.

const MOST: int = 1 << 20  ## no tide is higher
const KINDS: PackedStringArray = ["leads", "watch", "kiln", "chase", "march", "scarecrows", "seek", "mats", "fire", "luo", "overheard", "logs", "bouts", "paces", "captives", "carts", "stuckboat", "swimchest", "mudbell", "echoes", "breath", "crossing", "points", "visitors", "girlguard", "rations", "heaps", "mill", "chutes", "grave", "herd", "kennel", "nets", "keepstep", "stroll", "vat", "drying", "lime", "raft", "bucket", "ropes", "holdrope", "swing", "eagle", "race", "crack", "umbrella", "roofs", "ruler", "flood", "sitduel", "answer", "monkeys", "bentone", "shoots", "hornets", "hollow", "ricetube", "sedan"]

var _game: Journey
var _index: int  ## the spot
var _about: Dictionary
var _tide: int = 0
var _said: Dictionary[String, bool] = {}
var _stood: bool = true
static var falls: Dictionary[String, int] = {}  ## how often the hero has fallen in which of these fights since the game was started


static func make(game: Journey, index: int, about: Dictionary) -> SetPiece:
	match about["kind"]:
		"leads":
			return JumpingLead.new(game, index, about)
		"watch":
			return VillageWatch.new(game, index, about)
		"kiln":
			return KilnFight.new(game, index, about)
		"march":
			return March.new(game, index, about)
		"scarecrows":
			return Scarecrows.new(game, index, about)
		"seek":
			return HideAndSeek.new(game, index, about)
		"mats":
			return MatBeat.new(game, index, about)
		"fire":
			return ReedFire.new(game, index, about)
		"luo":
			return LuoFight.new(game, index, about)
		"overheard":
			return Overheard.new(game, index, about)
		"bouts":
			return Bouts.new(game, index, about)
		"paces":
			return Paces.new(game, index, about)
		"carts":
			return Carts.new(game, index, about)
		"stuckboat":
			return StuckBoat.new(game, index, about)
		"swimchest":
			return SwimChest.new(game, index, about)
		"mudbell":
			return MudBell.new(game, index, about)
		"echoes":
			return Echoes.new(game, index, about)
		"breath":
			return RiverBreath.new(game, index, about)
		"crossing":
			return Crossing.new(game, index, about)
		"points":
			return ThreePoints.new(game, index, about)
		"visitors":
			return Visitors.new(game, index, about)
		"girlguard":
			return GirlGuard.new(game, index, about)
		"captives":
			return Captives.new(game, index, about)
		"rations":
			return RationScale.new(game, index, about)
		"heaps":
			return RiceHeaps.new(game, index, about)
		"mill":
			return Millstone.new(game, index, about)
		"chutes":
			return GrainChutes.new(game, index, about)
		"grave":
			return NamelessGrave.new(game, index, about)
		"herd":
			return Herd.new(game, index, about)
		"kennel":
			return Kennel.new(game, index, about)
		"nets":
			return NetWives.new(game, index, about)
		"keepstep":
			return KeepStep.new(game, index, about)
		"stroll":
			return GrayStroll.new(game, index, about)
		"vat":
			return VatFight.new(game, index, about)
		"drying":
			return DryingYard.new(game, index, about)
		"lime":
			return LimePit.new(game, index, about)
		"raft":
			return BambooRaft.new(game, index, about)
		"bucket":
			return BucketDoor.new(game, index, about)
		"ropes":
			return RopeGuard.new(game, index, about)
		"holdrope":
			return HeldRope.new(game, index, about)
		"swing":
			return SwingBridge.new(game, index, about)
		"eagle":
			return EagleNest.new(game, index, about)
		"race":
			return CliffRace.new(game, index, about)
		"crack":
			return StoneCrack.new(game, index, about)
		"umbrella":
			return UmbrellaFlight.new(game, index, about)
		"roofs":
			return FourRoofs.new(game, index, about)
		"flood":
			return LowerStacks.new(game, index, about)
		"ruler":
			return RulerFight.new(game, index, about)
		"sitduel":
			return SitDuel.new(game, index, about)
		"answer":
			return AnswerDuel.new(game, index, about)
		"monkeys":
			return Monkeys.new(game, index, about)
		"bentone":
			return BentOne.new(game, index, about)
		"shoots":
			return Shoots.new(game, index, about)
		"hornets":
			return Hornets.new(game, index, about)
		"hollow":
			return HollowOne.new(game, index, about)
		"ricetube":
			return RiceTube.new(game, index, about)
		"sedan":
			return RedSedan.new(game, index, about)
		"logs":
			return LogRoll.new(game, index, about)
	return RoofChase.new(game, index, about)


func _init(game: Journey, index: int, about: Dictionary) -> void:
	_game = game
	_index = index
	_about = about


## Falling teaches: after the first time the trick is said plainly, after the second it stays on the screen.
func fallen() -> int:
	return falls.get(_about["kind"], 0)


func count_falls() -> void:
	var stands: bool = _game.hero.alive()
	if _stood and not stands and busy():
		falls[_about["kind"]] = fallen() + 1
		_said.erase("plain")
	_stood = stands


## The trick in one plain line, or "".
func trick() -> String:
	return ""


## What stays on the screen.
func lesson() -> String:
	return trick() if fallen() >= 2 and busy() else ""


## Everybody makes the band move; a piece only says how.
func fights() -> bool:
	return band().here and not band().gone and band().up() and band().mood in [Band.Mood.FIGHT, Band.Mood.BACK]


# --- What each of them may change

func tick(_delta: float) -> void:
	pass


## It is going on, so its line stands at the top of the picture and the camera steps back.
func busy() -> bool:
	return false


func status() -> String:
	return ""


func signs() -> Array[Dictionary]:
	return []


## How many metres the camera goes back for it.
func back() -> float:
	return 2.5


## It lies over the light of the place.
func shade() -> Color:
	return Color.WHITE


## The hero has done something, see Journey.did().
func did(_what: String) -> void:
	pass


## The hero has pressed this, although it keeps them still.
func resisted(_action: String) -> void:
	pass


## A stalk of the Bamboo Sea has come down here, see Stalks.
func stalk_fell(_at: Vector3, _way: Vector3, _long: float) -> void:
	pass


## What the hero can do with their hands here, also in the middle of a fight: {text, call}, or {}.
func at_hand() -> Dictionary:
	return {}


## The hero sits or stands here and does nothing else.
func keeps_still() -> bool:
	return false


## More to see on the map.
func map_points() -> Array[Dictionary]:
	return []


## Where the present step of a quest really is, when this piece knows better than the quest: [place, line], or [].
func quest_step(_id: String) -> Array:
	return []


## What the camera looks at while this scene is told, unless a line says so itself, or INF.
func looks_at(_scene: String) -> Vector3:
	return Vector3.INF


## The game rests for a scene, but those who are part of it go on moving.
func breathe(_delta: float) -> void:
	pass


## Whom an enemy goes for instead of the nearest hero, or null.
func wanted(_foe: Foe) -> Fighter:
	return null


## Who else can be hurt by enemies.
func in_the_way() -> Array[Fighter]:
	return []


## The place is left, or built anew.
func leave() -> void:
	pass


# --- What all of them need

## Where the piece lies, and a spot of it given as {"at": [x, z]} of the piece.
func middle() -> Vector2:
	return Terrain.pair(_game.zone.layout["spots"][_index]["at"])


func place(at: Array) -> Vector3:
	return Fighter.land.footing(middle() + Vector2(float(at[0]) * _side(), float(at[1])), Fighter.land.low)


## Exactly there, at this height, whatever stands around it.
func high_place(x: float, y: float, z: float) -> Vector3:
	return Vector3(middle().x + x * _side(), y, middle().y + z)


func _side() -> float:
	return float(_game.zone.layout["spots"][_index].get("side", 1.0))


## Remembered by the zone like a chest that is open, so nobody gets it twice.
func spent() -> bool:
	return _game.zone.my["used"].has(_index)


## Over for good: {"gives": effects, "gear": count} of "ends", or nothing at all.
func finish(gives: Dictionary = {}) -> void:
	_game.zone.my["used"][_index] = true
	if not gives.is_empty():
		_game._after_talk(_game.record.story.act(gives.get("gives", []), _game.record))
		_game.zone._find_gear(int(gives.get("gear", 0)), 2)


func band(number: int = 0) -> Band:
	return _game.bands[_game.zone.layout["spots"][_index]["bands"][number]]


## Whether this one belongs to the fight.
func has(one: Band) -> bool:
	return range(bands()).any(func(i: int) -> bool: return band(i) == one)


func bands() -> int:
	return _game.zone.layout["spots"][_index]["bands"].size()


## Those of a band stay between these two spots, so that no blow carries the fight away from what belongs to it.
func _keep_here(those: Array[Foe], from: Vector2, to: Vector2) -> void:
	var area: Rect2 = Rect2(middle() + from, to - from)
	for foe: Foe in those:
		if foe.ground != area:
			foe.ground = area


func companion(id: String) -> Follower:
	for one: Follower in _game.followers:
		if one.id == id:
			return one
	return null


## A blow that nobody strikes, on this game's own hero: `share` is how much of all their health it takes, whatever their level.
func strike_hero(way: Vector3, share: float) -> void:
	strike(_game.hero, way, share)


## The same for what belongs to a whole land.
static func strike(hero: Fighter, way: Vector3, share: float) -> void:
	var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
	move["damage"] = hero.most_health * share / (Damage.BASE * hero.vigour())
	move["unparryable"] = true
	HitResolver.settle(hero, hero, move, way, true)


## Tells the others, and does it.
func _go_to(tide: int) -> void:
	_game.set_tide(tide)
	_follow(tide)


func _follow(tide: int) -> void:
	_tide = tide


## Each only once in a fight.
func _say(key: String, who: String, text: String) -> void:
	if not _said.has(key):
		_said[key] = true
		_game.hud.caption(World.person(who)["name"] if who != "" else "", text, true)


func _heroes() -> Array[Fighter]:
	return _game.everyone.filter(func(one: Fighter) -> bool: return not one is Foe and not one is Follower and one.alive())


func _near(at: Vector3, reach: float) -> bool:
	return _heroes().any(func(one: Fighter) -> bool: return one.position.distance_to(at) < reach)
