class_name BoardPanel
extends Screen
## A notice board: three bounties to take on the left, those under way on the right, see Bounties.

var game: Journey
var _said: String = ""


func _init(journey: Journey) -> void:
	super(Vector2(1180, 600))
	full = true
	game = journey


func open() -> void:
	_said = ""
	visible = true
	refresh()


func close() -> void:
	if visible:
		visible = false
		get_viewport().gui_release_focus()


func cancel() -> void:
	close()


func refresh() -> void:
	clear()
	var hero: HeroRecord = game.record
	var top: Dictionary[String, String] = {"board": "Notices"}
	tab_bar(top, "board", func(_id: String) -> void: pass, close)
	var both: HBoxContainer = columns(18)
	var left: VBoxContainer = column(both, 1.1, 8)
	words(left, "New notices hang here after every journey, and after each one that is paid.", 17, 0.75)
	for one: Dictionary in World.area(game.area()).get("board", {}).get("always", []):  # what this place always needs somebody for
		if Story.all_hold(one.get("if", []), hero):
			var slip_of: VBoxContainer = slip(left, 0.7)
			var first: HBoxContainer = row(slip_of, 10)
			words(first, one["name"], 23)
			words(slip_of, one["about"], 17, 0.8)
			var go: HBoxContainer = row(slip_of, 10)
			space(go)
			button(go, one["button"], _set_out.bind(one["then"]))
	var all: Array[Dictionary] = Bounties.notices(hero)
	for i: int in all.size():
		var card: VBoxContainer = _card(left, hero, all[i])
		words(card, Bounties.about(all[i]["kind"])["about"], 17, 0.8)
		var line: HBoxContainer = row(card, 10)
		words(line, "%s ×%d" % [Bounties.about(all[i]["kind"])["text"], Bounties.needed(all[i])], 19)
		var taken: bool = Bounties.has(hero, all[i]["kind"])
		button(line, "Taken" if taken else "I will do it", _take.bind(i), not taken and hero.bounties.size() < Bounties.MOST)
	var right: VBoxContainer = column(both, 1.0, 8)
	var head: HBoxContainer = row(right)
	words(head, Words.say("Under way: %d of %d") % [hero.bounties.size(), Bounties.MOST], 22)
	plain(head, Words.say("%d silver") % hero.silver, 22, 1.0, PaperTheme.SEAL)
	if _said != "":
		words(right, _said, 17, 1.0, PaperTheme.GOOD)
	if hero.bounties.is_empty():
		words(right, "Nothing yet. Take a notice, and come back to any board once it is done.", 18, 0.75)
	for i: int in hero.bounties.size():
		var one: Dictionary = hero.bounties[i]
		var card: VBoxContainer = _card(right, hero, one)
		words(card, Bounties.text(one, hero), 19)
		bar(card, float(Bounties.progress(one, hero)) / Bounties.needed(one))
		var line: HBoxContainer = row(card, 10)
		if Bounties.ready(one, hero):
			main_button(line, "Hand over" if Bounties.goal(one)[0] == "pay" else "Take the reward", _pay.bind(i)).set_meta("first", true)
		else:
			space(line)
			button(line, "Give up", _drop.bind(i))


func _card(list: Node, _hero: HeroRecord, one: Dictionary) -> VBoxContainer:
	var card: VBoxContainer = slip(list, 0.7)
	var line: HBoxContainer = row(card, 10)
	words(line, Bounties.about(one["kind"])["name"], 23)
	plain(line, Bounties.EASE[one["ease"]], 17, 1.0, [PaperTheme.GOOD, PaperTheme.INK, PaperTheme.SEAL][one["ease"]])
	plain(line, Bounties.reward_text(one), 17, 0.85)
	return card


func _set_out(then: Array) -> void:
	close()
	game._after_talk(game.record.story.act(then, game.record))


func _take(index: int) -> void:
	if Bounties.accept(index, game.record):
		game.save()
	refresh()


func _drop(index: int) -> void:
	Bounties.give_up(index, game.record)
	game.save()
	refresh()


func _pay(index: int) -> void:
	var news: PackedStringArray = Bounties.pay(index, game.record)
	if not news.is_empty():
		_said = "   ".join(news)
		game.traded([])
	refresh()
