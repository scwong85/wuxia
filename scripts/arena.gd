class_name Arena
extends Stage
## A place to hit dummies, alone or with up to three friends. attack=1 lets the dummies attack, panel=1 opens the training screen,
## dragons=1 gives the staff the twin dragons and lets them loose once.

const CAST: Array[Array] = [
	["Bandit", "dummy_sabre", "", Vector3(0.0, 0, -2.6), 1.0],
	["Monk", "dummy_fist", "", Vector3(3.0, 0, -1.2), 1.0],
	["Brute", "dummy_sabre", "Sabre", Vector3(-3.0, 0, -1.2), 1.14],
	["Lady", "dummy_sabre", "Sword", Vector3(-1.7, 0, 2.2), 0.96],
	["Bandit", "dummy_sabre", "", Vector3(1.7, 0, 2.2), 1.0],
]

var dummies: Array[Dummy] = []
var attacks: bool:
	get:
		return tide > 0
const TRIAL_FORM: String = "saoye.dragons"  ## not in the game yet; here it can be tried as the staff's 绝招

var _turn: int = 0
var _switch: CheckButton
var _dragons: CheckButton


func _furnish() -> void:
	set_place({})
	for one: Array in CAST:
		dummies.append(Dummy.new(one[0], one[1], one[2], one[3], one[4]))
	var all: Array[Foe] = []
	all.assign(dummies)
	put_foes(all)


func _begin_play(options: Dictionary[String, String]) -> void:
	set_tide(int(options.get("attack", "0") == "1"))
	if options.get("dragons", "0") == "1":
		try_dragons(true)
		get_tree().create_timer(0.5).timeout.connect(func() -> void: hero.begin(TRIAL_FORM, hero.aim))


## The staff's last form becomes the twin dragons, here and only here.
func try_dragons(on: bool) -> void:
	StyleData.load_style("saoye")["forms"][4] = TRIAL_FORM if on else "saoye.5"
	if on and hero.style()["id"] != "saoye":
		hero.arm(hero.slot, "saoye")


func _has_dragons() -> bool:
	return StyleData.load_style("saoye")["forms"][4] == TRIAL_FORM


func _exit_tree() -> void:
	try_dragons(false)


func set_attacks(on: bool) -> void:
	set_tide(int(on))
	shared.set_attacks(on)


func set_tide(level: int) -> void:
	super(level)
	for dummy: Dummy in dummies:
		dummy.attacks = attacks


func _move_foes(delta: float) -> void:
	if not shared.keeps():
		for dummy: Dummy in dummies:
			dummy.advance(delta, now, camera.basis.z)
		return
	# The dummies take turns: only one comes at a time.
	if dummies[_turn].state != Fighter.Kind.FREE and dummies[_turn].state != Fighter.Kind.ATTACK:
		_turn = (_turn + 1) % dummies.size()
	for i: int in dummies.size():
		var was: FormClock = dummies[i].form
		dummies[i].think(delta, nearest(dummies[i]), i == _turn)
		dummies[i].advance(delta, now, camera.basis.z)
		if i == _turn and was != null and dummies[i].form == null:
			_turn = (_turn + 1) % dummies.size()


func all_down() -> void:
	for dummy: Dummy in dummies:
		dummy.rise()
	shared.reset()


func start_again() -> void:
	hero.position = start_place()
	hero.rise()


func can_practise() -> bool:
	return true


func fill_menu(to: FightHud, rows: Node) -> void:
	to.button(rows, "内功 and styles (G)", func() -> void: practice.visible = not practice.visible)
	_switch = to.switch(rows, "Dummies attack", set_attacks, attacks)
	_dragons = to.switch(rows, "双龙: staff and twin dragons", try_dragons, _has_dragons())
	to.switch(rows, "Colour", Ink.show_pigment, true)
	to.button(rows, "Change character", next_look)
	to.button(rows, "Tuning (T)", func() -> void: tuning.visible = not tuning.visible)
	to.button(rows, "Village (轻功)", func() -> void: Main.open("village"))
	to.button(rows, "Fight for real", func() -> void: Main.open("trial"))


func _process(delta: float) -> void:
	super(delta)
	if _switch != null:
		_switch.set_pressed_no_signal(attacks)
		_dragons.set_pressed_no_signal(_has_dragons())
