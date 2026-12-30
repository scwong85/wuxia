class_name SetPiece
extends RefCounted
## A fight with rules of its own at one spot of a zone, from "play" of a piece in data/zones.json. Roaming ticks it.
## The keeper of a party decides what comes next and says so with the tide of the place; everybody works out the rest from it.

const MOST: int = 1 << 18  ## no tide is higher
const KINDS: PackedStringArray = ["leads", "watch", "kiln", "chase"]

var _game: Journey
var _index: int  ## the spot
var _about: Dictionary
var _tide: int = 0
var _said: Dictionary[String, bool] = {}


static func make(game: Journey, index: int, about: Dictionary) -> SetPiece:
	match about["kind"]:
		"leads":
			return JumpingLead.new(game, index, about)
		"watch":
			return VillageWatch.new(game, index, about)
		"kiln":
			return KilnFight.new(game, index, about)
	return RoofChase.new(game, index, about)


func _init(game: Journey, index: int, about: Dictionary) -> void:
	_game = game
	_index = index
	_about = about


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


## The hero has done something, see Journey.did().
func did(_what: String) -> void:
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

func band(number: int = 0) -> Band:
	return _game.bands[_game.zone.layout["spots"][_index]["bands"][number]]


func bands() -> int:
	return _game.zone.layout["spots"][_index]["bands"].size()


func companion(id: String) -> Follower:
	for one: Follower in _game.followers:
		if one.id == id:
			return one
	return null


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
		_game.hud.caption(World.person(who)["name"] if who != "" else "", text)


func _heroes() -> Array[Fighter]:
	return _game.everyone.filter(func(one: Fighter) -> bool: return not one is Foe and not one is Follower and one.alive())


func _near(at: Vector3, reach: float) -> bool:
	return _heroes().any(func(one: Fighter) -> bool: return one.position.distance_to(at) < reach)
