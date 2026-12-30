class_name Trial
extends Stage
## Single fights from data/encounters.json, one after another as chosen. fight=keeper starts one at once, and with
## auto=1 it ends by printing TRIAL_RESULT. skill=0.7 is how often the bot answers an attack, difficulty=1 to 5 how strong they are.

var fight: Encounter
var spent: float = 0.0  ## seconds in the present fight
var _banner: BannerPanel
var _wanted: String = ""
var _difficulty: int = 1
var _told: bool = false
var _quits: bool = false  ## quit=1: the game ends with the fight, for tools/heroes.py


func _furnish() -> void:
	set_place({})
	hero.rises = false


func _begin_play(options: Dictionary[String, String]) -> void:
	bot.skill = float(options.get("skill", "1"))
	_quits = options.has("quit")
	_difficulty = clampi(int(options.get("difficulty", "1")), 1, 5)
	_banner = BannerPanel.new()
	hud.add_child(_banner)
	var wanted: String = options.get("fight", "")
	if _players > 1:
		_wanted = wanted  # when all are here
	elif StyleData.encounters().has(wanted):
		start(wanted, int(options.get("scale", "0")))
	else:
		_choose()


## Everybody in the party gets this fight.
func start(id: String, as_if: int = 0) -> void:
	shared.travel({"fight": id, "players": as_if if as_if > 0 else maxi(Party.members.size(), 1), "seed": randi() % 1000000})


func go(new_place: int, new_plan: Dictionary) -> void:
	if not StyleData.encounters().has(new_plan.get("fight")):
		return
	super(new_place, new_plan)
	clear_foes()
	tide = 0
	spent = 0.0
	_told = false
	_banner.hide()
	var about: Dictionary = StyleData.encounters()[plan["fight"]]
	set_place(StyleData.place(about.get("place", "")))
	fight = Encounter.plan(about["waves"], int(plan.get("seed", 0)), clampi(int(plan.get("players", 1)), 1, Party.PLAYERS), Encounter.LEVELS[_difficulty - 1], start_at)
	fight.tier = _difficulty
	put_foes(fight.foes)
	hero.position = start_place()
	hero.rise()
	hero.kit.reset()
	hero.qi = hero.most_qi
	hud.announce(about["name"])


func set_tide(level: int) -> void:
	if level == tide or fight == null:
		return
	super(level)
	fight.let_in(level)
	if level > fight.waves:
		_end(true)
	elif level < 0:
		_end(false)


func _move_foes(delta: float) -> void:
	if _wanted != "" and shared.keeps() and Party.members.size() >= _players:
		start(_wanted)
		_wanted = ""
	if fight == null:
		return
	if shared.keeps():
		set_tide(fight.watch(delta, tide))
		fight.think(delta, nearest)
		if not Party.together() and tide > 0 and not hero.alive() and hero.state_ms > 1500.0:
			all_down()
	if tide in range(1, fight.waves + 1):
		spent += delta
	for foe: Foe in foes:
		foe.advance(delta, now, camera.basis.z)


func all_down() -> void:
	set_tide(-1)


func _end(won: bool) -> void:
	if _told:
		return
	_told = true
	var about: Dictionary = StyleData.encounters()[plan["fight"]]
	if auto_play and not Party.together():
		print("TRIAL_RESULT ", JSON.stringify({"fight": plan["fight"], "players": plan["players"], "won": won, "seconds": snappedf(spent, 0.1), "health": roundi(hero.health / hero.most_health * 100.0), "hits": counts["hits"],
			"left": foes.filter(func(foe: Foe) -> bool: return foe.alive() or foe.waiting).size(), "parries": counts["parries"], "breaks": counts["breaks"]}))
		if _quits:
			get_tree().quit()
	if won and not hero.alive():
		hero.rise(0.3)
	var choices: Dictionary[String, Callable] = {}
	if shared.keeps():
		choices["Again" if won else "Try again"] = start.bind(plan["fight"])
		choices["Another fight"] = _choose
		choices["Training ground"] = func() -> void: Main.open("arena")
	_banner.open("胜" if won else "败", Words.say("%s · %d seconds") % [about["name"], roundi(spent)] if won else _advice(), choices)


## Names the attack that hurt last, so a defeat teaches something.
func _advice() -> String:
	if last_blow.is_empty():
		return ""
	if last_blow.get("unparryable", false):
		return Words.say("%s ended it. Crimson does not stumble when you dash past it: dash, answer, and get away.") % last_blow["name"]
	return Words.say("%s ended it. Dash as the ring closes, and it stumbles.") % last_blow["name"]


func _choose() -> void:
	var choices: Dictionary[String, Callable] = {}
	for id: String in StyleData.encounters():
		var about: Dictionary = StyleData.encounters()[id]
		choices[str(about["name"])] = start.bind(id)
	choices["Training ground"] = func() -> void: Main.open("arena")
	_banner.open("比武", "Choose a fight", choices)


func fill_menu(to: FightHud, rows: Node) -> void:
	to.button(rows, "Fights", _choose)
	to.button(rows, "内功 and styles (G)", func() -> void: practice.visible = not practice.visible)
	to.button(rows, "Training ground", func() -> void: Main.open("arena"))


func can_practise() -> bool:
	return tide <= 0 or fight == null or tide > fight.waves
