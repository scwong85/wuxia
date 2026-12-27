class_name Ally
extends Fighter
## A friend's hero. Their own game decides everything about it; this one shows it.

const TINTS: Array[Color] = [Color(0.36, 0.62, 0.50), Color(0.24, 0.42, 0.68), Color(0.74, 0.32, 0.24), Color(0.80, 0.58, 0.22)]

var label: String = ""
var guide: Guide = Guide.new()
var help: float = 0.0  ## how far a friend has helped them up, 0 to 1
var _wrong: float = 0.0


func _init(number: int) -> void:
	super("Hero", ["tingyu", "hanyue"], "Sword", 200.0, 16)
	mine = false
	rises = false
	faint = 0.45
	own_tint = TINTS[(number - 1) % TINTS.size()]
	tint = own_tint


func advance(delta: float, now: float, view: Vector3) -> void:
	guide.steer(self, delta)
	_wrong += delta
	super(delta, now, view)


## Their own game decides about that.
func was_parried(_by: Fighter, _amount: float) -> bool:
	return false


func hear_move(place: Vector3, heading: Vector3, pace: Vector3, life: float, is_down: bool, weapon: int, lean: float) -> void:
	guide.hear(place, heading, pace)
	if leap == null:
		rotation.x = clampf(lean, -1.2, 0.0)
	health = clampf(life, 0.0, most_health)
	if is_down == (state == Kind.DOWN):
		_wrong = 0.0
	elif _wrong > 0.5:  # they fell before this game came along
		if is_down:
			fall()
		else:
			_rest()
	if weapon != slot and state == Kind.FREE:
		_take(weapon)


func hear_act(what: String, id: String, place: Vector3, heading: Vector3, weapon: int, dash: float) -> void:
	guide.hear(place, heading if what not in ["leap", "fall"] else Vector3.ZERO, Vector3.ZERO)
	if weapon != slot:
		_take(weapon)
	match what:
		"leap":
			_leave()
			fly(Leap.between(place, heading))
		"fall":
			_leave()
			fly(Leap.dive(place, heading, Leap.fall(place, heading.y).seconds))
		"move":
			if not move_of(id).is_empty():
				start(id, heading, clampf(dash, 0.0, 6.0))
		"dodge":
			wish = heading
			_dodge()
		"parry":
			_leave()
			_enter(Kind.PARRY)
			face(heading)
			play(StyleData.family(family())["parryClip"], 0.02)
		"swap":
			_leave()
			_rest()
			Events.swapped.emit(self)
		"hurt", "heavy":
			flash_white()
			stagger(what == "heavy", heading)
		"broken":
			break_open()
		"held":
			be_held(clampi(int(id), 1, 3) as Power.Hold, clampf(dash, 0.0, 4000.0))
		"down":
			fall()
		"rise":
			_rest()


func _take(weapon: int) -> void:
	slot = clampi(weapon, 0, styles.size() - 1)
	_show_weapon()
