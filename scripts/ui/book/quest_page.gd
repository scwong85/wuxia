class_name QuestPage
## All quests: the main story with its chapter on the left, side quests and bounties on the right, and what is done.
## One of them can be followed: it then stands first on the screen.

const BEHIND: int = 3  ## so many steps that are done are still shown

var _book: Ledger


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord) -> void:
	var both: HBoxContainer = _book.columns()
	var left: VBoxContainer = Screen.column(both, 1.0, 8)
	var right: VBoxContainer = Screen.column(both, 1.0, 8)
	var now: Array[String] = hero.story.in_order()
	Screen.words(left, "主线 Main story", 24, 1.0, PaperTheme.SEAL)
	if Chapters.of(hero) != "":
		Screen.words(left, Chapters.title(Chapters.of(hero)), 18, 0.8)
	var main: Array[String] = now.filter(Story.is_main)
	for id: String in main:
		_card(left, hero, id)
	if main.is_empty():
		Screen.words(left, "The main story waits further down the road.", 19, 0.8)
	Screen.words(right, "支线 Side quests", 24, 1.0, QuestList.SIDE)
	var side: Array[String] = now.filter(func(id: String) -> bool: return not Story.is_main(id))
	for id: String in side:
		_card(right, hero, id)
	for one: Dictionary in hero.bounties:
		var card: VBoxContainer = Screen.slip(right, 0.7)
		Screen.words(card, "%s · %s" % [Words.say("Bounty"), Bounties.about(one["kind"])["name"]], 21)
		Screen.words(card, Bounties.text(one, hero) if not Bounties.ready(one, hero) else "Done. Any notice board pays you.", 18, 1.0, PaperTheme.GOOD if Bounties.ready(one, hero) else PaperTheme.INK)
	if side.is_empty() and hero.bounties.is_empty():
		Screen.words(right, "No side quest yet. People with a red sign have something to say.", 19, 0.8)
	_done(left, hero, true)
	_done(right, hero, false)


func _card(to: Node, hero: HeroRecord, id: String) -> void:
	var about: Dictionary = World.task(id)
	var card: VBoxContainer = Screen.slip(to, 0.7)
	Screen.words(card, about["name"], 23, 1.0, PaperTheme.SEAL if Story.is_main(id) else PaperTheme.INK)
	Screen.words(card, about["about"], 17, 0.8)
	for text: String in hero.story.steps_behind(id).slice(-BEHIND):
		Screen.words(card, "✓ " + text, 16, 0.55)
	Screen.words(card, "→ " + hero.story.step_text(id), 19)
	var foot: HBoxContainer = Screen.row(card, 10)
	var where: Vector3 = _book.game.quest_spot(id)
	var said: String = ""
	if about.has("area") and about["area"] != _book.game.area():
		said = Words.say("In %s") % World.area(about["area"])["name"]
	elif where != Vector3.INF:
		said = Words.say("%d m away") % roundi(where.distance_to(_book.game.hero.position))
	Screen.words(foot, said, 16, 0.7)
	if hero.story.tasks.size() > 1:
		var first: bool = hero.story.leading() == id
		Screen.option(foot, "Followed" if first else "Follow this one", func() -> void:
			hero.story.follows = id
			_book.game.save()
			_book.refresh(), first)


func _done(to: Node, hero: HeroRecord, main: bool) -> void:
	var over: Array = Array(hero.story.done).filter(func(id: String) -> bool: return Story.is_main(id) == main)
	if not over.is_empty():
		Screen.words(to, Words.say("Done: %s") % Words.say(", ").join(over.map(func(id: String) -> String: return World.task(id)["name"])), 17, 0.7)
