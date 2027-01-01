extends GutTest
## A room is joined without any keyboard, and with the hero of one's choice.

var game: Journey


func before_all() -> void:
	Saves.folder = "user://test_party"
	DirAccess.make_dir_recursive_absolute(Saves.folder)


func after_all() -> void:
	for file: String in DirAccess.get_files_at(Saves.folder):
		DirAccess.remove_absolute(Saves.folder.path_join(file))
	Saves.folder = "user://"


func before_each() -> void:
	Settings._use(false)
	game = (load("res://scenes/journey.tscn") as PackedScene).instantiate()
	add_child_autofree(game)
	await wait_until(func() -> bool: return game.ready_to_play, 8.0)


func after_each() -> void:
	Party.leave()
	Settings._use(false)


func _press(text: String) -> void:
	for one: Node in game.hud.party.find_children("*", "Button", true, false):
		if (one as Button).text == text:
			(one as Button).pressed.emit()
			return
	fail_test("no button " + text)


func _begin() -> void:
	game._on_chosen(1, HeroRecord.begin("Reed", 0, "qingyan"))
	game.title.visible = false
	game.slot = 1


func test_six_presses_join_a_room() -> void:
	Party.address = "ws://127.0.0.1:9"
	game.hud.party.visible = true
	_press("Join a room")
	for digit: String in ["4", "0", "7", "1", "1"]:
		_press(digit)
	_press("Erase")
	for digit: String in ["2"]:
		_press(digit)
	assert_eq(game.hud.party._code.text, "40712")
	assert_eq(Party.state, Party.State.ALONE)
	_press("3")
	assert_eq(Party.state, Party.State.CONNECTING)
	Party.address = ""


func test_too_few_digits_are_kept() -> void:
	game.hud.party.visible = true
	_press("Join a room")
	_press("4")
	(game.hud.party.find_children("*", "Button", true, false)[-1] as Button).pressed.emit()
	assert_eq(game.hud.party._code.text, "4")
	assert_eq(Party.state, Party.State.ALONE)
	game.hud.party.cancel()
	assert_true(game.hud.party.visible, "back to the first page")
	game.hud.party.cancel()
	assert_false(game.hud.party.visible)


func test_another_hero_can_be_chosen_first() -> void:
	_begin()
	game.hud.party.visible = true
	assert_true(game.hud.party._hero().contains("Reed"))
	_press("Choose another hero")
	assert_true(game.title.visible)
	assert_false(game.hud.party.visible)
	game.title.chosen.emit(0, HeroRecord.begin("Lan", 0, "qingyan"))
	assert_true(game.hud.party.visible, "and on to the room")


func test_a_guest_keeps_their_own_place() -> void:
	_begin()
	await wait_physics_frames(5)
	var own: String = game.record.area
	game.shared.keeper = 2  # somebody else leads
	Party.me = 1
	Party.state = Party.State.TOGETHER
	Party.members = {1: Party.tidy({}), 2: Party.tidy({})}
	assert_false(game.shared.keeps())
	game.plan = World.plan_to("reeds", "", 2)
	game._arrived()
	assert_eq(game.record.area, own)
	assert_true(game.record.story.seen.has("reeds"), "but the visit counts")
	game._story_leads_to("library")
	assert_eq(game.record.area, "library", "the own story goes on")
	Party.leave()
	await wait_until(func() -> bool: return game.area() == "library", 5.0)
	assert_eq(game.area(), "library")
