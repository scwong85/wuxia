class_name Passives
## What lasts whichever 内功 is active and is no plain number: 会心, health that returns, harm that strikes back. The wandering
## 内功 add to the same sums while they are active. Like InnerArt it runs only in the game of its owner.

const KEEN: float = 1.5  ## a 会心 blow does this much
const FIGHTING: float = 4.0  ## seconds after a blow, given or taken, that still count as a fight
const BACK_MOST: float = 2.5  ## no harm strikes back with more than this, in the measure of a move
const SPREAD: float = 0.6  ## how far 会心 may come early or late, as a share of the usual gap

var who: Fighter
var fighting: float = 0.0
var sure: int = 0  ## the next blows that are 会心 for certain
var _due: float = 0.0
var _next: float = 1.0
var _back: Array[Dictionary] = []


func _init(fighter: Fighter) -> void:
	who = fighter


## The chance adds up from blow to blow, so the rate is exactly what is promised and there are no long dry spells.
func _is_keen() -> bool:
	if sure > 0:
		sure -= 1
		return true
	_due += who.build.plus("keen") + (who.art.keen() if who.art != null else 0.0)
	if _due < _next:
		return false
	_due = maxf(_due - _next, 0.0)
	_next = randf_range(1.0 - SPREAD, 1.0 + SPREAD)
	return true


## A blow of the hero's own is about to land.
func season(target: Fighter, power: Power) -> void:
	if target.venom > 0.0 or target.bleed > 0.0 or target.chill > 0.0 or target.state == Fighter.Kind.HELD:
		power.damage *= 1.0 + who.build.plus("ailing")
	if _is_keen():
		power.keen = true
		power.damage *= who.art.keen_blow() if who.art != null else KEEN


func hit_landed(hit: Dictionary) -> void:
	fighting = FIGHTING
	if (hit["power"] as Power).keen:
		who.show_art("keen", hit["target"].position, hit["direction"], 1.0)


func hit_taken(damage: float, from: Fighter) -> void:
	fighting = FIGHTING
	var share: float = who.build.plus("thorns") + (who.art.thorns() if who.art != null else 0.0)
	if share > 0.0 and from != null and from != who:
		_back.append({"target": from, "strength": minf(damage / who.most_health * 10.0 * share, BACK_MOST)})


func killed() -> void:
	who.heal(who.most_health * who.build.plus("lifeOnKill"))


func tick(delta: float) -> void:
	# A moment later, because the enemy is still in the middle of its blow.
	for one: Dictionary in _back:
		var foe: Fighter = one["target"] if is_instance_valid(one["target"]) else null
		if foe != null and foe.alive():
			who.show_art("back", foe.position, foe.position - who.position, 0.5 + 0.4 * float(one["strength"]))
			who.way_art.touch(foe, foe.position - who.position, float(one["strength"]) * who.build.power(who.style()["id"]).damage, 1.0)
	_back.clear()
	if fighting > 0.0:
		fighting -= delta
		who.heal(who.most_health * who.build.plus("mend") * delta)
