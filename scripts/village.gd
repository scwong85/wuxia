class_name Village
extends Stage
## A place to learn 轻功: cross from the gate to the watchtower. It counts the seconds and how often the feet touched the ground.
## With auto=1 the hero crosses by itself and prints VILLAGE_RESULT.

const WAY: Array[Vector2] = [Vector2(-16, 3), Vector2(-8, -3), Vector2(-1.2, 2.4), Vector2(8.5, -4), Vector2(14.8, -0.5), Vector2(21, -5)]

var running: float = -1.0  ## seconds since the hero left the start; less than 0 before
var touches: int = 0
var _banner: BannerPanel
var _next: int = 0
var _down: bool = true


func _furnish() -> void:
	set_place(StyleData.place("village"))
	hero.position = start_place()


func _begin_play(_options: Dictionary[String, String]) -> void:
	_banner = BannerPanel.new()
	hud.add_child(_banner)
	camera.jump_to(start_at)
	Events.landed.connect(_on_landed)
	Events.sank.connect(func(who: Fighter) -> void: touches += int(who == hero))
	_again()


func _again() -> void:
	_banner.hide()
	hero.position = start_place()
	hero.rise()
	hero.qi = hero.most_qi
	running = -1.0
	touches = 0
	_next = 0
	hud.announce("溪边村", Words.say("Reach the watchtower: %s, aim, let go.") % Settings.label("leap"))


func _on_landed(who: Fighter) -> void:
	if who == hero and running >= 0.0 and hero.position.y < 0.2:
		touches += 1


func _process(delta: float) -> void:
	if ready_to_play and auto_play:
		_show_the_way()
	super(delta)
	if not ready_to_play or rests():
		return
	if running < 0.0 and hero.leap != null:
		running = 0.0
	elif running >= 0.0 and not _banner.visible:
		running += delta
		var goal: Array = StyleData.place("village")["goal"]
		if hero.leap == null and hero.position.y > 5.0 and Fighter.flat(hero.position).distance_to(Vector2(goal[0], goal[1])) < 1.8:
			_arrive()


func _arrive() -> void:
	print("VILLAGE_RESULT ", JSON.stringify({"seconds": snappedf(running, 0.1), "touches": touches}))
	var choices: Dictionary[String, Callable] = {"Again": _again, "Fight here": func() -> void: Main.open("trial"), "Training ground": func() -> void: Main.open("arena")}
	_banner.open("燕过无痕" if touches == 0 else "到", Words.say("%.1f seconds · touched the ground %d times") % [running, touches], choices)


func _show_the_way() -> void:
	hero.wish = Vector3.ZERO
	if _next >= WAY.size() or hero.leap != null or hero.qi < 30.0 or hero.busy():
		return
	var to: Vector3 = Vector3(WAY[_next].x, 20.0, WAY[_next].y)
	hero.leap_goal = Fighter.land.landing(hero.position, to, true)
	hero.press("leap", now)
	_next += 1


func can_practise() -> bool:
	return true


func fill_menu(to: FightHud, rows: Node) -> void:
	to.button(rows, "Start again", _again)
	to.button(rows, "Training ground", func() -> void: Main.open("arena"))
